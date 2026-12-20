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
            case .trash: return t(l, en: "Trash", id: "Tempat Sampah")
            case .network: return t(l, en: "Flush DNS & Net", id: "Flush DNS & Net")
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

        public static func cleaningItems(count: Int, size: String, _ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Moving \(count) safe item(s) (\(size)) to macOS Trash...",
                id: "Memindahkan \(count) item aman (\(size)) ke macOS Trash..."
            )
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

        public static func cleaningItems(count: Int, size: String, _ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Moving \(count) item(s) (\(size)) to macOS Trash...",
                id: "Memindahkan \(count) item (\(size)) ke macOS Trash..."
            )
        }

        public static func analyzing(_ l: ResolvedLanguage) -> String {
            t(l, en: "Analyzing caches & build directories...", id: "Menganalisis cache & direktori build...")
        }

        public static func freedSummary(size: String, count: UInt64, _ l: ResolvedLanguage) -> String {
            t(l, en: "Freed \(size) (\(count) items moved to Trash)", id: "Dibebaskan \(size) (\(count) item dipindah ke Trash)")
        }

        public static func cleanPartialOrFailedSummary(successCount: UInt64, freedSize: String, failedCount: Int, _ l: ResolvedLanguage) -> String {
            if successCount > 0 {
                return t(
                    l,
                    en: "Freed \(freedSize) (\(successCount) cleaned, \(failedCount) failed)",
                    id: "Dibebaskan \(freedSize) (\(successCount) berhasil, \(failedCount) gagal)"
                )
            }
            return t(
                l,
                en: "\(failedCount) item(s) failed to clean",
                id: "\(failedCount) item gagal dibersihkan"
            )
        }

        public static func failedTag(_ l: ResolvedLanguage) -> String {
            t(l, en: "Failed", id: "Gagal")
        }

        public static func viewDetails(_ l: ResolvedLanguage) -> String {
            t(l, en: "View Details", id: "Lihat Detail")
        }

        public static func failurePopupTitle(hasPartialSuccess: Bool, _ l: ResolvedLanguage) -> String {
            if hasPartialSuccess {
                return t(l, en: "Some Items Could Not Be Cleaned", id: "Beberapa Item Gagal Dibersihkan")
            }
            return t(l, en: "Failed to Clean Items", id: "Gagal Membersihkan Item")
        }

        public static func failurePopupSubtitle(successCount: UInt64, freedSize: String, failedCount: Int, _ l: ResolvedLanguage) -> String {
            if successCount > 0 {
                return t(
                    l,
                    en: "\(successCount) item(s) cleaned (\(freedSize)), while \(failedCount) item(s) failed and were kept in the list.",
                    id: "\(successCount) item berhasil dibersihkan (\(freedSize)), sedangkan \(failedCount) item gagal dan tetap dipertahankan di daftar."
                )
            }
            return t(
                l,
                en: "\(failedCount) item(s) could not be moved to Trash and were kept in the list.",
                id: "\(failedCount) item gagal dipindahkan ke Trash dan tetap dipertahankan di daftar."
            )
        }

        public static func failurePopupTip(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Tip: These items may be protected by macOS, currently in use by a running app, or require Full Disk Access.",
                id: "Tips: Item ini mungkin dilindungi oleh macOS, sedang digunakan aplikasi yang berjalan, atau memerlukan izin Full Disk Access."
            )
        }

        public static func defaultFailureReason(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Permission denied or item is protected/in use.",
                id: "Izin ditolak atau item dilindungi/sedang digunakan."
            )
        }

        public static func close(_ l: ResolvedLanguage) -> String {
            t(l, en: "Close", id: "Tutup")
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

        public static func cleaningItems(count: Int, size: String, _ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Moving \(count) orphaned item(s) (\(size)) to macOS Trash...",
                id: "Memindahkan \(count) file sisa (\(size)) ke macOS Trash..."
            )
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

    // MARK: - Trash
    public enum Trash {
        public static func title(_ l: ResolvedLanguage) -> String {
            t(l, en: "Trash", id: "Tempat Sampah (Trash)")
        }

        public static func subtitle(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Review cleaned files in macOS Trash and empty them directly in Finder without extra permissions.",
                id: "Tinjau file hasil pembersihan di macOS Trash dan kosongkan langsung lewat Finder tanpa izin tambahan."
            )
        }

        public static func cardTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Manage & Empty Trash in Finder", id: "Kelola & Kosongkan Trash di Finder")
        }

        public static func cardDescription(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Every file cleaned by BrushCleaner is moved safely to macOS Trash. Open Trash in Finder to restore any item or permanently empty Trash with zero extra macOS permissions.",
                id: "Setiap file yang dibersihkan oleh BrushCleaner dipindahkan dengan aman ke macOS Trash. Buka Trash di Finder untuk mengembalikan item atau mengosongkan Trash secara permanen tanpa izin tambahan."
            )
        }

        public static func openInFinder(_ l: ResolvedLanguage) -> String {
            t(l, en: "Open Trash in Finder", id: "Buka Trash di Finder")
        }

        public static func finderHint(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Tip: Inside Finder's Trash window, click Empty in the top-right corner to permanently free up disk space.",
                id: "Tips: Di jendela Trash Finder, klik tombol Empty (Kosongkan) di pojok kanan atas untuk menghapus permanen dan melegakan penyimpanan."
            )
        }
    }

    // MARK: - Network & Flush DNS
    public enum Network {
        public static func title(_ l: ResolvedLanguage) -> String {
            t(l, en: "Network & Flush DNS", id: "Jaringan & Flush DNS")
        }

        public static func subtitle(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Inspect active IP, DNS servers, ping latency, flush macOS DNS cache, and run a speed test.",
                id: "Lihat info IP aktif, DNS yang digunakan, latency ping, bersihkan cache DNS macOS, dan tes kecepatan internet."
            )
        }

        public static func flushDNSButton(_ l: ResolvedLanguage) -> String {
            t(l, en: "Flush DNS", id: "Flush DNS")
        }

        public static func flushingTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Flushing DNS Cache...", id: "Membersihkan Cache DNS...")
        }

        public static func flushingMessage(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Clearing dscacheutil and reloading mDNSResponder...",
                id: "Menghapus cache dscacheutil & memuat ulang mDNSResponder..."
            )
        }

        public static func flushSuccess(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "DNS cache successfully flushed and mDNSResponder reloaded.",
                id: "Cache DNS berhasil dibersihkan dan mDNSResponder telah dimuat ulang."
            )
        }

        public static func flushFailed(detail: String, _ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Could not flush DNS cache: \(detail)",
                id: "Gagal membersihkan cache DNS: \(detail)"
            )
        }

        public static func connectionLabel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Connection", id: "Koneksi")
        }

        public static func connected(_ l: ResolvedLanguage) -> String {
            t(l, en: "Connected", id: "Terhubung")
        }

        public static func offline(_ l: ResolvedLanguage) -> String {
            t(l, en: "Offline", id: "Offline")
        }

        public static func localIPLabel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Local IP", id: "IP Lokal")
        }

        public static func publicIPLabel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Public IP", id: "IP Publik")
        }

        public static func gatewayPrefix(_ gw: String, _ l: ResolvedLanguage) -> String {
            t(l, en: "Gateway: \(gw)", id: "Gateway: \(gw)")
        }

        public static func pingLabel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Ping Latency", id: "Ping")
        }

        public static func pingQuality(_ ms: Double, _ l: ResolvedLanguage) -> String {
            if ms < 30 { return t(l, en: "Excellent", id: "Sangat Baik") }
            if ms < 80 { return t(l, en: "Good", id: "Baik") }
            if ms < 150 { return t(l, en: "Fair", id: "Cukup") }
            return t(l, en: "High", id: "Tinggi")
        }

        public static func dnsSectionTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Active DNS Servers", id: "DNS yang Digunakan")
        }

        public static func dnsSectionSubtitle(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Primary resolver servers currently used by macOS to translate domains.",
                id: "Server DNS utama yang sedang dipakai macOS untuk resolusi domain."
            )
        }

        public static func noDnsFound(_ l: ResolvedLanguage) -> String {
            t(l, en: "No active DNS servers detected (check network connection).", id: "Tidak ada server DNS aktif terdeteksi (periksa koneksi jaringan).")
        }

        public static func primaryTag(_ l: ResolvedLanguage) -> String {
            t(l, en: "Primary", id: "Utama")
        }

        public static func copied(_ l: ResolvedLanguage) -> String {
            t(l, en: "Copied", id: "Disalin")
        }

        public static func copy(_ l: ResolvedLanguage) -> String {
            t(l, en: "Copy", id: "Salin")
        }

        public static func speedTestTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Internet Speed Test", id: "Speed Test Internet")
        }

        public static func speedTestSubtitle(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Measure download, upload throughput, and network responsiveness via Apple NetworkQuality.",
                id: "Ukur kecepatan download, upload, dan respons jaringan lewat Apple NetworkQuality bawaan macOS."
            )
        }

        public static func startSpeedTest(_ l: ResolvedLanguage) -> String {
            t(l, en: "Start Speed Test", id: "Mulai Speed Test")
        }

        public static func testAgain(_ l: ResolvedLanguage) -> String {
            t(l, en: "Test Again", id: "Tes Ulang")
        }

        public static func testingSpeed(_ l: ResolvedLanguage) -> String {
            t(l, en: "Testing...", id: "Menguji...")
        }

        public static func runningSpeedTestStatus(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Running speed test (measuring download, upload & responsiveness)...",
                id: "Menjalankan speed test (mengukur download, upload & latency)..."
            )
        }

        public static func runningSpeedTestHint(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Measuring download & upload speeds (~8 seconds)...",
                id: "Sedang mengukur kecepatan download & upload (~8 detik)..."
            )
        }

        public static func speedTestReadyHint(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Click Start Speed Test to check your live download, upload, and latency.",
                id: "Klik Mulai Speed Test untuk mengecek kecepatan download, upload, dan ping saat ini."
            )
        }

        public static func speedTestDoneStatus(down: String, up: String, _ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Speed test complete — Download \(down), Upload \(up)",
                id: "Speed test selesai — Download \(down), Upload \(up)"
            )
        }

        public static func speedTestFailed(_ l: ResolvedLanguage) -> String {
            t(l, en: "Speed test failed. Please check your internet connection.", id: "Speed test gagal. Pastikan koneksi internet aktif.")
        }

        public static func downloadLabel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Download", id: "Download")
        }

        public static func uploadLabel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Upload", id: "Upload")
        }

        public static func latencyLabel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Latency", id: "Latency")
        }

        public static func responsivenessTag(_ rpm: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "\(rpm) RPM", id: "\(rpm) RPM")
        }

        public static func loadingNetwork(_ l: ResolvedLanguage) -> String {
            t(l, en: "Inspecting network, DNS & ping...", id: "Membaca info jaringan, DNS & ping...")
        }

        public static func yourProviderLabel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Your ISP", id: "Provider (ISP)")
        }

        public static func testProviderLabel(_ l: ResolvedLanguage) -> String {
            t(l, en: "Test Server", id: "Server Tes")
        }

        public static func autoNearestServer(_ l: ResolvedLanguage) -> String {
            t(l, en: "Auto (Nearest)", id: "Auto (Terdekat)")
        }

        public static func changeServerHint(_ l: ResolvedLanguage) -> String {
            t(l, en: "Change Server", id: "Pilih Server")
        }

        public static func unknownProvider(_ l: ResolvedLanguage) -> String {
            t(l, en: "Detecting ISP...", id: "Mendeteksi ISP...")
        }

        public static func phaseReady(_ l: ResolvedLanguage) -> String {
            t(l, en: "Ready", id: "Siap")
        }

        public static func phaseConnecting(_ l: ResolvedLanguage) -> String {
            t(l, en: "Connecting...", id: "Menghubungkan...")
        }

        public static func phasePing(_ l: ResolvedLanguage) -> String {
            t(l, en: "Testing Ping...", id: "Menguji Ping...")
        }

        public static func phaseDownloadTimed(_ sec: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "Download • \(sec)s", id: "Download • \(sec)d")
        }

        public static func phaseUploadTimed(_ sec: Int, _ l: ResolvedLanguage) -> String {
            t(l, en: "Upload • \(sec)s", id: "Upload • \(sec)d")
        }

        public static func phaseDownload(_ l: ResolvedLanguage) -> String {
            t(l, en: "Testing Download...", id: "Menguji Download...")
        }

        public static func phaseUpload(_ l: ResolvedLanguage) -> String {
            t(l, en: "Testing Upload...", id: "Menguji Upload...")
        }

        public static func phaseDownAndUp(_ l: ResolvedLanguage) -> String {
            t(l, en: "Measuring Down & Up...", id: "Mengukur Down & Up...")
        }

        public static func phaseComplete(_ l: ResolvedLanguage) -> String {
            t(l, en: "Completed", id: "Selesai")
        }

        public static func recommendationsTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Activity Recommendations", id: "Rekomendasi Aktivitas")
        }

        public static func recommendationsSubtitle(_ l: ResolvedLanguage) -> String {
            t(
                l,
                en: "Estimated suitability based on your latest download, upload, and ping results.",
                id: "Estimasi kelayakan berdasarkan hasil download, upload, dan ping terbaru kamu."
            )
        }

        public static func recGameTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Online Gaming", id: "Game Online")
        }

        public static func recBrowsingTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Web Browsing", id: "Browsing")
        }

        public static func recStreamTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Video Streaming", id: "Stream Video")
        }

        public static func recVideoCallTitle(_ l: ResolvedLanguage) -> String {
            t(l, en: "Video Call", id: "Video Call")
        }

        public static func recGameDetail(rating: Int, _ l: ResolvedLanguage) -> String {
            switch rating {
            case 5: return t(l, en: "Ultra-low ping, competitive ready", id: "Ping sangat rendah, siap kompetitif")
            case 4: return t(l, en: "Smooth online multiplayer", id: "Lancar untuk multiplayer online")
            case 3: return t(l, en: "Playable for casual games", id: "Cukup baik untuk game kasual")
            case 2: return t(l, en: "Noticeable lag possible", id: "Berpotensi terasa delay/lag")
            default: return t(l, en: "High latency, unstable gaming", id: "Latency tinggi, kurang stabil")
            }
        }

        public static func recBrowsingDetail(rating: Int, _ l: ResolvedLanguage) -> String {
            switch rating {
            case 5: return t(l, en: "Instant page loads & multi-tab", id: "Buka halaman instan & banyak tab")
            case 4: return t(l, en: "Fast & responsive browsing", id: "Cepat & responsif")
            case 3: return t(l, en: "Comfortable daily browsing", id: "Nyaman untuk browsing harian")
            case 2: return t(l, en: "Heavy sites may load slowly", id: "Situs berat agak lambat dimuat")
            default: return t(l, en: "Slow page loading", id: "Muat halaman terasa lambat")
            }
        }

        public static func recStreamDetail(rating: Int, _ l: ResolvedLanguage) -> String {
            switch rating {
            case 5: return t(l, en: "4K UHD & multi-device ready", id: "4K UHD lancar di banyak perangkat")
            case 4: return t(l, en: "4K / Full HD without buffering", id: "4K / Full HD tanpa buffering")
            case 3: return t(l, en: "Smooth 1080p Full HD", id: "Lancar di kualitas 1080p Full HD")
            case 2: return t(l, en: "Best at 720p HD", id: "Disarankan kualitas 720p HD")
            default: return t(l, en: "480p SD, may buffer", id: "480p SD, rawan buffering")
            }
        }

        public static func recVideoCallDetail(rating: Int, _ l: ResolvedLanguage) -> String {
            switch rating {
            case 5: return t(l, en: "HD group calls & screen share", id: "Meeting HD & share screen mulus")
            case 4: return t(l, en: "Clear 1080p video calls", id: "Video call 1080p jernih & stabil")
            case 3: return t(l, en: "Stable 720p standard calls", id: "Stabil untuk panggilan 720p")
            case 2: return t(l, en: "Audio or low-res video best", id: "Lebih cocok audio / video rendah")
            default: return t(l, en: "Audio-only recommended", id: "Disarankan panggilan suara saja")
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
