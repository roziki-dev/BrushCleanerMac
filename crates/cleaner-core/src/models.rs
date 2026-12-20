use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum SafetyLevel {
    Safe,    // Safe for automated cleanup (caches, temporary logs)
    Review,  // Requires user confirmation (leftovers from uninstalled apps)
    Caution, // Settings or developer dependencies
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LeftoverItem {
    pub path: String,
    pub size_bytes: u64,
    pub category: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AppLeftover {
    pub app_name: String,
    pub bundle_id: String,
    pub icon_path: Option<String>,
    pub app_path: Option<String>,
    pub items: Vec<LeftoverItem>,
    pub total_bytes: u64,
    pub safety: SafetyLevel,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct JunkItem {
    pub name: String,
    pub path: String,
    pub category: String,
    pub size_bytes: u64,
    pub description: String,
    pub safety: SafetyLevel,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct JunkScanSummary {
    pub system_junk: Vec<JunkItem>,
    pub developer_junk: Vec<JunkItem>,
    pub total_system_bytes: u64,
    pub total_dev_bytes: u64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FailedCleanItem {
    pub path: String,
    pub reason: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CleanResult {
    pub success_count: u64,
    pub freed_bytes: u64,
    pub failed_paths: Vec<String>,
    #[serde(default)]
    pub failed_items: Vec<FailedCleanItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MemoryStats {
    pub total_bytes: u64,
    pub used_bytes: u64,
    pub available_bytes: u64,
    pub active_bytes: u64,
    pub wired_bytes: u64,
    pub compressed_bytes: u64,
    pub inactive_bytes: u64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProcessMemoryInfo {
    pub pid: i32,
    pub name: String,
    pub command: String,
    pub memory_bytes: u64,
    pub cpu_percent: f64,
    pub is_protected: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MemoryFreeResult {
    pub before_available_bytes: u64,
    pub after_available_bytes: u64,
    pub freed_bytes: u64,
    pub closed_pids: Vec<i32>,
}

pub trait CleanerEventListener: Send + Sync + 'static {
    fn on_scan_progress(&self, scanned_count: u64, current_path: String);
    fn on_app_uninstalled_event(&self, leftover: AppLeftover);
    fn on_scan_completed(&self, total_bytes: u64);
}
