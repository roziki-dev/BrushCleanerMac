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

                // Skip Apple system items and whitelisted prefixes
                if is_system_or_whitelisted(&lower_name) {
                    continue;
                }

                // Check if this appears to be a reverse-DNS bundle identifier (e.g. com.*, io.*, org.*)
                let is_bundle_format = lower_name.starts_with("com.")
                    || lower_name.starts_with("io.")
                    || lower_name.starts_with("org.")
                    || lower_name.starts_with("net.")
                    || lower_name.starts_with("app.");

                if is_bundle_format {
                    let clean_id = lower_name
                        .trim_end_matches(".savedstate")
                        .trim_end_matches(".plist");

                    if !installed_ids.contains(clean_id) {
                        let path = entry.path();
                        let size = calculate_path_size(&path);
                        if size > 0 {
                            orphaned_apps.push(AppLeftover {
                                app_name: clean_id.to_string(),
                                bundle_id: clean_id.to_string(),
                                icon_path: None,
                                app_path: None,
                                items: vec![LeftoverItem {
                                    path: path.to_string_lossy().to_string(),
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

    // Process custom TOML rules ONLY for apps that are NOT currently installed
    for rule in custom_rules {
        let is_installed_by_id = rule
            .app
            .bundle_id
            .as_ref()
            .map(|bid| installed_ids.contains(&bid.to_lowercase()))
            .unwrap_or(false);

        let is_installed_by_prefix = rule
            .app
            .bundle_prefix
            .as_ref()
            .map(|prefix| {
                let lower_prefix = prefix.to_lowercase();
                installed_ids.iter().any(|id| id.starts_with(&lower_prefix))
            })
            .unwrap_or(false);

        if is_installed_by_id || is_installed_by_prefix {
            continue;
        }

        let rule_items = crate::rules::scan_rule_leftovers(rule);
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

    orphaned_apps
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
