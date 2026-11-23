use crate::error::CleanerError;
use crate::logger::{log_activity, log_deletion};
use crate::models::CleanResult;
use jwalk::WalkDir;
use std::path::{Path, PathBuf};

/// Check if the application has Full Disk Access (TCC permission).
/// On macOS, access to ~/Library/Containers or ~/Library/Safari requires Full Disk Access.
pub fn check_full_disk_access() -> bool {
    if let Some(home) = dirs_home() {
        let containers = home.join("Library").join("Containers");
        if containers.exists() {
            // Attempt to read directory entries
            return std::fs::read_dir(&containers).is_ok();
        }
    }
    true
}

/// Helper to get user's home directory
pub fn dirs_home() -> Option<PathBuf> {
    std::env::var_os("HOME").map(PathBuf::from)
}

/// Calculate the total size in bytes of a file or directory recursively
pub fn calculate_path_size<P: AsRef<Path>>(path: P) -> u64 {
    let p = path.as_ref();
    if !p.exists() {
        return 0;
    }

    if p.is_file() || p.is_symlink() {
        return p.metadata().map(|m| m.len()).unwrap_or(0);
    }

    WalkDir::new(p)
        .skip_hidden(false)
        .into_iter()
        .filter_map(|entry| entry.ok())
        .filter_map(|entry| entry.metadata().ok())
        .filter(|meta| meta.is_file())
        .map(|meta| meta.len())
        .sum()
}

/// Safe file removal: ALWAYS uses macOS Trash via the `trash` crate.
/// NEVER uses `std::fs::remove_dir_all`. Logs all activities to activity.log.
pub fn safe_trash<P: AsRef<Path>>(path: P) -> Result<(), CleanerError> {
    let path_ref = path.as_ref();
    if !path_ref.exists() {
        return Ok(());
    }

    let size = calculate_path_size(path_ref);
    let path_str = path_ref.to_string_lossy().to_string();

    match trash::delete(path_ref) {
        Ok(_) => {
            log_deletion("Trash Single", &path_str, size, true, None);
            Ok(())
        }
        Err(e) => {
            let err_msg = e.to_string();
            log_deletion("Trash Single", &path_str, size, false, Some(&err_msg));
            Err(CleanerError::Trash(err_msg))
        }
    }
}

/// Safely moves multiple paths to Trash, keeping track of freed bytes, failed paths,
/// and recording each deleted item into the activity log file with timestamp.
pub fn safe_trash_many(paths: &[String]) -> CleanResult {
    safe_trash_many_with_op(paths, "Batch Deletion")
}

pub fn safe_trash_many_with_op(paths: &[String], operation: &str) -> CleanResult {
    let mut success_count = 0u64;
    let mut freed_bytes = 0u64;
    let mut failed_paths = Vec::new();

    log_activity(
        "START",
        &format!("Starting operation '{}' on {} target path(s)", operation, paths.len()),
    );

    for path_str in paths {
        let path = Path::new(path_str);
        if !path.exists() {
            continue;
        }

        let size = calculate_path_size(path);
        match trash::delete(path) {
            Ok(_) => {
                success_count += 1;
                freed_bytes += size;
                log_deletion(operation, path_str, size, true, None);
            }
            Err(e) => {
                let err_str = e.to_string();
                log::error!("Failed to trash {}: {:?}", path_str, e);
                log_deletion(operation, path_str, size, false, Some(&err_str));
                failed_paths.push(path_str.clone());
            }
        }
    }

    log_activity(
        "COMPLETE",
        &format!(
            "Finished operation '{}': {} file(s) moved to trash, freed {} bytes, {} failed",
            operation, success_count, freed_bytes, failed_paths.len()
        ),
    );

    CleanResult {
        success_count,
        freed_bytes,
        failed_paths,
    }
}
