# BrushCleanerMac

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Version](https://img.shields.io/badge/Version-0.2.0-86CE26.svg)](VERSION)
[![Platform](https://img.shields.io/badge/Platform-macOS%2013.0%2B-lightgrey.svg)](https://apple.com)
[![Architecture](https://img.shields.io/badge/Architecture-Apple%20Silicon%20%26%20Intel-green.svg)]()

**BrushCleanerMac** is a lightweight, open-source macOS cleaner, memory optimizer, and network utility built with a **Rust core engine** (`cleaner-core`, `cleaner-ffi`, `cleaner-cli`) and a **native macOS SwiftUI Light Bento interface** (`apps/macos-swiftui`) styled with **Plus Jakarta Sans** typography and **Lucide** outline vector icons.

All file removals are strictly routed through the **macOS Trash** (never `rm -rf` or permanent deletion) and automatically recorded in a timestamped activity log.

### Smart Care Dashboard
![BrushCleanerMac Smart Care Dashboard](assets/images.png)

### Network, Flush DNS & Speed Test
![BrushCleanerMac Network & Flush DNS](assets/preview-network.png)

---

## Features

### 1. Smart Care Bento Dashboard
- Parallel scan across installed applications, orphaned residues, developer/system caches, and live RAM stats.
- Interactive color-coded category bar chart (**Dev Junk**, **Cache**, **Logs & Installers**, **Orphaned**, and **RAM %**), Macintosh HD hatched storage bar, proportional **Junk Analysis** breakdown, **Mac Health** semicircle gauge, and 1-click **Quick Actions**.
- Collapsible sidebar with live storage widget and badge indicators.

### 2. Free Memory (Live RAM Monitor & Process Optimizer)
- Real-time physical & virtual memory breakdown via macOS Darwin `host_statistics64` / `vm_stat` (**Available**, **Used**, **Active**, **Wired**, **Compressed**, **Purgeable**).
- Lists top memory-consuming processes with native macOS app icons, PID, RAM usage, and CPU %.
- Critical macOS system processes (`kernel_task`, `WindowServer`, `Finder`, `launchd`, etc.) are automatically flagged as **Protected**.
- Supports 1-click **Free Up RAM** and graceful termination (`NSRunningApplication.terminate()` / `SIGTERM`) of selected heavy user apps.

### 3. System & Developer Junk Cleaner
- Cleans Xcode `DerivedData`, iOS Simulator caches, Homebrew cache, Cargo registry cache, Gradle/Maven caches, npm/CocoaPods/pip caches, user caches, raw installers (`.dmg`/`.pkg`), and `~/Library/Logs` with selective checkboxes.
- **Safe Failure Handling:** Items that fail to move to Trash are **never removed** from the list; a detailed failure popup shows each failed item's name, size, path, and exact macOS error reason.
- Clean disabled/enabled CTA button states and centered loading popup overlay during cleanup.

### 4. Smart App Uninstaller & Built-in macOS Protection
- Reads `Contents/Info.plist` to map associated files across `~/Library/Application Support`, `Containers`, `Caches`, `Logs`, `Preferences`, `Saved Application State`, and `LaunchAgents`.
- **macOS Built-in Protection:** Automatically detects and flags Apple system apps (`/System/...`, `com.apple.*`) with a `macOS Protected` badge and disables removal.
- Includes selective per-component checkboxes, native confirmation dialog before moving files to Trash, and in-memory icon & leftover caching for fast browsing.

### 5. Orphaned Leftovers Scanner & Community TOML Rules
- Compares reverse-DNS directories in `~/Library` against currently installed applications to identify residues from previously deleted apps.
- Extensible declarative rules in `rules/*.toml` (JetBrains, Docker, Xcode, Adobe, Steam).

### 6. Trash Shortcut (Zero Extra Permissions)
- Dedicated **Trash** section with 1-click **Open Trash in Finder** so you can review, restore, or empty macOS Trash directly in Finder without requiring extra permissions.

### 7. Network, Flush DNS & Internet Speed Test
- **Live Network Inspector:** Displays active connection type & interface, Local IP + Gateway, Public IP, detected **ISP & location**, Ping latency quality, and a compact copyable **Active DNS Servers** strip with provider detection (Cloudflare, Google DNS, Quad9, OpenDNS, AdGuard, Local Router).
- **1-Click Flush DNS:** Clears macOS DNS cache (`dscacheutil -flushcache` + `killall -HUP mDNSResponder`) with loading feedback and activity logging.
- **Sequential Internet Speed Test:** Runs **Ping → Download (10s) → Upload (10s)** with a real-time animated speedometer driven by live Darwin `getifaddrs` throughput, returning smoothly to `0.0 Mbps` on completion.
- **Auto & Manual Server Selector:** Choose **Auto (Nearest)** via Apple NetworkQuality CDN or test manually against **Cloudflare Global**, **Singapore**, **Tokyo**, **Sydney**, **Frankfurt**, and **Los Angeles**.
- **5-Star Activity Recommendations:** Automatically rates your connection (1–5 stars) for **Online Gaming**, **Web Browsing**, **Video Streaming**, and **Video Call**.

### 8. Background Trash Watcher, Status Bar Widget & Settings
- **Background Trash Watcher:** Kernel-level watcher (`DispatchSource` in Swift / `notify` FSEvents in Rust) monitoring `/Applications` and `~/Applications` to alert on leftovers when an app is dragged to Trash via Finder.
- **Status Bar Widget (`NSStatusBar` + `NSPopover`):** Quick cache purge, quick RAM free-up, live SSD storage bar, and uninstalled-app alerts.
- **Settings Panel:** Toggle Status Bar Widget, Launch at Login (`SMAppService` / `LaunchAgent`), Background Trash Watcher, Snowfall Ambient Effect, Application Language (**English**, **Bahasa Indonesia**, **System**), optional `brush-cleaner` CLI PATH install, Full Disk Access, and Activity Log.

### 9. Activity & Deletion Log (`.log`)
Every deletion, memory optimization, DNS flush, speed test, protected block, and settings change is logged to:
```text
~/Library/Logs/BrushCleanerMac/activity.log
```
Example output:
```log
[2026-12-20 22:18:30] [START] Starting operation 'Clean Selected Junk' on 2 item(s)
[2026-12-20 22:18:30] [DELETED] Operation: Clean Selected Junk | Path: /Users/user/Library/Developer/Xcode/DerivedData | Size: 1.45 GB | Status: Moved to macOS Trash
[2026-12-20 22:18:31] [MEMORY] Free Up RAM completed | Closed 1 process(es) | Freed: 642.10 MB | Available RAM: 6.12 GB
[2026-12-20 22:20:12] [NETWORK] Flushed macOS DNS cache (dscacheutil + mDNSResponder)
```

---

## Project Structure

```plaintext
BrushCleanerMac/
├── VERSION                             # Single source of truth for app & release version
├── Cargo.toml                          # Rust workspace root
├── LICENSE                             # MIT License
├── rules/                              # Community TOML rules (jetbrains, docker, xcode, adobe, steam)
├── crates/
│   ├── cleaner-core/                   # Pure Rust engine (scanner, plist, memory, FSEvents, trash, logger, rules)
│   ├── cleaner-ffi/                    # C-ABI & UniFFI static library (`libcleaner_ffi.a`) linked into SwiftUI
│   └── cleaner-cli/                    # CLI binary (`brush-cleaner`) using clap
├── apps/
│   └── macos-swiftui/                  # Native macOS SwiftUI App (macOS 13+)
│       ├── Package.swift
│       └── Sources/
│           ├── BrushCleanerApp.swift   # App entry point, AppDelegate & StatusBarController
│           ├── CCleanerFFI/            # C-ABI header & modulemap for static Rust linking
│           ├── Localization/           # Multi-language support (AppLanguage & L10n: EN/ID/System)
│           ├── Resources/Fonts/        # Bundled Plus Jakarta Sans TTF font weights
│           ├── Theme/
│           │   ├── Theme.swift         # Light Bento design system, charts, gauges & LoadingOverlay
│           │   └── LucideIcons.swift   # Native SwiftUI Lucide vector icon library (24x24)
│           ├── Bridge/                 # CleanerBridge (Rust FFI, Network/DNS/SpeedTest), CleanerModels & AppTrashWatcher
│           ├── ViewModels/AppState.swift
│           └── Views/                  # SmartCare, Memory, Junk, Uninstaller, Orphaned, Trash, Network, Settings, MenuBar
├── scripts/
│   ├── package_app.sh                  # Builds Rust static lib, packages BrushCleanerMac.app & .dmg
│   └── build_universal.sh              # Universal binary (arm64 + x86_64) build script
├── Casks/
│   └── brush-cleaner.rb                # Homebrew Cask formula (auto-updated on v* tags)
└── .github/workflows/
    └── release.yml                     # GitHub Actions CI build & release workflow
```

---

## Installation

> **Zero external dependencies:** The Rust core engine (`libcleaner_ffi.a`) is statically compiled directly inside `BrushCleanerMac.app`. End users **do not** need to install Rust, Cargo, or the CLI separately.

### Option 1: Install via Homebrew (Recommended)
```bash
brew tap roziki-dev/brushcleaner https://github.com/roziki-dev/BrushCleanerMac
brew install --cask brush-cleaner --no-quarantine
```
To upgrade to the latest release:
```bash
brew update && brew upgrade --cask brush-cleaner --no-quarantine
```

### Option 2: Manual Install (`.dmg`)
1. Download the latest `BrushCleanerMac-<version>.dmg` from [GitHub Releases](https://github.com/roziki-dev/BrushCleanerMac/releases).
2. Double-click the `.dmg` file and drag **BrushCleanerMac.app** into your **Applications** folder.
3. Because BrushCleanerMac is an open-source, ad-hoc signed app, if macOS Gatekeeper blocks the first launch, run:
   ```bash
   xattr -cr /Applications/BrushCleanerMac.app
   ```
   *(Or right-click **BrushCleanerMac.app** → **Open**).*
4. **Optional CLI (`brush-cleaner`):** The app runs 100% standalone without the CLI. If you also want the `brush-cleaner` terminal command after dragging `.app`, open **BrushCleanerMac → Settings → Command Line Tool → Install CLI** to link it to `/usr/local/bin/brush-cleaner` in 1 click.

---

## Development & Building from Source

### Prerequisites
- macOS 13.0+ (Apple Silicon or Intel)
- Xcode 15+ / Swift 5.9+ (`swift --version`)
- Rust toolchain (`cargo --version`, e.g. `brew install rust` or via `rustup`)

### Run the macOS SwiftUI App (Debug Mode)
Because the SwiftUI app statically links the Rust `cleaner-ffi` library, build and stage `libcleaner_ffi.a` first (required once, and whenever you modify Rust code in `crates/`):
```bash
# 1. Build Rust static library & copy it into apps/macos-swiftui/Libs/
cargo build -p cleaner-ffi
mkdir -p apps/macos-swiftui/Libs
cp target/debug/libcleaner_ffi.a apps/macos-swiftui/Libs/

# 2. Build & run the macOS SwiftUI app in debug mode
cd apps/macos-swiftui
swift run
```
Or open directly in Xcode after step 1:
```bash
open apps/macos-swiftui/Package.swift
```

### Build & Run the Rust CLI (`brush-cleaner`)
```bash
# Build & test the full Rust workspace
cargo build --workspace
cargo test --workspace

# Run CLI subcommands
cargo run -p cleaner-cli -- smart-care
cargo run -p cleaner-cli -- smart-care --clean
cargo run -p cleaner-cli -- apps
cargo run -p cleaner-cli -- memory --limit 15
cargo run -p cleaner-cli -- free-memory
cargo run -p cleaner-cli -- junk
cargo run -p cleaner-cli -- clean-junk
cargo run -p cleaner-cli -- orphaned
cargo run -p cleaner-cli -- clean-orphaned
cargo run -p cleaner-cli -- uninstall <app-name>
cargo run -p cleaner-cli -- logs
cargo run -p cleaner-cli -- logs --open
cargo run -p cleaner-cli -- watch
```

### Package `.app` & `.dmg` Locally (Release)
```bash
# Automatically builds Rust release static lib, SwiftUI release app, BrushCleanerMac.app & .dmg
./scripts/package_app.sh
```

---

## License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
