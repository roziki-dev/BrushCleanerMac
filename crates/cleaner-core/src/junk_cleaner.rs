use crate::models::{JunkItem, JunkScanSummary, SafetyLevel};
use crate::security::{calculate_path_size, dirs_home};
use std::path::{Path, PathBuf};

pub fn scan_all_junk() -> JunkScanSummary {
    let system_junk = scan_system_junk();
    let developer_junk = scan_developer_junk();

    let total_system_bytes = system_junk.iter().map(|j| j.size_bytes).sum();
    let total_dev_bytes = developer_junk.iter().map(|j| j.size_bytes).sum();

    JunkScanSummary {
        system_junk,
        developer_junk,
        total_system_bytes,
        total_dev_bytes,
    }
}

pub fn scan_system_junk() -> Vec<JunkItem> {
    let mut items = Vec::new();
    let home = match dirs_home() {
        Some(h) => h,
        None => return items,
    };

    let library = home.join("Library");

    // 1. User Caches
    let caches = library.join("Caches");
    if caches.exists() {
        if let Ok(entries) = std::fs::read_dir(&caches) {
            for entry in entries.filter_map(|e| e.ok()) {
                let path = entry.path();
                let name = entry.file_name().to_string_lossy().to_string();
                // Exclude system services and developer caches handled separately
                if !name.starts_with("com.apple.") && name != "Homebrew" && name != "CocoaPods" {
                    let size = calculate_path_size(&path);
                    if size > 1024 * 1024 { // > 1 MB
                        items.push(JunkItem {
                            name: format!("Cache: {}", name),
                            path: path.to_string_lossy().to_string(),
                            category: "System Cache".to_string(),
                            size_bytes: size,
                            description: format!("Temporary cache files for {}", name),
                            safety: SafetyLevel::Safe,
                        });
                    }
                }
            }
        }
    }

    // 2. User Logs
    let logs = library.join("Logs");
    if logs.exists() {
        let size = calculate_path_size(&logs);
        if size > 0 {
            items.push(JunkItem {
                name: "User Log Files".to_string(),
                path: logs.to_string_lossy().to_string(),
                category: "System Logs".to_string(),
                size_bytes: size,
                description: "Accumulated diagnostic and runtime logs in ~/Library/Logs".to_string(),
                safety: SafetyLevel::Safe,
            });
        }
    }

    // 3. Raw Installers in ~/Downloads
    let downloads = home.join("Downloads");
    if downloads.exists() {
        if let Ok(entries) = std::fs::read_dir(&downloads) {
            for entry in entries.filter_map(|e| e.ok()) {
                let path = entry.path();
                if let Some(ext) = path.extension().and_then(|s| s.to_str()) {
                    let ext_lower = ext.to_lowercase();
                    if ext_lower == "dmg" || ext_lower == "pkg" {
                        let size = calculate_path_size(&path);
                        let name = entry.file_name().to_string_lossy().to_string();
                        items.push(JunkItem {
                            name: format!("Installer: {}", name),
                            path: path.to_string_lossy().to_string(),
                            category: "Raw Installers".to_string(),
                            size_bytes: size,
                            description: format!("Downloaded installer package ({})", ext_lower),
                            safety: SafetyLevel::Review,
                        });
                    }
                }
            }
        }
    }

    items
}

pub fn scan_developer_junk() -> Vec<JunkItem> {
    let mut items = Vec::new();
    let home = match dirs_home() {
        Some(h) => h,
        None => return items,
    };

    let dev_targets = [
        (
            home.join("Library/Developer/Xcode/DerivedData"),
            "Xcode DerivedData",
            "Build artifacts and indexing cache from Xcode projects",
            SafetyLevel::Safe,
        ),
        (
            home.join("Library/Developer/CoreSimulator/Caches"),
            "iOS Simulator Caches",
            "Temporary runtime and device state caches for iOS Simulators",
            SafetyLevel::Safe,
        ),
        (
            home.join("Library/Caches/Homebrew"),
            "Homebrew Cache",
            "Cached package bottles and download archives",
            SafetyLevel::Safe,
        ),
        (
            home.join(".cargo/registry/cache"),
            "Cargo Registry Cache",
            "Downloaded .crate tarballs for Rust dependencies",
            SafetyLevel::Safe,
        ),
        (
            home.join(".gradle/caches"),
            "Gradle Build Cache",
            "Downloaded jars, dependencies and task execution caches",
            SafetyLevel::Safe,
        ),
        (
            home.join(".m2/repository"),
            "Maven Local Repository",
            "Cached Java artifacts and plugin dependencies",
            SafetyLevel::Review,
        ),
        (
            home.join(".npm/_cacache"),
            "npm Cache",
            "npm package tarballs and metadata cache",
            SafetyLevel::Safe,
        ),
        (
            home.join("Library/Caches/CocoaPods"),
            "CocoaPods Cache",
            "Downloaded pod repositories and specs",
            SafetyLevel::Safe,
        ),
        (
            home.join("Library/Caches/pip"),
            "pip Cache",
            "Cached Python wheels and tarballs",
            SafetyLevel::Safe,
        ),
    ];

    for (path, name, desc, safety) in dev_targets {
        if path.exists() {
            let size = calculate_path_size(&path);
            if size > 0 {
                items.push(JunkItem {
                    name: name.to_string(),
                    path: path.to_string_lossy().to_string(),
                    category: "Developer Junk".to_string(),
                    size_bytes: size,
                    description: desc.to_string(),
                    safety,
                });
            }
        }
    }

    items
}
