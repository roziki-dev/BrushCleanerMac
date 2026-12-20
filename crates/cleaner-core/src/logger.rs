use crate::security::dirs_home;
use chrono::Local;
use std::fs::{create_dir_all, OpenOptions};
use std::io::{BufRead, BufReader, Write};
use std::path::PathBuf;
use std::sync::Mutex;

static LOG_MUTEX: Mutex<()> = Mutex::new(());

/// Returns the primary log file path at ~/Library/Logs/BrushCleanerMac/activity.log
pub fn get_log_file_path() -> PathBuf {
    if let Some(home) = dirs_home() {
        let logs_dir = home.join("Library").join("Logs").join("BrushCleanerMac");
        let _ = create_dir_all(&logs_dir);
        logs_dir.join("activity.log")
    } else {
        PathBuf::from("brush-cleaner-activity.log")
    }
}

/// Append a general activity line to the log file with current timestamp
pub fn log_activity(level: &str, message: &str) {
    let _lock = LOG_MUTEX.lock().unwrap();
    let log_path = get_log_file_path();
    let timestamp = Local::now().format("%Y-%m-%d %H:%M:%S").to_string();
    let line = format!("[{}] [{}] {}\n", timestamp, level, message);

    if let Ok(mut file) = OpenOptions::new().create(true).append(true).open(&log_path) {
        let _ = file.write_all(line.as_bytes());
    }
}

/// Specifically logs file deletion activity with date/time, operation, file path, size, and status
pub fn log_deletion(
    operation: &str,
    file_path: &str,
    size_bytes: u64,
    success: bool,
    error: Option<&str>,
) {
    let _lock = LOG_MUTEX.lock().unwrap();
    let log_path = get_log_file_path();
    let timestamp = Local::now().format("%Y-%m-%d %H:%M:%S").to_string();

    let size_str = format_bytes(size_bytes);
    let status_str = if success {
        "Moved to macOS Trash".to_string()
    } else {
        format!("FAILED - {}", error.unwrap_or("Unknown error"))
    };

    let line = format!(
        "[{}] [DELETED] Operation: {} | Path: {} | Size: {} | Status: {}\n",
        timestamp, operation, file_path, size_str, status_str
    );

    if let Ok(mut file) = OpenOptions::new().create(true).append(true).open(&log_path) {
        let _ = file.write_all(line.as_bytes());
    }
}

/// Read the most recent N lines from the log file
pub fn read_recent_logs(max_lines: usize) -> Vec<String> {
    let log_path = get_log_file_path();
    if !log_path.exists() {
        return Vec::new();
    }

    if let Ok(file) = std::fs::File::open(&log_path) {
        let reader = BufReader::new(file);
        let lines: Vec<String> = reader.lines().filter_map(|l| l.ok()).collect();
        let start = if lines.len() > max_lines {
            lines.len() - max_lines
        } else {
            0
        };
        return lines[start..].to_vec();
    }
    Vec::new()
}

fn format_bytes(bytes: u64) -> String {
    const KB: u64 = 1024;
    const MB: u64 = 1024 * KB;
    const GB: u64 = 1024 * MB;

    if bytes >= GB {
        format!("{:.2} GB", bytes as f64 / GB as f64)
    } else if bytes >= MB {
        format!("{:.2} MB", bytes as f64 / MB as f64)
    } else if bytes >= KB {
        format!("{:.2} KB", bytes as f64 / KB as f64)
    } else {
        format!("{} B", bytes)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_log_file_path() {
        let path = get_log_file_path();
        assert!(path.to_string_lossy().contains("activity.log"));
    }

    #[test]
    fn test_log_deletion_format() {
        log_deletion("Test Op", "/tmp/test_file.txt", 1024 * 1024, true, None);
        let recent = read_recent_logs(20);
        let matched = recent
            .iter()
            .rev()
            .find(|line| line.contains("Test Op") && line.contains("/tmp/test_file.txt"))
            .expect("Expected deletion log entry in recent logs");
        assert!(matched.contains("[DELETED]"));
        assert!(matched.contains("1.00 MB"));
        assert!(matched.contains("Status: Moved to macOS Trash"));
    }
}
