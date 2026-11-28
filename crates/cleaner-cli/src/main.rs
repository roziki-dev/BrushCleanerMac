use clap::{Parser, Subcommand};
use cleaner_core::models::{AppLeftover, CleanerEventListener};
use cleaner_core::*;
use std::sync::Arc;
use std::thread;
use std::time::Duration;

#[derive(Parser)]
#[command(name = "brush-cleaner")]
#[command(about = "High-performance, open-source macOS cleaner written in Rust", long_about = None)]
#[command(version)]
struct Cli {
    #[command(subcommand)]
    command: Commands,
}

#[derive(Subcommand)]
enum Commands {
    /// Scan installed applications and their leftover sizes
    Apps,
    /// Scan orphaned leftovers from uninstalled applications
    Orphaned {
        #[arg(short, long, default_value = "./rules")]
        rules_dir: String,
    },
    /// Clean all orphaned leftovers safely using macOS Trash
    CleanOrphaned {
        #[arg(short, long, default_value = "./rules")]
        rules_dir: String,
    },
    /// Run a complete Smart Care overview scan (apps, orphaned, junk, RAM)
    SmartCare {
        #[arg(short, long, default_value = "./rules")]
        rules_dir: String,
        /// Automatically clean safe junk & orphaned files
        #[arg(long, default_value_t = false)]
        clean: bool,
    },
    /// Scan system and developer junk
    Junk,
    /// Clean developer and system junk safely using macOS Trash
    CleanJunk {
        #[arg(long, default_value_t = true)]
        safe_only: bool,
    },
    /// Find and clean leftovers for a specific app
    Uninstall {
        target: String,
    },
    /// View recent activity and deletion logs
    Logs {
        #[arg(short, long, default_value_t = 50)]
        lines: usize,
        #[arg(short, long)]
        open: bool,
    },
    /// Inspect RAM usage and top memory-consuming processes
    Memory {
        #[arg(short, long, default_value_t = 15)]
        limit: usize,
    },
    /// Free up inactive RAM and optionally terminate specified PIDs
    FreeMemory {
        #[arg(long)]
        pids: Vec<i32>,
    },
    /// Start the background FSEvents Trash Watcher daemon
    Watch,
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

struct CliEventListener;
impl CleanerEventListener for CliEventListener {
    fn on_scan_progress(&self, _count: u64, _path: String) {}
    fn on_app_uninstalled_event(&self, leftover: AppLeftover) {
        println!(
            "\n🔔 [Trash Watcher] Application uninstalled: {} ({})",
            leftover.app_name, leftover.bundle_id
        );
        println!(
            "   Found {} leftover items totaling {}",
            leftover.items.len(),
            format_bytes(leftover.total_bytes)
        );
        for item in &leftover.items {
            println!("   - [{}] {} ({})", item.category, item.path, format_bytes(item.size_bytes));
        }
    }
    fn on_scan_completed(&self, _bytes: u64) {}
}

fn main() {
    env_logger::init();
    let cli = Cli::parse();

    let fda = check_full_disk_access();
    if !fda {
        eprintln!("⚠️  Warning: Full Disk Access is NOT granted.");
        eprintln!("   Grant Full Disk Access in System Settings -> Privacy & Security for complete scanning.\n");
    }

    match cli.command {
        Commands::Apps => {
            println!("🔍 Scanning installed applications...");
            let apps = scan_installed_apps();
            println!("Found {} applications:\n", apps.len());
            for app in apps {
                let leftovers = find_app_leftovers(
                    &app.bundle_id,
                    &app.name,
                    Some(&app.app_path),
                    app.icon_path.as_deref(),
                );
                let flag = if app.is_protected { " [🔒 macOS Protected]" } else { "" };
                println!(
                    "• {}{} (Bundle: {}) - Leftover items: {}, Total: {}",
                    app.name,
                    flag,
                    if app.bundle_id.is_empty() { "N/A" } else { &app.bundle_id },
                    leftovers.items.len(),
                    format_bytes(leftovers.total_bytes)
                );
            }
        }
        Commands::Orphaned { rules_dir } => {
            println!("🔍 Scanning orphaned leftovers in ~/Library (rules: {})...", rules_dir);
            let rules = load_rules_from_dir(&rules_dir);
            let orphaned = scan_orphaned_leftovers(&rules);
            println!("Found {} orphaned application directories:\n", orphaned.len());

            let mut grand_total = 0u64;
            for item in orphaned {
                grand_total += item.total_bytes;
                println!(
                    "• {} - Total: {}",
                    item.app_name,
                    format_bytes(item.total_bytes)
                );
                for sub in item.items {
                    println!("    [{}] {} ({})", sub.category, sub.path, format_bytes(sub.size_bytes));
                }
            }
            println!("\nTotal reclaimable orphaned space: {}", format_bytes(grand_total));
        }
        Commands::CleanOrphaned { rules_dir } => {
            println!("🧹 Cleaning orphaned leftovers (rules: {})...", rules_dir);
            let rules = load_rules_from_dir(&rules_dir);
            let orphaned = scan_orphaned_leftovers(&rules);
            let paths: Vec<String> = orphaned
                .into_iter()
                .flat_map(|o| o.items.into_iter().map(|i| i.path))
                .collect();
            if paths.is_empty() {
                println!("✅ No orphaned leftovers to clean.");
            } else {
                let res = safe_trash_many_with_op(&paths, "CLI Clean Orphaned");
                println!(
                    "✅ Moved {} orphaned item(s) to macOS Trash (freed {}).",
                    res.success_count,
                    format_bytes(res.freed_bytes)
                );
                println!("   Activity logged to: {}", get_log_file_path().display());
            }
        }
        Commands::SmartCare { rules_dir, clean } => {
            println!("⚡ Running Smart Care scan...\n");
            let apps = scan_installed_apps();
            let rules = load_rules_from_dir(&rules_dir);
            let orphaned = scan_orphaned_leftovers(&rules);
            let junk = scan_all_junk();
            let mem = get_memory_stats();

            let orphan_bytes: u64 = orphaned.iter().map(|o| o.total_bytes).sum();
            let junk_bytes = junk.total_system_bytes + junk.total_dev_bytes;
            let total_reclaimable = orphan_bytes + junk_bytes;

            println!("📦 Installed Applications : {} ({} macOS protected)", apps.len(), apps.iter().filter(|a| a.is_protected).count());
            println!("🧹 System & Dev Junk      : {}", format_bytes(junk_bytes));
            println!("📂 Orphaned Residues      : {} ({} folders)", format_bytes(orphan_bytes), orphaned.len());
            println!("🧠 Memory (RAM)           : {} used / {} available (Total {})", format_bytes(mem.used_bytes), format_bytes(mem.available_bytes), format_bytes(mem.total_bytes));
            println!("✨ Total Reclaimable      : {}\n", format_bytes(total_reclaimable));

            if clean {
                let mut paths: Vec<String> = junk
                    .system_junk
                    .into_iter()
                    .chain(junk.developer_junk.into_iter())
                    .filter(|j| j.safety == SafetyLevel::Safe)
                    .map(|j| j.path)
                    .collect();
                for o in orphaned {
                    for item in o.items {
                        paths.push(item.path);
                    }
                }
                let res = safe_trash_many_with_op(&paths, "CLI Smart Care Clean");
                println!(
                    "✅ Smart Care moved {} item(s) to Trash, freed {}.",
                    res.success_count,
                    format_bytes(res.freed_bytes)
                );
                println!("   Activity logged to: {}", get_log_file_path().display());
            } else {
                println!("Tip: run `brush-cleaner smart-care --clean` to clean safe items automatically.");
            }
        }
        Commands::Junk => {
            println!("🔍 Scanning system and developer junk...");
            let summary = scan_all_junk();

            println!("\n📦 System Junk ({}):", format_bytes(summary.total_system_bytes));
            for item in &summary.system_junk {
                println!(
                    "  - [{}] {} ({})",
                    item.category, item.name, format_bytes(item.size_bytes)
                );
            }

            println!("\n🛠️ Developer Junk ({}):", format_bytes(summary.total_dev_bytes));
            for item in &summary.developer_junk {
                println!(
                    "  - [{}] {} ({})",
                    item.category, item.name, format_bytes(item.size_bytes)
                );
            }

            let grand_total = summary.total_system_bytes + summary.total_dev_bytes;
            println!("\nTotal cleanable junk: {}", format_bytes(grand_total));
        }
        Commands::CleanJunk { safe_only } => {
            println!("🧹 Cleaning junk (safe_only: {})...", safe_only);
            let summary = scan_all_junk();
            let mut paths_to_trash = Vec::new();

            for item in summary.system_junk {
                if !safe_only || item.safety == SafetyLevel::Safe {
                    paths_to_trash.push(item.path);
                }
            }
            for item in summary.developer_junk {
                if !safe_only || item.safety == SafetyLevel::Safe {
                    paths_to_trash.push(item.path);
                }
            }

            let result = safe_trash_many_with_op(&paths_to_trash, "CLI Clean Junk");
            println!(
                "✅ Cleaned {} items, freed {} (safely moved to macOS Trash).",
                result.success_count,
                format_bytes(result.freed_bytes)
            );
            println!("   Activity logged to: {}", get_log_file_path().display());
            if !result.failed_paths.is_empty() {
                println!("⚠️ Failed to trash {} paths.", result.failed_paths.len());
            }
        }
        Commands::Uninstall { target } => {
            println!("🔍 Searching for application matching: {}", target);
            let apps = scan_installed_apps();
            let matched = apps.into_iter().find(|a| {
                a.name.to_lowercase().contains(&target.to_lowercase())
                    || a.bundle_id.to_lowercase().contains(&target.to_lowercase())
            });

            match matched {
                Some(app) => {
                    if app.is_protected {
                        println!(
                            "🛡️  Blocked: '{}' ({}) is a protected macOS built-in application and cannot be uninstalled.",
                            app.name, app.bundle_id
                        );
                        log_activity(
                            "PROTECTED",
                            &format!("CLI blocked uninstall attempt for macOS built-in app: {} ({})", app.name, app.bundle_id),
                        );
                        return;
                    }
                    let leftovers = find_app_leftovers(
                        &app.bundle_id,
                        &app.name,
                        Some(&app.app_path),
                        app.icon_path.as_deref(),
                    );
                    println!(
                        "Found {}: {} items totaling {}",
                        app.name,
                        leftovers.items.len(),
                        format_bytes(leftovers.total_bytes)
                    );
                    let paths: Vec<String> = leftovers.items.into_iter().map(|i| i.path).collect();
                    let op_name = format!("CLI Uninstall App ({})", app.name);
                    let res = safe_trash_many_with_op(&paths, &op_name);
                    println!(
                        "✅ Successfully moved {} items to Trash (freed {}).",
                        res.success_count,
                        format_bytes(res.freed_bytes)
                    );
                    println!("   Activity logged to: {}", get_log_file_path().display());
                }
                None => {
                    println!("❌ No installed application found matching '{}'", target);
                }
            }
        }
        Commands::Logs { lines, open } => {
            let log_path = get_log_file_path();
            println!("📄 Activity Log location: {}", log_path.display());
            if open {
                let _ = std::process::Command::new("open").arg(&log_path).spawn();
                println!("Opened log file in default application.");
            } else {
                let entries = read_recent_logs(lines);
                if entries.is_empty() {
                    println!("No activity logs recorded yet.");
                } else {
                    println!("--- Last {} Log Entries ---", entries.len());
                    for line in entries {
                        println!("{}", line);
                    }
                }
            }
        }
        Commands::Memory { limit } => {
            let stats = get_memory_stats();
            println!("🧠 Memory Overview:");
            println!(
                "   Total: {} | Used: {} | Available: {}",
                format_bytes(stats.total_bytes),
                format_bytes(stats.used_bytes),
                format_bytes(stats.available_bytes)
            );
            println!(
                "   Active: {} | Wired: {} | Compressed: {} | Purgeable: {}\n",
                format_bytes(stats.active_bytes),
                format_bytes(stats.wired_bytes),
                format_bytes(stats.compressed_bytes),
                format_bytes(stats.inactive_bytes)
            );
            let procs = get_top_memory_processes(limit);
            println!("Top {} Memory Consumers:", procs.len());
            for p in procs {
                let tag = if p.is_protected { " [Protected]" } else { "" };
                println!(
                    "  • PID {:<6} | {:<10} | CPU {:>5.1}% | {}{}",
                    p.pid,
                    format_bytes(p.memory_bytes),
                    p.cpu_percent,
                    p.name,
                    tag
                );
            }
        }
        Commands::FreeMemory { pids } => {
            println!("⚡ Optimizing RAM & freeing memory...");
            let res = free_up_memory(&pids);
            println!(
                "✅ Freed {} (closed {} process(es)). Available RAM now: {}",
                format_bytes(res.freed_bytes),
                res.closed_pids.len(),
                format_bytes(res.after_available_bytes)
            );
            println!("   Activity logged to: {}", get_log_file_path().display());
        }
        Commands::Watch => {
            println!("👀 Trash Watcher daemon active. Watching /Applications and ~/Applications...");
            println!("   Press Ctrl+C to stop.");
            let listener = Arc::new(CliEventListener);
            let _watcher = TrashWatcher::start(listener).expect("Failed to start TrashWatcher");
            loop {
                thread::sleep(Duration::from_secs(3600));
            }
        }
    }
}
