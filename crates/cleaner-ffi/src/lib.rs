uniffi::include_scaffolding!("cleaner_ffi");

use cleaner_core::models::{AppLeftover, CleanerEventListener};
use cleaner_core::{
    check_full_disk_access as core_check_fda, find_app_leftovers as core_find_leftovers,
    load_rules_from_dir, safe_trash_many as core_safe_trash_many,
    safe_trash_many_with_op as core_safe_trash_many_with_op,
    scan_all_junk as core_scan_junk, scan_installed_apps as core_scan_apps,
    scan_orphaned_leftovers as core_scan_orphaned, TrashWatcher,
};
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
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

// ============================================================================
// Direct C-ABI FFI Exports for Static Linking into SwiftUI (Zero-dependency)
// ============================================================================

fn into_c_string(s: String) -> *mut c_char {
    CString::new(s)
        .unwrap_or_else(|_| CString::new("{}").unwrap())
        .into_raw()
}

unsafe fn from_c_str(ptr: *const c_char) -> String {
    if ptr.is_null() {
        return String::new();
    }
    CStr::from_ptr(ptr).to_string_lossy().into_owned()
}

#[no_mangle]
pub unsafe extern "C" fn cleaner_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        let _ = CString::from_raw(ptr);
    }
}

#[no_mangle]
pub extern "C" fn cleaner_check_full_disk_access() -> bool {
    core_check_fda()
}

#[no_mangle]
pub extern "C" fn cleaner_scan_installed_apps_json() -> *mut c_char {
    into_c_string(scan_installed_apps_json())
}

#[no_mangle]
pub unsafe extern "C" fn cleaner_find_app_leftovers_json(
    bundle_id: *const c_char,
    app_name: *const c_char,
    app_path: *const c_char,
    icon_path: *const c_char,
) -> *mut c_char {
    let bid = from_c_str(bundle_id);
    let name = from_c_str(app_name);
    let ap = from_c_str(app_path);
    let ip = from_c_str(icon_path);
    let res = find_app_leftovers_json(
        bid,
        name,
        if ap.is_empty() { None } else { Some(ap) },
        if ip.is_empty() { None } else { Some(ip) },
    );
    into_c_string(res)
}

#[no_mangle]
pub unsafe extern "C" fn cleaner_scan_orphaned_leftovers_json(
    rules_dir: *const c_char,
) -> *mut c_char {
    let dir = from_c_str(rules_dir);
    into_c_string(scan_orphaned_leftovers_json(dir))
}

#[no_mangle]
pub extern "C" fn cleaner_scan_all_junk_json() -> *mut c_char {
    into_c_string(scan_all_junk_json())
}

#[no_mangle]
pub unsafe extern "C" fn cleaner_safe_trash_paths_json(
    paths_json: *const c_char,
    operation: *const c_char,
) -> *mut c_char {
    let raw_paths = from_c_str(paths_json);
    let op = from_c_str(operation);
    let paths: Vec<String> = serde_json::from_str(&raw_paths).unwrap_or_default();
    let op_name = if op.is_empty() { "App Cleanup" } else { &op };
    let res = core_safe_trash_many_with_op(&paths, op_name);
    into_c_string(serde_json::to_string(&res).unwrap_or_else(|_| "{}".to_string()))
}

#[no_mangle]
pub extern "C" fn cleaner_get_memory_stats_json() -> *mut c_char {
    into_c_string(get_memory_stats_json())
}

#[no_mangle]
pub extern "C" fn cleaner_get_top_memory_processes_json(limit: u32) -> *mut c_char {
    into_c_string(get_top_memory_processes_json(limit))
}

#[no_mangle]
pub unsafe extern "C" fn cleaner_free_up_memory_json(pids_json: *const c_char) -> *mut c_char {
    let raw = from_c_str(pids_json);
    let pids: Vec<i32> = serde_json::from_str(&raw).unwrap_or_default();
    into_c_string(free_up_memory_json(pids))
}

#[no_mangle]
pub extern "C" fn cleaner_get_log_file_path() -> *mut c_char {
    into_c_string(get_log_file_path())
}

#[no_mangle]
pub unsafe extern "C" fn cleaner_log_activity(level: *const c_char, message: *const c_char) {
    let lvl = from_c_str(level);
    let msg = from_c_str(message);
    cleaner_core::log_activity(&lvl, &msg);
}

#[no_mangle]
pub unsafe extern "C" fn cleaner_log_deletion(
    operation: *const c_char,
    path: *const c_char,
    size_bytes: u64,
    success: bool,
    error: *const c_char,
) {
    let op = from_c_str(operation);
    let p = from_c_str(path);
    let err = from_c_str(error);
    cleaner_core::log_deletion(
        &op,
        &p,
        size_bytes,
        success,
        if err.is_empty() { None } else { Some(err.as_str()) },
    );
}
