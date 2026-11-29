use crate::models::{AppLeftover, LeftoverItem, SafetyLevel};
use crate::plist_parser::{parse_app_bundle, AppBundleInfo};
use crate::rules::CustomRule;
use crate::security::{calculate_path_size, dirs_home};
use std::collections::HashSet;
use std::path::PathBuf;

/// Common directories where apps are installed
pub fn app_search_directories() -> Vec<PathBuf> {
    let mut dirs = vec![
        PathBuf::from("/Applications"),
        PathBuf::from("/System/Applications"),
    ];
    if let Some(home) = dirs_home() {
        dirs.push(home.join("Applications"));
    }
    dirs
}

/// Scan all installed .app bundles in macOS
pub fn scan_installed_apps() -> Vec<AppBundleInfo> {
    let mut apps = Vec::new();
    let search_dirs = app_search_directories();

    for dir in search_dirs {
        if !dir.exists() {
            continue;
        }
        if let Ok(entries) = std::fs::read_dir(dir) {
            for entry in entries.filter_map(|e| e.ok()) {
                let path = entry.path();
                if path.is_dir() && path.extension().and_then(|e| e.to_str()) == Some("app") {
                    if let Ok(info) = parse_app_bundle(&path) {
                        apps.push(info);
                    }
                }
            }
        }
    }
    apps
}

/// Find leftovers for an app based on its bundle_id and application name
pub fn find_app_leftovers(
    bundle_id: &str,
    app_name: &str,
    app_path: Option<&str>,
    icon_path: Option<&str>,
) -> AppLeftover {
    let home = match dirs_home() {
        Some(h) => h,
        None => {
            return AppLeftover {
                app_name: app_name.to_string(),
                bundle_id: bundle_id.to_string(),
                icon_path: icon_path.map(|s| s.to_string()),
                app_path: app_path.map(|s| s.to_string()),
                items: Vec::new(),
                total_bytes: 0,
                safety: SafetyLevel::Safe,
            }
        }
    };

    let library = home.join("Library");
    let mut candidates = Vec::new();

    if !bundle_id.is_empty() {
        candidates.push((library.join("Containers").join(bundle_id), "Sandbox Container"));
        candidates.push((library.join("Caches").join(bundle_id), "Cache"));
        candidates.push((library.join("Logs").join(bundle_id), "Logs"));
        candidates.push((library.join("Preferences").join(format!("{}.plist", bundle_id)), "Preferences"));
        candidates.push((
            library
                .join("Saved Application State")
                .join(format!("{}.savedState", bundle_id)),
            "Saved State",
        ));
        candidates.push((library.join("WebKit").join(bundle_id), "WebKit Storage"));
        candidates.push((library.join("HTTPStorages").join(bundle_id), "HTTP Storage"));
        candidates.push((
            library.join("Application Support").join(bundle_id),
            "Application Support",
        ));
    }

    if !app_name.is_empty() {
        candidates.push((
            library.join("Application Support").join(app_name),
            "Application Support",
        ));
        candidates.push((library.join("Caches").join(app_name), "Cache"));
        candidates.push((library.join("Logs").join(app_name), "Logs"));
    }

    // LaunchAgents search
    let agents_dir = library.join("LaunchAgents");
    if agents_dir.exists() && !bundle_id.is_empty() {
        if let Ok(entries) = std::fs::read_dir(&agents_dir) {
            for entry in entries.filter_map(|e| e.ok()) {
                let name = entry.file_name().to_string_lossy().to_string();
                if name.contains(bundle_id) {
                    candidates.push((entry.path(), "Launch Agent"));
                }
            }
        }
    }

    let mut items = Vec::new();
    let mut seen_paths = HashSet::new();

    // Include the main .app bundle if app_path is provided
    if let Some(p) = app_path {
        let path = PathBuf::from(p);
        if path.exists() {
            let size = calculate_path_size(&path);
            let path_str = path.to_string_lossy().to_string();
            seen_paths.insert(path_str.clone());
            items.push(LeftoverItem {
                path: path_str,
                size_bytes: size,
                category: "Application Bundle".to_string(),
            });
        }
    }

    for (cand_path, category) in candidates {
        if cand_path.exists() {
            let p_str = cand_path.to_string_lossy().to_string();
            if seen_paths.insert(p_str.clone()) {
                let size = calculate_path_size(&cand_path);
                items.push(LeftoverItem {
                    path: p_str,
                    size_bytes: size,
                    category: category.to_string(),
                });
            }
        }
    }

    let total_bytes = items.iter().map(|i| i.size_bytes).sum();

    AppLeftover {
        app_name: app_name.to_string(),
        bundle_id: bundle_id.to_string(),
        icon_path: icon_path.map(|s| s.to_string()),
        app_path: app_path.map(|s| s.to_string()),
        items,
        total_bytes,
        safety: SafetyLevel::Safe,
    }
}

/// Scan orphaned leftovers: files in ~/Library whose parent application was deleted
pub fn scan_orphaned_leftovers(custom_rules: &[CustomRule]) -> Vec<AppLeftover> {
    let installed_apps = scan_installed_apps();
    let installed_ids: HashSet<String> = installed_apps
        .into_iter()
        .map(|a| a.bundle_id.to_lowercase())
        .collect();

    let home = match dirs_home() {
        Some(h) => h,
        None => return Vec::new(),
    };

    let library = home.join("Library");
    let mut orphaned_apps: Vec<AppLeftover> = Vec::new();
    let mut seen_paths: HashSet<String> = HashSet::new();

    // Process custom TOML rules first (only for uninstalled apps) and record matched paths
    // so generic ~/Library scans below never emit duplicate rows or double-count bytes.
    for rule in custom_rules {
        if is_rule_app_installed(rule, &installed_ids) {
            continue;
        }

        let rule_items: Vec<LeftoverItem> = crate::rules::scan_rule_leftovers(rule)
            .into_iter()
            .filter(|item| seen_paths.insert(item.path.clone()))
            .collect();

        if !rule_items.is_empty() {
            let total: u64 = rule_items.iter().map(|i| i.size_bytes).sum();
            orphaned_apps.push(AppLeftover {
                app_name: rule.app.name.clone(),
                bundle_id: rule.app.bundle_id.clone().unwrap_or_default(),
                icon_path: None,
                app_path: None,
                items: rule_items,
                total_bytes: total,
                safety: SafetyLevel::Review,
            });
        }
    }

    let scan_dirs = [
        (library.join("Containers"), "Sandbox Container"),
        (library.join("Caches"), "Orphaned Cache"),
        (library.join("Application Support"), "Orphaned App Support"),
        (library.join("Saved Application State"), "Saved State"),
    ];

    for (target_dir, category) in &scan_dirs {
        if !target_dir.exists() {
            continue;
        }

        if let Ok(entries) = std::fs::read_dir(target_dir) {
            for entry in entries.filter_map(|e| e.ok()) {
                let name = entry.file_name().to_string_lossy().to_string();
                let lower_name = name.to_lowercase();

                if is_system_or_whitelisted(&lower_name) {
                    continue;
                }

                let is_bundle_format = lower_name.starts_with("com.")
                    || lower_name.starts_with("io.")
                    || lower_name.starts_with("org.")
                    || lower_name.starts_with("net.")
                    || lower_name.starts_with("app.");

                if is_bundle_format {
                    let clean_id = lower_name
                        .trim_end_matches(".savedstate")
                        .trim_end_matches(".plist");

                    // Helpers like `<bundle_id>.ShipIt` / `.installer` belong to the installed parent app
                    let belongs_to_installed = installed_ids.contains(clean_id)
                        || installed_ids
                            .iter()
                            .any(|id| clean_id.starts_with(&format!("{}.", id)));
                    if !belongs_to_installed {
                        let path = entry.path();
                        let path_str = path.to_string_lossy().to_string();
                        if !seen_paths.insert(path_str.clone()) {
                            continue;
                        }
                        let size = calculate_path_size(&path);
                        if size > 0 {
                            orphaned_apps.push(AppLeftover {
                                app_name: clean_id.to_string(),
                                bundle_id: clean_id.to_string(),
                                icon_path: None,
                                app_path: None,
                                items: vec![LeftoverItem {
                                    path: path_str,
                                    size_bytes: size,
                                    category: category.to_string(),
                                }],
                                total_bytes: size,
                                safety: SafetyLevel::Review,
                            });
                        }
                    }
                }
            }
        }
    }

    orphaned_apps
}

fn is_rule_app_installed(rule: &CustomRule, installed_ids: &HashSet<String>) -> bool {
    let by_id = rule
        .app
        .bundle_id
        .as_ref()
        .is_some_and(|bid| installed_ids.contains(&bid.to_lowercase()));

    let by_prefix = rule.app.bundle_prefix.as_ref().is_some_and(|prefix| {
        let lower_prefix = prefix.to_lowercase();
        installed_ids.iter().any(|id| id.starts_with(&lower_prefix))
    });

    by_id || by_prefix
}

fn is_system_or_whitelisted(name: &str) -> bool {
    let lower = name.to_lowercase();
    lower.starts_with("com.apple.")
        || lower.starts_with("group.com.apple.")
        || lower.starts_with("com.google.")
        || lower.starts_with("com.microsoft.")
        || lower.starts_with("system.")
        || lower == ".ds_store"
        || lower == "crashreporter"
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::rules::{RuleApp, RuleLeftovers};

    fn make_rule(bundle_id: Option<&str>, bundle_prefix: Option<&str>, paths: Vec<&str>) -> CustomRule {
        CustomRule {
            app: RuleApp {
                name: "Test App".to_string(),
                bundle_id: bundle_id.map(|s| s.to_string()),
                bundle_prefix: bundle_prefix.map(|s| s.to_string()),
            },
            leftovers: RuleLeftovers {
                paths: paths.into_iter().map(|s| s.to_string()).collect(),
                category: Some("Test".to_string()),
            },
        }
    }

    #[test]
    fn test_is_rule_app_installed_matches_id_and_prefix_case_insensitively() {
        let installed: HashSet<String> = [
            "com.apple.dt.xcode".to_string(),
            "com.jetbrains.intellij".to_string(),
        ]
        .into_iter()
        .collect();

        let xcode_rule = make_rule(Some("com.apple.dt.Xcode"), None, vec![]);
        assert!(is_rule_app_installed(&xcode_rule, &installed));

        let jetbrains_rule = make_rule(None, Some("com.JetBrains."), vec![]);
        assert!(is_rule_app_installed(&jetbrains_rule, &installed));

        let docker_rule = make_rule(Some("com.docker.docker"), None, vec![]);
        assert!(!is_rule_app_installed(&docker_rule, &installed));
    }

    #[test]
    fn test_seen_paths_prevents_duplicate_orphan_items() {
        let tmp = std::env::temp_dir().join(format!("brushcleaner_test_{}", std::process::id()));
        let shared = tmp.join("com.docker.docker");
        std::fs::create_dir_all(&shared).unwrap();
        std::fs::write(shared.join("data.bin"), b"1234").unwrap();

        let shared_str = shared.to_string_lossy().to_string();
        let rule = make_rule(Some("com.docker.docker"), None, vec![&shared_str]);

        let mut seen_paths = HashSet::new();
        let rule_items: Vec<LeftoverItem> = crate::rules::scan_rule_leftovers(&rule)
            .into_iter()
            .filter(|item| seen_paths.insert(item.path.clone()))
            .collect();

        assert_eq!(rule_items.len(), 1);
        // Subsequent generic scan encountering the same path is skipped
        assert!(!seen_paths.insert(shared_str));

        let _ = std::fs::remove_file(shared.join("data.bin"));
        let _ = std::fs::remove_dir(&shared);
        let _ = std::fs::remove_dir(&tmp);
    }
}
