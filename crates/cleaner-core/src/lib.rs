pub mod error;
pub mod junk_cleaner;
pub mod leftovers;
pub mod logger;
pub mod memory;
pub mod models;
pub mod plist_parser;
pub mod rules;
pub mod security;
pub mod trash_watcher;

pub use error::CleanerError;
pub use junk_cleaner::{scan_all_junk, scan_developer_junk, scan_system_junk};
pub use leftovers::{
    find_app_leftovers, scan_installed_apps, scan_orphaned_leftovers,
};
pub use logger::{get_log_file_path, log_activity, log_deletion, read_recent_logs};
pub use memory::{free_up_memory, get_memory_stats, get_top_memory_processes, terminate_process};
pub use models::*;
pub use plist_parser::parse_app_bundle;
pub use rules::{load_rules_from_dir, CustomRule};
pub use security::{
    calculate_path_size, check_full_disk_access, safe_trash, safe_trash_many,
    safe_trash_many_with_op,
};
pub use trash_watcher::TrashWatcher;
