import Foundation

/// Centralized, reusable localization text constants for BrushCleanerMac (English & Indonesian).
public enum L10n {
    public static func t(_ lang: ResolvedLanguage, en: String, id: String) -> String {
        lang == .id ? id : en
    }

    // MARK: - Navigation & Sidebar
    public enum Nav {
        public static func title(for section: NavigationSection, _ l: ResolvedLanguage) -> String {
            switch section {
            case .smartCare: return t(l, en: "Smart Care", id: "Smart Care")
            case .memory: return t(l, en: "Free Memory", id: "Bebaskan RAM")
            case .junk: return t(l, en: "System & Dev Junk", id: "Sampah Sistem & Dev")
            case .uninstaller: return t(l, en: "App Uninstaller", id: "Hapus Aplikasi")
            case .orphaned: return t(l, en: "Orphaned Files", id: "File Sisa")
            case .settings: return t(l, en: "Settings", id: "Pengaturan")
            }
        }

        public static func optimizerSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "macOS Optimizer", id: "Pengoptimal macOS")
        }

        public static func availableStorage(_ size: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(size) available", id: "\(size) tersedia")
        }

        public static func rescan(_ l: ResolvedLanguage) -> String {
            t(l, en: "Rescan", id: "Pindai Ulang")
        }

        public static func log(_ l: ResolvedLanguage) -> String {
            t(l, en: "Log", id: "Log")
        }
    }

    // MARK: - Common & Status Bar
    public enum Common {
        public static func readyMessage(_ l: ResolvedLanguage) -> String {
            t(l, en: "Ready to optimize your Mac", id: "Siap mengoptimalkan Mac kamu")
        }

        public static func scanningTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Scanning...", id: "Sedang memindai...")
        }

        public static func cleaningTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Cleaning Files...", id: "Membersihkan File...")
        }

        public static func optimizingMemoryTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Optimizing Memory...", id: "Mengoptimalkan Memori...")
        }

        public static func pleaseWait(_ l: ResolvedLanguage) -> String {
            t(l, en: "Please wait until the process completes...", id: "Mohon tunggu hingga proses selesai...")
        }

        public static func cleanFailed(_ l: ResolvedLanguage) -> String {
            t(l, en: "Could not move items to Trash. Check Full Disk Access in Settings.", id: "Gagal memindahkan item ke Trash. Periksa izin Full Disk Access di Pengaturan.")
        }

        public static func snowOn(_ l: ResolvedLanguage) -> String {
            t(l, en: "Snow On", id: "Salju Aktif")
        }

        public static func snowOff(_ l: ResolvedLanguage) -> String {
            t(l, en: "Snow Off", id: "Salju Mati")
        }

        public static func activityLog(_ l: ResolvedLanguage) -> String {
            t(l, en: "Activity Log", id: "Log Aktivitas")
        }

        public static func fullDiskAccessGranted(_ l: ResolvedLanguage) -> String {
            t(l, en: "Full Disk Access", id: "Akses Disk Penuh")
        }

        public static func fullDiskAccessMissing(_ l: ResolvedLanguage) -> String {
            t(l, en: "Limited Access", id: "Akses Terbatas")
        }

        public static func fdaBannerTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Full Disk Access Recommended", id: "Disarankan Akses Disk Penuh")
        }

        public static func fdaBannerSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Grant Full Disk Access so BrushCleaner can scan sandbox containers in ~/Library.", id: "Berikan izin Full Disk Access agar BrushCleaner dapat memindai container sandbox di ~/Library.")
        }

        public static func grantAccess(_ l: ResolvedLanguage) -> String {
            t(l, en: "Grant Access", id: "Beri Izin")
        }

        public static func recheck(_ l: ResolvedLanguage) -> String {
            t(l, en: "Recheck", id: "Cek Ulang")
        }

        public static func cancel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Cancel", id: "Batal")
        }

        public static func refresh(_ l: ResolvedLanguage) -> String {
            t(l, en: "Refresh", id: "Segarkan")
        }

        public static func selectAll(_ l: ResolvedLanguage) -> String {
            t(l, en: "Select All", id: "Pilih Semua")
        }

        public static func deselectAll(_ l: ResolvedLanguage) -> String {
            t(l, en: "Deselect All", id: "Batal Pilih")
        }

        public static func safetyLabel(_ level: SafetyLevel, _ l: ResolvedLanguage) -> String {
            switch level {
            case .safe: return t(l, en: "Safe", id: "Aman")
            case .review: return t(l, en: "Review", id: "Tinjau")
            case .caution: return t(l, en: "Caution", id: "Hati-hati")
            }
        }
    }

    // MARK: - Smart Care
    public enum SmartCare {
        public static func title(_ l: ResolvedLanguage) -> String {
            t(l, en: "Smart Care", id: "Smart Care")
        }

        public static func defaultSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Keep your Mac fast and clutter-free. All deletions safely go to macOS Trash with full activity logging.", id: "Jaga Mac tetap cepat dan bersih. Semua penghapusan aman masuk ke macOS Trash dan tercatat di log aktivitas.")
        }

        public static func cleanedSubtitle(count: UInt64, _ l: ResolvedLanguage) -> String {
            t(l, en: "Moved \(count) item(s) safely to macOS Trash and recorded everything in activity.log.", id: "Berhasil memindahkan \(count) item ke macOS Trash dengan aman dan mencatatnya di activity.log.")
        }

        public static func scanning(_ l: ResolvedLanguage) -> String {
            t(l, en: "Scanning...", id: "Memindai...")
        }

        public static func cleaning(_ l: ResolvedLanguage) -> String {
            t(l, en: "Cleaning...", id: "Membersihkan...")
        }

        public static func freedSafely(_ l: ResolvedLanguage) -> String {
            t(l, en: "Freed Safely", id: "Berhasil Dibersihkan")
        }

        public static func readyToClean(_ l: ResolvedLanguage) -> String {
            t(l, en: "Ready to Clean", id: "Siap Dibersihkan")
        }

        public static func itemsFound(_ count: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(count) items found", id: "\(count) item ditemukan")
        }

        public static func leftoverFolders(_ count: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(count) leftover folders", id: "\(count) folder sisa")
        }

        public static func applicationsTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Applications", id: "Aplikasi")
        }

        public static func installedBundles(_ l: ResolvedLanguage) -> String {
            t(l, en: "Installed bundles", id: "Aplikasi terpasang")
        }

        public static func scanAgain(_ l: ResolvedLanguage) -> String {
            t(l, en: "Scan Again", id: "Pindai Ulang")
        }

        public static func scanMac(_ l: ResolvedLanguage) -> String {
            t(l, en: "Scan Mac", id: "Pindai Mac")
        }

        public static func cleanAmount(_ size: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "Clean \(size)", id: "Bersihkan \(size)")
        }

        public static func cleanFailedShort(_ l: ResolvedLanguage) -> String {
            t(l, en: "Clean Failed", id: "Pembersihan Gagal")
        }
    }

    // MARK: - Free Memory
    public enum Memory {
        public static func title(_ l: ResolvedLanguage) -> String {
            t(l, en: "Free Memory", id: "Bebaskan Memori (RAM)")
        }

        public static func subtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Monitor live RAM pressure, purge inactive caches, and cleanly close memory-heavy processes.", id: "Pantau penggunaan RAM secara real-time, bersihkan cache tidak aktif, dan tutup proses berat dengan aman.")
        }

        public static func ramUsed(_ l: ResolvedLanguage) -> String {
            t(l, en: "RAM Used", id: "RAM Terpakai")
        }

        public static func available(_ l: ResolvedLanguage) -> String { t(l, en: "Available", id: "Tersedia") }
        public static func used(_ l: ResolvedLanguage) -> String { t(l, en: "Used", id: "Terpakai") }
        public static func total(_ l: ResolvedLanguage) -> String { t(l, en: "Total", id: "Total") }
        public static func active(_ l: ResolvedLanguage) -> String { t(l, en: "Active", id: "Aktif") }
        public static func wired(_ l: ResolvedLanguage) -> String { t(l, en: "Wired", id: "Wired") }
        public static func compressed(_ l: ResolvedLanguage) -> String { t(l, en: "Compressed", id: "Terkompresi") }
        public static func purgeable(_ l: ResolvedLanguage) -> String { t(l, en: "Purgeable", id: "Dapat Dibersihkan") }

        public static func freeUpRam(_ l: ResolvedLanguage) -> String {
            t(l, en: "Free Up RAM", id: "Bebaskan RAM")
        }

        public static func freeRamAndClose(_ count: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "Free RAM + Close (\(count))", id: "Bebaskan RAM + Tutup (\(count))")
        }

        public static func lastRunFreed(_ size: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "Last run: freed \(size)", id: "Terakhir: dibebaskan \(size)")
        }

        public static func topProcessesTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Top Memory-Consuming Processes", id: "Proses Pemakan RAM Terbesar")
        }

        public static func selectedAmount(_ size: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "Selected: \(size)", id: "Dipilih: \(size)")
        }

        public static func selectAppsHint(_ l: ResolvedLanguage) -> String {
            t(l, en: "Select apps or click Quit to reclaim RAM", id: "Pilih aplikasi atau klik Tutup untuk melegakan RAM")
        }

        public static func systemTag(_ l: ResolvedLanguage) -> String { t(l, en: "System", id: "Sistem") }
        public static func protectedTag(_ l: ResolvedLanguage) -> String { t(l, en: "Protected", id: "Dilindungi") }
        public static func quit(_ l: ResolvedLanguage) -> String { t(l, en: "Quit", id: "Tutup") }
    }

    // MARK: - Junk Cleaner
    public enum Junk {
        public static func title(_ l: ResolvedLanguage) -> String {
            t(l, en: "System & Developer Junk", id: "Sampah Sistem & Developer")
        }

        public static func subtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Reclaim gigabytes from Xcode DerivedData, iOS Simulators, Homebrew, Cargo, npm & logs.", id: "Bebaskan ruang dari Xcode DerivedData, iOS Simulator, Homebrew, Cargo, npm & log sistem.")
        }

        public static func totalFound(_ l: ResolvedLanguage) -> String {
            t(l, en: "Total found", id: "Total ditemukan")
        }

        public static func spotlessTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Everything looks spotless!", id: "Semua terlihat sangat bersih!")
        }

        public static func spotlessSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "No cleanable developer or system caches were detected right now.", id: "Tidak ada cache developer atau sistem yang perlu dibersihkan saat ini.")
        }

        public static func devGroupTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Developer Caches & Build Artifacts", id: "Cache Developer & Build Artifacts")
        }

        public static func sysGroupTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "System Logs & User Caches", id: "Log Sistem & Cache Pengguna")
        }

        public static func selectedCount(_ count: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(count) item(s) selected", id: "\(count) item dipilih")
        }

        public static func cleanSelected(_ l: ResolvedLanguage) -> String {
            t(l, en: "Clean Selected", id: "Bersihkan Terpilih")
        }

        public static func analyzing(_ l: ResolvedLanguage) -> String {
            t(l, en: "Analyzing caches & build directories...", id: "Menganalisis cache & direktori build...")
        }

        public static func freedSummary(size: String, count: UInt64, _ l: ResolvedLanguage) -> String {
            t(l, en: "Freed \(size) (\(count) items moved to Trash)", id: "Dibebaskan \(size) (\(count) item dipindah ke Trash)")
        }
    }

    // MARK: - App Uninstaller
    public enum Uninstaller {
        public static func title(_ l: ResolvedLanguage) -> String {
            t(l, en: "App Uninstaller", id: "Hapus Aplikasi")
        }

        public static func subtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Completely remove applications along with hidden caches, containers & preferences. Built-in macOS apps are protected.", id: "Hapus aplikasi secara menyeluruh beserta cache, container & preferensi tersembunyi. Aplikasi bawaan macOS dilindungi.")
        }

        public static func systemHidden(_ l: ResolvedLanguage) -> String {
            t(l, en: "System Hidden", id: "Sistem Disembunyikan")
        }

        public static func systemCount(_ count: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "System (\(count))", id: "Sistem (\(count))")
        }

        public static func searchPlaceholder(_ l: ResolvedLanguage) -> String {
            t(l, en: "Search applications...", id: "Cari aplikasi...")
        }

        public static func scanningLeftovers(_ l: ResolvedLanguage) -> String {
            t(l, en: "Scanning leftovers & calculating size...", id: "Memindai file sisa & menghitung ukuran...")
        }

        public static func macosProtected(_ l: ResolvedLanguage) -> String {
            t(l, en: "macOS Protected", id: "Dilindungi macOS")
        }

        public static func componentsCount(_ count: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(count) component(s)", id: "\(count) komponen")
        }

        public static func builtInBannerTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Built-in macOS System Application", id: "Aplikasi Bawaan Sistem macOS")
        }

        public static func builtInBannerSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "This app is protected to keep macOS stable and cannot be uninstalled.", id: "Aplikasi ini dilindungi agar macOS tetap stabil dan tidak dapat dihapus.")
        }

        public static func associatedFiles(_ l: ResolvedLanguage) -> String {
            t(l, en: "Associated Files & Leftovers", id: "File Terkait & Residu")
        }

        public static func removalDisabledNote(_ l: ResolvedLanguage) -> String {
            t(l, en: "Removal is disabled for macOS built-in apps", id: "Penghapusan dinonaktifkan untuk aplikasi bawaan macOS")
        }

        public static func safeTrashNote(_ l: ResolvedLanguage) -> String {
            t(l, en: "Files will be moved safely to macOS Trash", id: "File akan dipindahkan dengan aman ke macOS Trash")
        }

        public static func protectedSystemApp(_ l: ResolvedLanguage) -> String {
            t(l, en: "Protected System App", id: "Aplikasi Sistem Dilindungi")
        }

        public static func uninstallButton(_ size: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "Uninstall (\(size))", id: "Hapus (\(size))")
        }

        public static func selectAppTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Select an Application", id: "Pilih Aplikasi")
        }

        public static func selectAppSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Choose any app on the left to inspect its bundle, sandbox containers, caches, and preferences.", id: "Pilih aplikasi di sebelah kiri untuk melihat bundle, sandbox container, cache, dan preferensinya.")
        }

        public static func confirmTitle(_ appName: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "Uninstall \(appName)?", id: "Hapus \(appName)?")
        }

        public static func moveToTrash(_ l: ResolvedLanguage) -> String {
            t(l, en: "Move to Trash", id: "Pindahkan ke Trash")
        }

        public static func confirmMessage(count: Int, size: String, _ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Are you sure you want to move \(count) selected item(s) (\(size)) to macOS Trash?\n\nYou can still restore them from Trash later, and this action will be recorded in activity.log.",
                id: "Yakin ingin memindahkan \(count) item terpilih (\(size)) ke macOS Trash?\n\nKamu masih bisa mengembalikannya dari Trash nanti, dan aksi ini akan dicatat di activity.log."
            )
        }
    }

    // MARK: - Orphaned Files
    public enum Orphaned {
        public static func title(_ l: ResolvedLanguage) -> String {
            t(l, en: "Orphaned Leftover Files", id: "File Sisa Aplikasi Lama")
        }

        public static func subtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Residual folders in ~/Library left behind by applications that were already deleted.", id: "Folder residu di ~/Library yang tertinggal dari aplikasi yang sudah pernah dihapus.")
        }

        public static func emptyTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "No Orphaned Residues Found", id: "Tidak Ada File Sisa Ditemukan")
        }

        public static func emptySubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Your ~/Library directory is free of orphaned reverse-DNS leftover folders.", id: "Direktori ~/Library kamu bersih dari folder sisa aplikasi yang sudah dihapus.")
        }

        public static func itemsCount(_ count: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(count) item(s)", id: "\(count) item")
        }

        public static func clean(_ l: ResolvedLanguage) -> String {
            t(l, en: "Clean", id: "Bersihkan")
        }

        public static func selectedOfTotal(selected: Int, total: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(selected) of \(total) selected", id: "\(selected) dari \(total) dipilih")
        }

        public static func cleanSelected(_ size: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "Clean Selected (\(size))", id: "Bersihkan Terpilih (\(size))")
        }

        public static func feedback(for res: CleanResult, _ l: ResolvedLanguage) -> (success: Bool, message: String) {
            if res.failedPaths.isEmpty && res.successCount > 0 {
                return (true, t(
                    l,
                    en: "Moved \(res.successCount) orphaned item(s) (\(res.formattedFreed)) to Trash.",
                    id: "Berhasil memindahkan \(res.successCount) file sisa (\(res.formattedFreed)) ke Trash."
                ))
            } else if res.successCount > 0 {
                return (false, t(
                    l,
                    en: "\(res.successCount) moved to Trash, \(res.failedPaths.count) failed (Full Disk Access required or macOS protected).",
                    id: "\(res.successCount) dipindah ke Trash, \(res.failedPaths.count) gagal (butuh Full Disk Access / dilindungi macOS)."
                ))
            } else {
                return (false, t(
                    l,
                    en: "Could not move item(s). Grant Full Disk Access in System Settings if protected.",
                    id: "Gagal memindahkan item. Pastikan Full Disk Access sudah diaktifkan di Settings."
                ))
            }
        }
    }

    // MARK: - Settings
    public enum Settings {
        public static func title(_ l: ResolvedLanguage) -> String { t(l, en: "Settings", id: "Pengaturan") }

        public static func subtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Configure language, status bar widget visibility, auto startup, background watcher, and permissions.", id: "Atur bahasa, visibilitas widget status bar, auto startup, pemantau background, dan izin akses.")
        }

        public static func languageSection(_ l: ResolvedLanguage) -> String {
            t(l, en: "Language", id: "Bahasa")
        }

        public static func appLanguageTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Application Language", id: "Bahasa Aplikasi")
        }

        public static func appLanguageSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Choose English, Bahasa Indonesia, or follow your macOS system language.", id: "Pilih Bahasa Indonesia, English, atau ikuti bahasa sistem macOS.")
        }

        public static func generalSection(_ l: ResolvedLanguage) -> String {
            t(l, en: "General & Startup", id: "Umum & Startup")
        }

        public static func statusBarTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Show Status Bar Widget", id: "Tampilkan Widget Status Bar")
        }

        public static func statusBarSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Display quick cache purge, live RAM monitor, and uninstalled app alerts in the macOS menu bar.", id: "Tampilkan pembersih cache cepat, pantauan RAM live, dan notifikasi aplikasi terhapus di menu bar macOS.")
        }

        public static func autoStartTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Launch at Login (Auto Startup)", id: "Jalankan Saat Login (Auto Startup)")
        }

        public static func autoStartSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Automatically start BrushCleaner when you sign in to macOS.", id: "Otomatis jalankan BrushCleaner setiap kali kamu masuk ke macOS.")
        }

        public static func trashWatcherTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Background Trash Watcher", id: "Pemantau Trash Latar Belakang")
        }

        public static func trashWatcherSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Automatically detect leftovers in ~/Library whenever you drag an app to Trash via Finder.", id: "Deteksi otomatis file sisa di ~/Library saat kamu membuang aplikasi ke Trash lewat Finder.")
        }

        public static func appearanceSection(_ l: ResolvedLanguage) -> String {
            t(l, en: "Appearance", id: "Tampilan")
        }

        public static func snowfallTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Snowfall Ambient Effect", id: "Efek Salju Latar Belakang")
        }

        public static func snowfallSubtitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Show gentle falling snow particles in the background.", id: "Tampilkan partikel salju jatuh perlahan di latar aplikasi.")
        }

        public static func securitySection(_ l: ResolvedLanguage) -> String {
            t(l, en: "Security & Activity Logs", id: "Keamanan & Log Aktivitas")
        }

        public static func fdaGrantedDesc(_ l: ResolvedLanguage) -> String {
            t(l, en: "Granted — full scanning of ~/Library/Containers enabled.", id: "Diizinkan — pemindaian penuh ~/Library/Containers aktif.")
        }

        public static func fdaMissingDesc(_ l: ResolvedLanguage) -> String {
            t(l, en: "Not granted — grant permission in System Settings for complete scans.", id: "Belum diizinkan — berikan izin di System Settings untuk pemindaian penuh.")
        }

        public static func openSettings(_ l: ResolvedLanguage) -> String {
            t(l, en: "Open Settings", id: "Buka Pengaturan")
        }

        public static func openLog(_ l: ResolvedLanguage) -> String {
            t(l, en: "Open Log", id: "Buka Log")
        }

        public static func cliSection(_ l: ResolvedLanguage) -> String {
            t(l, en: "Command Line Tool (Optional)", id: "Command Line Tool (Opsional)")
        }

        public static func cliTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Install 'brush-cleaner' in PATH", id: "Pasang 'brush-cleaner' di PATH")
        }

        public static func cliSubtitle(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Run scans and cleanups from Terminal. Optional — BrushCleanerMac works completely standalone even without the CLI installed.",
                id: "Jalankan scan dan pembersihan dari Terminal. Opsional — aplikasi tetap berjalan penuh walau CLI tidak dipasang."
            )
        }

        public static func cliInstalledAt(_ path: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "Installed at \(path)", id: "Terpasang di \(path)")
        }

        public static func cliInstalledHomebrew(_ path: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "Managed by Homebrew (\(path))", id: "Dikelola oleh Homebrew (\(path))")
        }

        public static func cliNotInstalled(_ l: ResolvedLanguage) -> String {
            t(l, en: "Not installed in PATH (App works normally)", id: "Belum terpasang di PATH (Aplikasi tetap berjalan normal)")
        }

        public static func installCliButton(_ l: ResolvedLanguage) -> String {
            t(l, en: "Install CLI", id: "Pasang CLI")
        }

        public static func uninstallCliButton(_ l: ResolvedLanguage) -> String {
            t(l, en: "Uninstall CLI", id: "Hapus CLI")
        }

        public static func homebrewBadge(_ l: ResolvedLanguage) -> String {
            t(l, en: "Homebrew", id: "Homebrew")
        }

        public static func aboutSection(_ l: ResolvedLanguage) -> String {
            t(l, en: "About BrushCleaner", id: "Tentang BrushCleaner")
        }
    }

    // MARK: - Menu Bar Popover
    public enum MenuBar {
        public static func quickCare(_ l: ResolvedLanguage) -> String {
            t(l, en: "macOS Quick Care", id: "Perawatan Cepat macOS")
        }

        public static func appRemoved(_ name: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(name) removed", id: "\(name) dihapus")
        }

        public static func leftoversDetected(count: Int, size: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(count) leftover items (\(size)) detected.", id: "Ditemukan \(count) file sisa (\(size)).")
        }

        public static func cleanNow(_ l: ResolvedLanguage) -> String {
            t(l, en: "Clean Now", id: "Bersihkan")
        }

        public static func cleanableCache(_ l: ResolvedLanguage) -> String {
            t(l, en: "Cleanable Cache", id: "Cache Dapat Dibersihkan")
        }

        public static func purge(_ l: ResolvedLanguage) -> String {
            t(l, en: "Purge", id: "Bersihkan")
        }

        public static func memoryUsed(_ pct: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "Memory (\(pct)% used)", id: "Memori (\(pct)% terpakai)")
        }

        public static func freeSuffix(_ size: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(size) free", id: "\(size) tersisa")
        }

        public static func freeUp(_ l: ResolvedLanguage) -> String {
            t(l, en: "Free Up", id: "Legakan")
        }

        public static func openFullApp(_ l: ResolvedLanguage) -> String {
            t(l, en: "Open Full App", id: "Buka Aplikasi")
        }

        public static func logs(_ l: ResolvedLanguage) -> String {
            t(l, en: "Logs", id: "Log")
        }

        public static func quit(_ l: ResolvedLanguage) -> String {
            t(l, en: "Quit", id: "Keluar")
        }
    }
}
