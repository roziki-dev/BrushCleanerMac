use crate::error::CleanerError;
use crate::leftovers::find_app_leftovers;
use crate::models::{AppLeftover, CleanerEventListener};
use crate::plist_parser::parse_app_bundle;
use crate::security::dirs_home;
use notify::{Config, Event, EventKind, RecommendedWatcher, RecursiveMode, Watcher};
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};
use std::thread;

pub struct TrashWatcher {
    _watcher: RecommendedWatcher,
    app_cache: Arc<Mutex<HashMap<PathBuf, (String, String)>>>,
}

impl TrashWatcher {
    pub fn start<L: CleanerEventListener>(listener: Arc<L>) -> Result<Self, CleanerError> {
        let app_cache = Arc::new(Mutex::new(HashMap::new()));
        Self::populate_cache(&app_cache);

        let cache_clone = Arc::clone(&app_cache);
        let listener_clone = Arc::clone(&listener);

        let mut watcher = RecommendedWatcher::new(
            move |res: Result<Event, notify::Error>| match res {
                Ok(event) => {
                    Self::handle_fs_event(event, &cache_clone, &listener_clone);
                }
                Err(e) => {
                    log::error!("Watcher error: {:?}", e);
                }
            },
            Config::default(),
        )?;

        // Watch /Applications
        let apps_dir = Path::new("/Applications");
        if apps_dir.exists() {
            let _ = watcher.watch(apps_dir, RecursiveMode::NonRecursive);
        }

        // Watch ~/Applications
        if let Some(home) = dirs_home() {
            let user_apps = home.join("Applications");
            if user_apps.exists() {
                let _ = watcher.watch(&user_apps, RecursiveMode::NonRecursive);
            }
        }

        Ok(Self {
            _watcher: watcher,
            app_cache,
        })
    }

    fn populate_cache(cache: &Arc<Mutex<HashMap<PathBuf, (String, String)>>>) {
        let mut dirs = vec![PathBuf::from("/Applications")];
        if let Some(home) = dirs_home() {
            dirs.push(home.join("Applications"));
        }

        let mut map = cache.lock().unwrap();
        for dir in dirs {
            if let Ok(entries) = std::fs::read_dir(dir) {
                for entry in entries.filter_map(|e| e.ok()) {
                    let path = entry.path();
                    if path.extension().and_then(|e| e.to_str()) == Some("app") {
                        if let Ok(info) = parse_app_bundle(&path) {
                            map.insert(path, (info.bundle_id, info.name));
                        }
                    }
                }
            }
        }
    }

    fn handle_fs_event<L: CleanerEventListener>(
        event: Event,
        cache: &Arc<Mutex<HashMap<PathBuf, (String, String)>>>,
        listener: &Arc<L>,
    ) {
        match event.kind {
            EventKind::Remove(_) | EventKind::Modify(_) => {
                for path in event.paths {
                    if path.extension().and_then(|e| e.to_str()) == Some("app") {
                        if !path.exists() {
                            // The app was moved to trash or removed!
                            let cached = {
                                let mut map = cache.lock().unwrap();
                                map.remove(&path)
                            };

                            let (bundle_id, name) = match cached {
                                Some((bid, name)) => (bid, name),
                                None => {
                                    let stem = path
                                        .file_stem()
                                        .and_then(|s| s.to_str())
                                        .unwrap_or("App")
                                        .to_string();
                                    (format!("com.unknown.{}", stem.to_lowercase()), stem)
                                }
                            };

                            log::info!("Detected app uninstallation: {} ({})", name, bundle_id);

                            let leftovers = find_app_leftovers(&bundle_id, &name, None, None);
                            if !leftovers.items.is_empty() {
                                listener.on_app_uninstalled_event(leftovers);
                            }
                        }
                    }
                }
            }
            EventKind::Create(_) => {
                for path in event.paths {
                    if path.extension().and_then(|e| e.to_str()) == Some("app") && path.exists() {
                        if let Ok(info) = parse_app_bundle(&path) {
                            let mut map = cache.lock().unwrap();
                            map.insert(path, (info.bundle_id, info.name));
                        }
                    }
                }
            }
            _ => {}
        }
    }
}
