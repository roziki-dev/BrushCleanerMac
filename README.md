# BrushCleanerMac (Mac Cleaner Open Source)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-macOS%2013.0%2B-lightgrey.svg)](https://apple.com)
[![Architecture](https://img.shields.io/badge/Architecture-Universal%20(ARM64%20%2B%20x86__64)-green.svg)]()

> **BrushCleanerMac** adalah aplikasi pembersih macOS open-source, ultra-ringan, dan berkinerja tinggi yang terinspirasi dari CleanMyMac dan AppCleaner. Dibangun dengan **Rust** sebagai mesin traversal & scanning inti berkecepatan tinggi dan **SwiftUI** sebagai layer antarmuka native macOS via **UniFFI**.

---

## ⚡ Fitur Utama (MVP)

### 1. Smart App Uninstaller & Trash Watcher
- **Mekanisme Deteksi Bundle:** Membaca `Contents/Info.plist` untuk mengekstrak `CFBundleIdentifier` dan memetakan direktori residu di `~/Library/Application Support`, `Containers`, `Caches`, `Logs`, `Preferences`, `Saved Application State`, dan `LaunchAgents`.
- **Trash Watcher Daemon (FSEvents):** Menggunakan Apple `FSEvents` kernel API via Rust (0% CPU idle, < 5 MB RAM). Saat sebuah `.app` dibuang ke Trash, watcher langsung mendeteksi sisa file di `~/Library` dan memicu notifikasi native / Menu Bar badge untuk pembersihan instan.

### 2. Orphaned Leftovers Scanner & TOML Rule Engine
- **Deteksi Residu Yatim Piatu:** Melakukan traversal cepat pada `~/Library/*` untuk mendeteksi folder reverse-DNS (`com.*`, `io.*`, `org.*`) yang aplikasi induknya sudah tidak terinstall di sistem.
- **Community Rules (TOML):** Mendukung aturan deklaratif di `rules/*.toml` untuk aplikasi kompleks dengan custom paths (JetBrains, Docker, Xcode, Adobe, Steam).

### 3. Developer & System Junk Cleaner (USP Pembeda)
- **Developer Junk:**
  - Xcode `DerivedData` & iOS Simulator caches.
  - Cargo registry cache (`~/.cargo/registry/cache`).
  - Homebrew bottles cache (`~/Library/Caches/Homebrew`).
  - Gradle, Maven, npm, dan CocoaPods cache.
- **System Junk:** User caches, logs usang di `~/Library/Logs`, file installer `.dmg` / `.pkg` usang di `~/Downloads`.

### 4. Status Bar Menu Bar Extra & App Lifecycle
- **MenuBarExtra SwiftUI:** Menggunakan style window popover 320px (`.menuBarExtraStyle(.window)`) dengan indikator badge dinamis.
- **Contextual Alert Card:** Muncul otomatis saat aplikasi baru dibuang ke Trash ("Sisa Slack.app 840 MB - Clean Now").
- **1-Click Quick Purge:** Tombol pembersihan cache aman sekali klik dari status bar.
- **Siklus Hidup Hemat Memori:** Ketika jendela utama ditutup (tombol merah X), aplikasi beralih ke `NSApp.setActivationPolicy(.accessory)`, membebaskan cache list di memori (idle RAM ~15–25 MB) dan tetap berjalan di menu bar.

### 5. Kebijakan Keamanan (Safe Deletion & TCC)
- **DILARANG `rm -rf` / `remove_dir_all`:** Semua penghapusan file wajib dialihkan ke macOS Trash menggunakan crate `trash`, sehingga pengguna selalu dapat melakukan *Put Back* dari Trash jika terjadi kesalahan.
- **Full Disk Access (TCC):** Deteksi otomatis izin akses `~/Library/Containers`. Menampilkan onboarding terpandu dengan tautan langsung ke System Settings jika izin belum diberikan.

### 6. Activity & Deletion Logging (.log)
- Setiap aktivitas penghapusan dan scanning otomatis dicatat ke berkas log:
  `~/Library/Logs/BrushCleanerMac/activity.log`
- Format log mencakup: **Date & Time (YYYY-MM-DD HH:MM:SS)**, **Tipe Aksi**, **Nama Operasi**, **Path Lengkap File yang Dihapus**, **Ukuran Berkas**, dan **Status**:
  ```log
  [2026-11-23 21:18:30] [START] Starting operation 'CLI Clean Junk' on 4 target path(s)
  [2026-11-23 21:18:30] [DELETED] Operation: CLI Clean Junk | Path: /Users/user/Library/Developer/Xcode/DerivedData | Size: 1.45 GB | Status: Moved to macOS Trash
  [2026-11-23 21:18:31] [COMPLETE] Finished operation 'CLI Clean Junk': 4 file(s) moved to trash, freed 1.82 GB, 0 failed
  ```
- **Akses Log:**
  - Melalui CLI: `cargo run -p cleaner-cli -- logs` (atau dengan flag `--open` untuk membuka langsung di Console.app)
  - Melalui UI: Klik tombol **Logs** di status bar bawah atau footer MenuBar popover.

---

## 🏗️ Arsitektur Proyek (Thin Adapter Pattern)

```plaintext
BrushCleanerMac/
├── Cargo.toml                  # Workspace root (Rust)
├── rules/                      # Community TOML rules
│   ├── jetbrains.toml
│   ├── docker.toml
│   ├── xcode.toml
│   ├── adobe.toml
│   └── steam.toml
├── crates/
│   ├── cleaner-core/           # 100% Pure Rust logic (scanner, plist, FSEvents, trash, rule parser)
│   ├── cleaner-ffi/            # Thin UniFFI adapter untuk Swift
│   └── cleaner-cli/            # Command-line interface via clap
├── apps/
│   └── macos-swiftui/          # Native macOS SwiftUI Application
│       ├── Package.swift
│       └── Sources/
│           ├── BrushCleanerApp.swift
│           ├── Bridge/         # Swift DTOs & Bridge
│           ├── ViewModels/     # AppState (@Observable)
│           └── Views/          # SwiftUI Views (MenuBar, Uninstaller, Junk, etc.)
├── scripts/
│   └── build_universal.sh      # Universal binary build script
├── Casks/
│   └── brush-cleaner.rb        # Homebrew Cask formula
└── .github/workflows/
    └── release.yml             # GitHub Actions Universal Build & DMG Release
```

---

## 🚀 Cara Menjalankan & Membangun

### Prasyarat
- macOS 13.0+ (Ventura, Sonoma, Sequoia)
- Xcode 15+ / Command Line Tools (`swift --version`)
- Rust toolchain (`rustup target add aarch64-apple-darwin x86_64-apple-darwin`)

### 1. Menjalankan CLI Tool (Terminal)
```bash
# Scan aplikasi yang terpasang beserta residunya
cargo run -p cleaner-cli -- apps

# Scan residu yatim piatu (orphaned leftovers)
cargo run -p cleaner-cli -- orphaned

# Scan junk sistem & developer
cargo run -p cleaner-cli -- junk

# Bersihkan junk yang aman langsung ke Trash
cargo run -p cleaner-cli -- clean-junk

# Jalankan daemon Trash Watcher di background
cargo run -p cleaner-cli -- watch
```

### 2. Membangun Aplikasi Universal Binary (.dmg)
```bash
chmod +x scripts/build_universal.sh
./scripts/build_universal.sh
```
Output berkas `.dmg` dan executable CLI `brush-cleaner` akan otomatis disimpan di folder `dist/`.

### 3. Distribusi Homebrew (Tanpa Gatekeeper Sandbox)
Untuk menginstall tanpa alert Gatekeeper:
```bash
brew install --cask username/tap/brush-cleaner --no-quarantine
```

---

## 📝 Format Community Rules (TOML)
Tambahkan file aturan baru di direktori `rules/<app-name>.toml`:

```toml
[app]
name = "JetBrains IDEs"
bundle_prefix = "com.jetbrains."

[leftovers]
paths = [
  "~/Library/Application Support/JetBrains",
  "~/Library/Caches/JetBrains",
  "~/Library/Logs/JetBrains"
]
category = "JetBrains Caches & Logs"
```

---

## 📜 Lisensi
Proyek ini didistribusikan di bawah lisensi **MIT**. Silakan gunakan dan kembangkan secara bebas.
