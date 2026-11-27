use crate::logger::log_activity;
use crate::models::{MemoryFreeResult, MemoryStats, ProcessMemoryInfo};
use std::collections::HashSet;
use std::path::Path;
use std::process::Command;
use std::thread;
use std::time::Duration;

/// Read live macOS physical & virtual memory stats using `sysctl` and `vm_stat`
pub fn get_memory_stats() -> MemoryStats {
    let total_bytes = read_total_memory_bytes();
    let (page_size, active, wired, compressed, inactive, free, speculative) = read_vm_stat_pages();

    let active_bytes = active.saturating_mul(page_size);
    let wired_bytes = wired.saturating_mul(page_size);
    let compressed_bytes = compressed.saturating_mul(page_size);
    let inactive_bytes = inactive.saturating_mul(page_size);
    let free_bytes = free.saturating_mul(page_size);
    let spec_bytes = speculative.saturating_mul(page_size);

    let used_bytes = (active_bytes + wired_bytes + compressed_bytes).min(total_bytes);
    let available_bytes = (free_bytes + inactive_bytes + spec_bytes).min(total_bytes);

    MemoryStats {
        total_bytes,
        used_bytes,
        available_bytes,
        active_bytes,
        wired_bytes,
        compressed_bytes,
        inactive_bytes,
    }
}

/// List top memory-consuming processes sorted by RSS descending
pub fn get_top_memory_processes(limit: usize) -> Vec<ProcessMemoryInfo> {
    let protected_names: HashSet<&'static str> = [
        "kernel_task",
        "launchd",
        "WindowServer",
        "Finder",
        "Dock",
        "SystemUIServer",
        "loginwindow",
        "mds",
        "mds_stores",
        "coreaudiod",
        "BrushCleanerMac",
        "brush-cleaner",
        "ControlCenter",
        "NotificationCenter",
    ]
    .into_iter()
    .collect();

    let current_pid = std::process::id() as i32;
    let output = match Command::new("/bin/ps")
        .args(["-axm", "-o", "pid=,rss=,pcpu=,comm="])
        .output()
    {
        Ok(o) => o,
        Err(e) => {
            log_activity("ERROR", &format!("Failed to list processes: {}", e));
            return Vec::new();
        }
    };

    let stdout = String::from_utf8_lossy(&output.stdout);
    let mut results = Vec::new();

    for line in stdout.lines() {
        let trimmed = line.trim();
        if trimmed.is_empty() {
            continue;
        }

        let mut parts = trimmed.split_whitespace();
        let pid: i32 = match parts.next().and_then(|s| s.parse().ok()) {
            Some(p) => p,
            None => continue,
        };
        let rss_kb: u64 = match parts.next().and_then(|s| s.parse().ok()) {
            Some(r) => r,
            None => continue,
        };
        let cpu_percent: f64 = parts
            .next()
            .and_then(|s| s.replace(',', ".").parse().ok())
            .unwrap_or(0.0);
        let command: String = parts.collect::<Vec<&str>>().join(" ");
        if command.is_empty() {
            continue;
        }

        let memory_bytes = rss_kb.saturating_mul(1024);
        if memory_bytes < 10 * 1024 * 1024 {
            continue;
        }

        let name = Path::new(&command)
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or(&command)
            .to_string();

        let is_protected = protected_names.contains(name.as_str())
            || pid <= 1
            || pid == current_pid
            || command.starts_with("/System/Library/")
            || command.starts_with("/usr/libexec/")
            || command.starts_with("/usr/sbin/");

        results.push(ProcessMemoryInfo {
            pid,
            name,
            command,
            memory_bytes,
            cpu_percent,
            is_protected,
        });

        if results.len() >= limit {
            break;
        }
    }

    results
}

/// Gracefully terminate a non-protected process using SIGTERM and log the event
pub fn terminate_process(pid: i32, name: &str, memory_bytes: u64) -> bool {
    let current_pid = std::process::id() as i32;
    if pid <= 1 || pid == current_pid {
        return false;
    }

    let ok = Command::new("/bin/kill")
        .args(["-TERM", &pid.to_string()])
        .status()
        .map(|s| s.success())
        .unwrap_or(false);

    let status = if ok {
        "Terminated cleanly"
    } else {
        "Failed to terminate"
    };

    log_activity(
        "MEMORY",
        &format!(
            "Process: {} (PID {}) | Memory: {} bytes | Status: {}",
            name, pid, memory_bytes, status
        ),
    );

    ok
}

/// Free up inactive/purgeable RAM and optionally close selected non-protected PIDs
pub fn free_up_memory(pids_to_close: &[i32]) -> MemoryFreeResult {
    let before = get_memory_stats();
    let procs = get_top_memory_processes(100);
    let mut closed_pids = Vec::new();
    let mut closed_estimated_bytes = 0u64;

    for &pid in pids_to_close {
        if let Some(proc_info) = procs.iter().find(|p| p.pid == pid && !p.is_protected) {
            if terminate_process(proc_info.pid, &proc_info.name, proc_info.memory_bytes) {
                closed_pids.push(proc_info.pid);
                closed_estimated_bytes += proc_info.memory_bytes;
            }
        }
    }

    // Attempt macOS disk cache purge if permissions allow (silently ignored otherwise)
    let _ = Command::new("/usr/sbin/purge").status();
    thread::sleep(Duration::from_millis(400));

    let after = get_memory_stats();
    let delta = after.available_bytes.saturating_sub(before.available_bytes);
    let freed_bytes = if !closed_pids.is_empty() {
        delta.max(closed_estimated_bytes)
    } else {
        delta
    };

    log_activity(
        "MEMORY",
        &format!(
            "Free Up RAM completed | Closed {} process(es) | Freed: {} bytes | Available RAM: {} bytes",
            closed_pids.len(),
            freed_bytes,
            after.available_bytes
        ),
    );

    MemoryFreeResult {
        before_available_bytes: before.available_bytes,
        after_available_bytes: after.available_bytes,
        freed_bytes,
        closed_pids,
    }
}

fn read_total_memory_bytes() -> u64 {
    Command::new("/usr/sbin/sysctl")
        .args(["-n", "hw.memsize"])
        .output()
        .ok()
        .and_then(|o| String::from_utf8(o.stdout).ok())
        .and_then(|s| s.trim().parse::<u64>().ok())
        .unwrap_or(0)
}

fn read_vm_stat_pages() -> (u64, u64, u64, u64, u64, u64, u64) {
    let output = match Command::new("/usr/bin/vm_stat").output() {
        Ok(o) => o,
        Err(_) => return (4096, 0, 0, 0, 0, 0, 0),
    };

    let stdout = String::from_utf8_lossy(&output.stdout);
    let mut page_size = 16384u64; // Default Apple Silicon page size
    let mut active = 0u64;
    let mut wired = 0u64;
    let mut compressed = 0u64;
    let mut inactive = 0u64;
    let mut free = 0u64;
    let mut speculative = 0u64;

    for line in stdout.lines() {
        if line.contains("page size of") {
            if let Some(num) = line
                .split("page size of")
                .nth(1)
                .and_then(|s| s.split_whitespace().next())
                .and_then(|s| s.parse::<u64>().ok())
            {
                page_size = num;
            }
            continue;
        }

        let parse_val = |l: &str| -> u64 {
            l.split(':')
                .nth(1)
                .map(|s| s.trim().trim_end_matches('.'))
                .and_then(|s| s.parse::<u64>().ok())
                .unwrap_or(0)
        };

        if line.starts_with("Pages active:") {
            active = parse_val(line);
        } else if line.starts_with("Pages wired down:") {
            wired = parse_val(line);
        } else if line.starts_with("Pages occupied by compressor:") {
            compressed = parse_val(line);
        } else if line.starts_with("Pages inactive:") {
            inactive = parse_val(line);
        } else if line.starts_with("Pages free:") {
            free = parse_val(line);
        } else if line.starts_with("Pages speculative:") {
            speculative = parse_val(line);
        }
    }

    (page_size, active, wired, compressed, inactive, free, speculative)
}
