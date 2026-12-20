use crate::error::CleanerError;
use crate::logger::{log_activity, log_deletion};
use crate::models::{CleanResult, FailedCleanItem};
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

/// Move a path to macOS Trash using native NSFileManager (`trashItemAtURL`) instead of
/// Finder AppleScript (`osascript`), avoiding TCC AppleEvents error -1743 in bundled .app builds.
/// Falls back to atomic `std::fs::rename` into `~/.Trash` if `NSFileManager` declines a user path.
fn move_to_macos_trash(path: &Path) -> Result<(), String> {
    let primary_err: String;

    #[cfg(target_os = "macos")]
    {
        use trash::macos::{DeleteMethod, TrashContextExtMacos};
        let mut ctx = trash::TrashContext::new();
        ctx.set_delete_method(DeleteMethod::NsFileManager);
        match ctx.delete(path) {
            Ok(_) if path.symlink_metadata().is_err() => return Ok(()),
            Ok(_) => {
                primary_err = "Item still exists after Trash operation".to_string();
            }
            Err(e) => {
                primary_err = e.to_string();
            }
        }
    }

    #[cfg(not(target_os = "macos"))]
    {
        match trash::delete(path) {
            Ok(_) if path.symlink_metadata().is_err() => return Ok(()),
            Ok(_) => {
                primary_err = "Item still exists after Trash operation".to_string();
            }
            Err(e) => {
                primary_err = e.to_string();
            }
        }
    }

    // Fallback: atomic move directly into ~/.Trash without overwriting existing Trash items
    let home = dirs_home().ok_or_else(|| primary_err.clone())?;
    let trash_dir = home.join(".Trash");
    if !trash_dir.exists() {
        return Err(primary_err);
    }

    let dest = unique_trash_destination(&trash_dir, path);
    match std::fs::rename(path, &dest) {
        Ok(_) if path.symlink_metadata().is_err() => Ok(()),
        Ok(_) => Err("Item still exists after moving to Trash".to_string()),
        Err(e) => Err(e.to_string()),
    }
}

fn unique_trash_destination(trash_dir: &Path, source: &Path) -> PathBuf {
    let base_name = source
        .file_name()
        .map(|n| n.to_string_lossy().to_string())
        .unwrap_or_else(|| "trashed_item".to_string());

    let initial = trash_dir.join(&base_name);
    if initial.symlink_metadata().is_err() {
        return initial;
    }

    let millis = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_millis())
        .unwrap_or(0);

    for attempt in 0..100u32 {
        let candidate = trash_dir.join(format!("{}_{}_{}", millis, attempt, base_name));
        if candidate.symlink_metadata().is_err() {
            return candidate;
        }
    }
    trash_dir.join(format!("{}_{}", millis, base_name))
}

/// Safe file removal: ALWAYS moves to macOS Trash (NSFileManager / ~/.Trash).
/// NEVER permanently deletes files. Logs all activities to activity.log.
pub fn safe_trash<P: AsRef<Path>>(path: P) -> Result<(), CleanerError> {
    let path_ref = path.as_ref();
    if path_ref.symlink_metadata().is_err() {
        return Ok(());
    }

    let size = calculate_path_size(path_ref);
    let path_str = path_ref.to_string_lossy().to_string();

    match move_to_macos_trash(path_ref) {
        Ok(_) => {
            log_deletion("Trash Single", &path_str, size, true, None);
            Ok(())
        }
        Err(err_msg) => {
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
    let mut failed_items = Vec::new();

    log_activity(
        "START",
        &format!("Starting operation '{}' on {} target path(s)", operation, paths.len()),
    );

    for path_str in paths {
        let path = Path::new(path_str);
        match path.symlink_metadata() {
            Ok(_) => {}
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => {
                continue;
            }
            Err(e) => {
                let err_str = e.to_string();
                log::error!("Cannot access {}: {}", path_str, err_str);
                log_deletion(operation, path_str, 0, false, Some(&err_str));
                failed_paths.push(path_str.clone());
                failed_items.push(FailedCleanItem {
                    path: path_str.clone(),
                    reason: err_str,
                });
                continue;
            }
        }

        let size = calculate_path_size(path);
        match move_to_macos_trash(path) {
            Ok(_) => {
                success_count += 1;
                freed_bytes += size;
                log_deletion(operation, path_str, size, true, None);
            }
            Err(err_str) => {
                log::error!("Failed to trash {}: {}", path_str, err_str);
                log_deletion(operation, path_str, size, false, Some(&err_str));
                failed_paths.push(path_str.clone());
                failed_items.push(FailedCleanItem {
                    path: path_str.clone(),
                    reason: err_str,
                });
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
        failed_items,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_unique_trash_destination_avoids_collision() {
        let tmp = std::env::temp_dir().join(format!("brushcleaner_trash_test_{}", std::process::id()));
        std::fs::create_dir_all(&tmp).unwrap();
        let existing = tmp.join("Codex.dmg");
        std::fs::write(&existing, b"existing").unwrap();

        let src = PathBuf::from("/Users/test/Downloads/Codex.dmg");
        let dest = unique_trash_destination(&tmp, &src);
        assert_ne!(dest, existing);
        assert!(dest.to_string_lossy().contains("Codex.dmg"));

        let _ = std::fs::remove_file(&existing);
        let _ = std::fs::remove_dir(&tmp);
    }

    #[test]
    fn test_failed_trash_records_path_and_reason_without_deleting() {
        use std::os::unix::fs::PermissionsExt;

        let base = std::env::temp_dir().join(format!("brushcleaner_fail_test_{}", std::process::id()));
        let locked_dir = base.join("locked");
        let target_file = locked_dir.join("undeletable.cache");

        std::fs::create_dir_all(&locked_dir).unwrap();
        std::fs::write(&target_file, b"keep-me").unwrap();
        // Remove write/execute permission on parent so trashing/renaming fails
        std::fs::set_permissions(&locked_dir, std::fs::Permissions::from_mode(0o555)).unwrap();

        let target_str = target_file.to_string_lossy().to_string();
        let res = safe_trash_many_with_op(&[target_str.clone()], "Test Failed Clean");

        // Restore permissions so we can verify & clean up
        std::fs::set_permissions(&locked_dir, std::fs::Permissions::from_mode(0o755)).unwrap();

        assert_eq!(res.success_count, 0);
        assert_eq!(res.failed_paths, vec![target_str.clone()]);
        assert_eq!(res.failed_items.len(), 1);
        assert_eq!(res.failed_items[0].path, target_str);
        assert!(!res.failed_items[0].reason.is_empty());
        assert!(target_file.exists(), "Failed item must remain untouched on disk");

        let _ = std::fs::remove_dir_all(&base);
    }
}
