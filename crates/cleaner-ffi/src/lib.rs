uniffi::include_scaffolding!("cleaner_ffi");

use cleaner_core::models::{AppLeftover, CleanerEventListener};
use cleaner_core::{
    check_full_disk_access as core_check_fda, find_app_leftovers as core_find_leftovers,
    load_rules_from_dir, safe_trash_many as core_safe_trash_many,
    scan_all_junk as core_scan_junk, scan_installed_apps as core_scan_apps,
    scan_orphaned_leftovers as core_scan_orphaned, TrashWatcher,
};
use std::sync::Arc;

pub fn check_full_disk_access() -> bool {
    core_check_fda()
}

pub fn scan_installed_apps_json() -> String {
    let apps = core_scan_apps();
    serde_json::to_string(&apps).unwrap_or_else(|_| "[]".to_string())
}

pub fn find_app_leftovers_json(
    bundle_id: String,
    app_name: String,
    app_path: Option<String>,
    icon_path: Option<String>,
) -> String {
    let leftovers = core_find_leftovers(
        &bundle_id,
        &app_name,
        app_path.as_deref(),
        icon_path.as_deref(),
    );
    serde_json::to_string(&leftovers).unwrap_or_else(|_| "{}".to_string())
}

pub fn scan_orphaned_leftovers_json(rules_dir: String) -> String {
    let rules = if rules_dir.is_empty() {
        Vec::new()
    } else {
        load_rules_from_dir(&rules_dir)
    };
    let orphaned = core_scan_orphaned(&rules);
    serde_json::to_string(&orphaned).unwrap_or_else(|_| "[]".to_string())
}

pub fn scan_all_junk_json() -> String {
    let summary = core_scan_junk();
    serde_json::to_string(&summary).unwrap_or_else(|_| "{}".to_string())
}

pub fn safe_trash_paths_json(paths: Vec<String>) -> String {
    let result = core_safe_trash_many(&paths);
    serde_json::to_string(&result).unwrap_or_else(|_| "{}".to_string())
}

pub fn get_memory_stats_json() -> String {
    let stats = cleaner_core::get_memory_stats();
    serde_json::to_string(&stats).unwrap_or_else(|_| "{}".to_string())
}

pub fn get_top_memory_processes_json(limit: u32) -> String {
    let procs = cleaner_core::get_top_memory_processes(limit as usize);
    serde_json::to_string(&procs).unwrap_or_else(|_| "[]".to_string())
}

pub fn free_up_memory_json(pids_to_close: Vec<i32>) -> String {
    let result = cleaner_core::free_up_memory(&pids_to_close);
    serde_json::to_string(&result).unwrap_or_else(|_| "{}".to_string())
}

pub fn get_log_file_path() -> String {
    cleaner_core::get_log_file_path().to_string_lossy().to_string()
}

pub fn get_recent_logs(max_lines: u32) -> Vec<String> {
    cleaner_core::read_recent_logs(max_lines as usize)
}

pub trait CleanerWatcherCallback: Send + Sync {
    fn on_app_uninstalled(&self, leftover_json: String);
}

struct FfiEventListener {
    callback: Box<dyn CleanerWatcherCallback>,
}

impl CleanerEventListener for FfiEventListener {
    fn on_scan_progress(&self, _scanned_count: u64, _current_path: String) {}

    fn on_app_uninstalled_event(&self, leftover: AppLeftover) {
        if let Ok(json_str) = serde_json::to_string(&leftover) {
            self.callback.on_app_uninstalled(json_str);
        }
    }

    fn on_scan_completed(&self, _total_bytes: u64) {}
}

pub fn start_trash_watcher(callback: Box<dyn CleanerWatcherCallback>) {
    let listener = Arc::new(FfiEventListener { callback });
    if let Err(e) = TrashWatcher::start(listener) {
        log::error!("Failed to start TrashWatcher: {:?}", e);
    }
}
