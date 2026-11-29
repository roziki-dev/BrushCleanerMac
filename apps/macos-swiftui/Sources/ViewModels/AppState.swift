import SwiftUI
import AppKit

public enum NavigationSection: String, CaseIterable, Identifiable {
    case smartCare = "Smart Care"
    case memory = "Free Memory"
    case junk = "System & Dev Junk"
    case uninstaller = "App Uninstaller"
    case orphaned = "Orphaned Files"
    case settings = "Settings"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .smartCare: return "gauge.medium"
        case .memory: return "memorychip.fill"
        case .junk: return "bolt.shield.fill"
        case .uninstaller: return "square.grid.2x2.fill"
        case .orphaned: return "shippingbox.fill"
        case .settings: return "gearshape.fill"
        }
    }

    public var subtitle: String {
        switch self {
        case .smartCare: return "Quick overview & 1-click clean"
        case .memory: return "Monitor RAM & close heavy processes"
        case .junk: return "Caches, logs & dev build files"
        case .uninstaller: return "Remove apps & hidden leftovers"
        case .orphaned: return "Residues from deleted apps"
        case .settings: return "Status bar widget & auto startup"
        }
    }

    public var gradient: LinearGradient {
        switch self {
        case .smartCare: return BrushTheme.smartCareGradient
        case .memory: return BrushTheme.memoryGradient
        case .junk: return BrushTheme.junkGradient
        case .uninstaller: return BrushTheme.uninstallerGradient
        case .orphaned: return BrushTheme.orphanedGradient
        case .settings: return BrushTheme.settingsGradient
        }
    }

    public var accentColor: Color {
        switch self {
        case .smartCare: return Color(red: 0.85, green: 0.25, blue: 0.72)
        case .memory: return Color(red: 0.14, green: 0.82, blue: 0.58)
        case .junk: return Color(red: 0.16, green: 0.72, blue: 0.94)
        case .uninstaller: return Color(red: 0.98, green: 0.40, blue: 0.40)
        case .orphaned: return Color(red: 0.98, green: 0.65, blue: 0.22)
        case .settings: return Color(red: 0.52, green: 0.42, blue: 0.96)
        }
    }
}

@MainActor
public final class AppState: ObservableObject {
    public static let shared = AppState()

    @Published public var selectedSection: NavigationSection = .smartCare
    @Published public var hasFullDiskAccess: Bool = true
    @Published public var isScanning: Bool = false
    @Published public var isCleaning: Bool = false
    @Published public var hasCompletedInitialScan: Bool = false
    @Published public var statusMessage: String = "Ready to optimize your Mac"

    // Disk stats
    @Published public var diskTotalBytes: UInt64 = 0
    @Published public var diskAvailableBytes: UInt64 = 0

    // Apps & Leftovers
    @Published public var installedApps: [AppBundleInfo] = []
    @Published public var selectedAppLeftover: AppLeftover? = nil
    @Published public var selectedAppInfo: AppBundleInfo? = nil
    @Published public var selectedLeftoverPaths: Set<String> = []
    @Published public var isLoadingAppLeftover: Bool = false
    @Published public var uninstallFeedback: (success: Bool, message: String)? = nil

    private var leftoverCache: [String: AppLeftover] = [:]
    private var appSelectionTask: Task<Void, Never>? = nil

    // Orphaned Items
    @Published public var orphanedItems: [AppLeftover] = []
    @Published public var selectedOrphanIds: Set<String> = []
    @Published public var orphanCleanResult: CleanResult? = nil

    // Junk Items
    @Published public var junkSummary: JunkScanSummary? = nil
    @Published public var selectedJunkPaths: Set<String> = []

    // Trash Watcher Alerts
    @Published public var recentUninstalledAlert: AppLeftover? = nil
    @Published public var hasUnreadAlerts: Bool = false

    // Cleaning State & Preferences
    @Published public var lastCleanResult: CleanResult? = nil
    @Published public var appLanguage: AppLanguage = .english {
        didSet {
            UserDefaults.standard.set(appLanguage.rawValue, forKey: "brushcleaner.appLanguage")
            CleanerBridge.shared.logActivity(
                level: "SETTINGS",
                message: "Language changed to \(appLanguage.rawValue) (resolved: \(appLanguage.resolved.rawValue))"
            )
        }
    }
    public var lang: ResolvedLanguage { appLanguage.resolved }

    @Published public var snowEffectEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(snowEffectEnabled, forKey: "brushcleaner.snowEffectEnabled")
        }
    }
    @Published public var trashWatcherEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(trashWatcherEnabled, forKey: "brushcleaner.trashWatcherEnabled")
            if trashWatcherEnabled {
                startTrashWatcher()
            } else {
                AppTrashWatcher.shared.stop()
            }
        }
    }
    @Published public var launchAtLogin: Bool = false
    @Published public var launchAtLoginDetail: String = "Disabled"
    @Published public var cliStatus: CleanerBridge.CliStatus = CleanerBridge.shared.getCliStatus()
    @Published public var isUpdatingCli: Bool = false

    // Memory & Processes
    @Published public var memoryStats: MemoryStats = CleanerBridge.shared.getMemoryStats()
    @Published public var topProcesses: [RunningProcessInfo] = []
    @Published public var selectedProcessPids: Set<Int32> = []
    @Published public var isFreeingMemory: Bool = false
    @Published public var quittingProcessPid: Int32? = nil
    @Published public var lastMemoryResult: MemoryFreeResult? = nil

    private init() {
        let defaults = UserDefaults.standard
        if let savedLang = defaults.string(forKey: "brushcleaner.appLanguage"),
           let parsed = AppLanguage(rawValue: savedLang) {
            self.appLanguage = parsed
        }
        if defaults.object(forKey: "brushcleaner.snowEffectEnabled") != nil {
            self.snowEffectEnabled = defaults.bool(forKey: "brushcleaner.snowEffectEnabled")
        }
        if defaults.object(forKey: "brushcleaner.trashWatcherEnabled") != nil {
            self.trashWatcherEnabled = defaults.bool(forKey: "brushcleaner.trashWatcherEnabled")
        }
        checkPermissions()
        refreshDiskStats()

        // Check auto-startup status asynchronously off the main thread so launch never stalls
        Task.detached(priority: .utility) {
            let startup = CleanerBridge.shared.getLaunchAtLoginStatus()
            let cli = CleanerBridge.shared.getCliStatus()
            await MainActor.run {
                self.launchAtLogin = startup.enabled
                self.launchAtLoginDetail = startup.detail
                self.cliStatus = cli
            }
        }
    }

    public func refreshCliStatus() {
        self.cliStatus = CleanerBridge.shared.getCliStatus()
    }

    public func installCliTool() {
        guard !isUpdatingCli else { return }
        isUpdatingCli = true
        Task.detached(priority: .userInitiated) {
            let res = CleanerBridge.shared.installCliInPath()
            let updated = CleanerBridge.shared.getCliStatus()
            await MainActor.run {
                self.cliStatus = updated
                self.isUpdatingCli = false
                self.statusMessage = res.success
                    ? "Installed brush-cleaner CLI at \(res.message)"
                    : "CLI install cancelled or failed: \(res.message)"
            }
        }
    }

    public func uninstallCliTool() {
        guard !isUpdatingCli else { return }
        isUpdatingCli = true
        Task.detached(priority: .userInitiated) {
            let res = CleanerBridge.shared.uninstallCliFromPath()
            let updated = CleanerBridge.shared.getCliStatus()
            await MainActor.run {
                self.cliStatus = updated
                self.isUpdatingCli = false
                self.statusMessage = res.success
                    ? "Removed brush-cleaner CLI from /usr/local/bin"
                    : "Could not remove CLI: \(res.message)"
            }
        }
    }

    public func updateLaunchAtLogin(_ enabled: Bool) {
        Task.detached(priority: .userInitiated) {
            let result = CleanerBridge.shared.setLaunchAtLogin(enabled)
            await MainActor.run {
                self.launchAtLogin = result.enabled
                self.launchAtLoginDetail = result.detail
                self.statusMessage = result.enabled
                    ? "Auto startup enabled"
                    : "Auto startup disabled"
            }
        }
    }

    public var diskUsedBytes: UInt64 {
        diskTotalBytes > diskAvailableBytes ? diskTotalBytes - diskAvailableBytes : 0
    }

    public var diskUsedRatio: Double {
        guard diskTotalBytes > 0 else { return 0 }
        return Double(diskUsedBytes) / Double(diskTotalBytes)
    }

    public var totalOrphanedBytes: UInt64 {
        orphanedItems.reduce(0) { $0 + $1.totalBytes }
    }

    public var totalReclaimableBytes: UInt64 {
        (junkSummary?.totalCombinedBytes ?? 0) + totalOrphanedBytes
    }

    public var safeSmartCareBytes: UInt64 {
        guard let summary = junkSummary else { return 0 }
        return (summary.systemJunk + summary.developerJunk)
            .filter { $0.safety == .safe }
            .reduce(0) { $0 + $1.sizeBytes }
    }

    public var selectedJunkBytes: UInt64 {
        guard let summary = junkSummary else { return 0 }
        return (summary.systemJunk + summary.developerJunk)
            .filter { selectedJunkPaths.contains($0.path) }
            .reduce(0) { $0 + $1.sizeBytes }
    }

    public var selectedOrphanBytes: UInt64 {
        orphanedItems
            .filter { selectedOrphanIds.contains($0.id) }
            .reduce(0) { $0 + $1.totalBytes }
    }

    public var selectedLeftoverBytes: UInt64 {
        guard let leftover = selectedAppLeftover else { return 0 }
        return leftover.items
            .filter { selectedLeftoverPaths.contains($0.path) }
            .reduce(0) { $0 + $1.sizeBytes }
    }

    public func checkPermissions() {
        self.hasFullDiskAccess = CleanerBridge.shared.checkFullDiskAccess()
    }

    public func refreshDiskStats() {
        let homeURL = FileManager.default.homeDirectoryForCurrentUser
        if let values = try? homeURL.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]) {
            if let total = values.volumeTotalCapacity {
                self.diskTotalBytes = UInt64(max(0, total))
            }
            if let avail = values.volumeAvailableCapacityForImportantUsage {
                self.diskAvailableBytes = UInt64(max(0, avail))
            }
        }
    }

    public func scanAll() async {
        guard !isScanning else { return }
        isScanning = true
        defer { isScanning = false }

        lastCleanResult = nil
        leftoverCache.removeAll()
        statusMessage = "Scanning apps, caches & memory..."
        checkPermissions()
        refreshDiskStats()

        // Run independent scans in parallel for fast startup
        async let appsTask = CleanerBridge.shared.scanInstalledApps()
        async let orphanedTask = CleanerBridge.shared.scanOrphaned()
        async let junkTask = CleanerBridge.shared.scanJunk()
        async let procsTask = CleanerBridge.shared.getTopMemoryProcesses(limit: 25)

        let apps = await appsTask
        self.installedApps = apps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        let orphaned = await orphanedTask
        self.orphanedItems = orphaned.sorted { $0.totalBytes > $1.totalBytes }
        // Do NOT auto-check orphaned items; preserve only manually selected IDs that still exist
        let validOrphanIds = Set(self.orphanedItems.map { $0.id })
        self.selectedOrphanIds = self.selectedOrphanIds.intersection(validOrphanIds)

        let summary = await junkTask
        self.junkSummary = summary
        // Do NOT auto-check system & dev junk items; preserve only manually selected paths that still exist
        let validJunkPaths = Set((summary.systemJunk + summary.developerJunk).map { $0.path })
        self.selectedJunkPaths = self.selectedJunkPaths.intersection(validJunkPaths)

        self.memoryStats = CleanerBridge.shared.getMemoryStats()
        let procs = await procsTask
        self.topProcesses = procs
        let validPids = Set(procs.filter { !$0.isProtected }.map { $0.pid })
        self.selectedProcessPids = self.selectedProcessPids.intersection(validPids)

        hasCompletedInitialScan = true
        statusMessage = "Scan complete — \(ByteFormatter.format(safeSmartCareBytes)) ready to clean"
    }

    public var selectedProcessesMemoryBytes: UInt64 {
        topProcesses
            .filter { selectedProcessPids.contains($0.pid) && !$0.isProtected }
            .reduce(0) { $0 + $1.memoryBytes }
    }

    public func refreshMemory() async {
        self.memoryStats = CleanerBridge.shared.getMemoryStats()
        let procs = await CleanerBridge.shared.getTopMemoryProcesses(limit: 25)
        self.topProcesses = procs
        let validPids = Set(procs.filter { !$0.isProtected }.map { $0.pid })
        self.selectedProcessPids = self.selectedProcessPids.intersection(validPids)
    }

    public func toggleProcessSelection(_ pid: Int32) {
        if selectedProcessPids.contains(pid) {
            selectedProcessPids.remove(pid)
        } else {
            selectedProcessPids.insert(pid)
        }
    }

    public func quitProcess(_ proc: RunningProcessInfo) async {
        guard !proc.isProtected, !isFreeingMemory else { return }
        isFreeingMemory = true
        quittingProcessPid = proc.pid
        defer { quittingProcessPid = nil }
        statusMessage = "Closing \(proc.name) to free \(proc.formattedMemory)..."
        let res = await CleanerBridge.shared.freeUpMemory(processesToClose: [proc])
        self.lastMemoryResult = res
        await refreshMemory()
        isFreeingMemory = false
        statusMessage = "Closed \(proc.name) — Available RAM: \(memoryStats.formattedAvailable)"
    }

    public func freeUpMemory(includeSelectedProcesses: Bool = true) async {
        guard !isFreeingMemory else { return }
        isFreeingMemory = true
        let toClose = includeSelectedProcesses
            ? topProcesses.filter { selectedProcessPids.contains($0.pid) && !$0.isProtected }
            : []
        statusMessage = toClose.isEmpty
            ? "Optimizing RAM & purging inactive caches..."
            : "Closing \(toClose.count) process(es) & freeing RAM..."
        let res = await CleanerBridge.shared.freeUpMemory(processesToClose: toClose)
        self.lastMemoryResult = res
        self.selectedProcessPids.removeAll()
        await refreshMemory()
        isFreeingMemory = false
        statusMessage = "Memory freed (\(res.formattedFreed)) — Available RAM: \(memoryStats.formattedAvailable)"
    }

    public func selectApp(_ app: AppBundleInfo) {
        // Cancel any in-flight scan from a previous selection
        appSelectionTask?.cancel()
        self.selectedAppInfo = app

        // Instant cache hit (0ms)
        if let cached = leftoverCache[app.id] {
            self.isLoadingAppLeftover = false
            self.selectedAppLeftover = cached
            self.selectedLeftoverPaths = app.isProtected ? [] : Set(cached.items.map { $0.path })
            return
        }

        // Immediate UI feedback while scanning in background
        self.isLoadingAppLeftover = true
        self.selectedAppLeftover = nil
        self.selectedLeftoverPaths = []

        appSelectionTask = Task {
            let leftover = await CleanerBridge.shared.findLeftovers(
                bundleId: app.bundleId,
                appName: app.name,
                appPath: app.appPath
            )
            guard !Task.isCancelled, self.selectedAppInfo?.id == app.id else { return }
            self.leftoverCache[app.id] = leftover
            self.selectedAppLeftover = leftover
            self.selectedLeftoverPaths = app.isProtected ? [] : Set(leftover.items.map { $0.path })
            self.isLoadingAppLeftover = false
        }
    }

    public func toggleJunkSelection(_ path: String) {
        if selectedJunkPaths.contains(path) {
            selectedJunkPaths.remove(path)
        } else {
            selectedJunkPaths.insert(path)
        }
    }

    public func toggleSelectAllJunk() {
        guard let summary = junkSummary else { return }
        let allPaths = Set((summary.systemJunk + summary.developerJunk).map { $0.path })
        if selectedJunkPaths.count == allPaths.count {
            selectedJunkPaths.removeAll()
        } else {
            selectedJunkPaths = allPaths
        }
    }

    public func toggleOrphanSelection(_ id: String) {
        if selectedOrphanIds.contains(id) {
            selectedOrphanIds.remove(id)
        } else {
            selectedOrphanIds.insert(id)
        }
    }

    public func toggleSelectAllOrphans() {
        let allIds = Set(orphanedItems.map { $0.id })
        if selectedOrphanIds.count == allIds.count {
            selectedOrphanIds.removeAll()
        } else {
            selectedOrphanIds = allIds
        }
    }

    public func toggleLeftoverSelection(_ path: String) {
        if selectedLeftoverPaths.contains(path) {
            selectedLeftoverPaths.remove(path)
        } else {
            selectedLeftoverPaths.insert(path)
        }
    }

    public func cleanSelectedLeftovers() async {
        guard let leftover = selectedAppLeftover else { return }
        if let app = selectedAppInfo, app.isProtected {
            statusMessage = "Blocked: \(app.name) is a protected macOS built-in application."
            uninstallFeedback = (false, "\(app.name) is a protected macOS built-in application.")
            CleanerBridge.shared.logActivity(level: "PROTECTED", message: "Blocked uninstall attempt for macOS built-in app: \(app.name) (\(app.bundleId))")
            return
        }
        let paths = leftover.items.map { $0.path }.filter { selectedLeftoverPaths.contains($0) }
        guard !paths.isEmpty else { return }

        isCleaning = true
        uninstallFeedback = nil
        statusMessage = "Quitting \(leftover.appName) & moving files to Trash..."

        // 1. Gracefully quit target app if currently running
        await CleanerBridge.shared.quitRunningApp(bundleId: leftover.bundleId)

        // 2. Move selected app & leftover items safely to macOS Trash (with Admin Auth fallback if needed)
        let res = await CleanerBridge.shared.safeTrashPaths(paths, operation: "Uninstall (\(leftover.appName))")
        isCleaning = false

        if res.failedPaths.isEmpty && res.successCount > 0 {
            self.selectedAppLeftover = nil
            self.selectedAppInfo = nil
            self.selectedLeftoverPaths.removeAll()
            self.uninstallFeedback = (true, "Uninstalled \(leftover.appName) — moved \(res.successCount) item(s) (\(res.formattedFreed)) to Trash.")
        } else if res.successCount > 0 {
            self.uninstallFeedback = (false, "Partially uninstalled \(leftover.appName): \(res.successCount) moved to Trash, \(res.failedPaths.count) failed (check Activity Log).")
        } else {
            self.uninstallFeedback = (false, "Could not uninstall \(leftover.appName). Admin authorization or App Management permission may be required (check Activity Log).")
        }

        await scanAll()
        self.lastCleanResult = res
        if let fb = self.uninstallFeedback {
            self.statusMessage = fb.message
        }
    }

    /// Instantly drop list entries whose files are gone, so the UI never shows stale rows
    /// while the slower full rescan (can take ~20s on large caches) runs.
    private func pruneDeletedEntries() {
        let fm = FileManager.default
        if let summary = junkSummary {
            let sys = summary.systemJunk.filter { fm.fileExists(atPath: $0.path) }
            let dev = summary.developerJunk.filter { fm.fileExists(atPath: $0.path) }
            junkSummary = JunkScanSummary(
                systemJunk: sys,
                developerJunk: dev,
                totalSystemBytes: sys.reduce(0) { $0 + $1.sizeBytes },
                totalDevBytes: dev.reduce(0) { $0 + $1.sizeBytes }
            )
            selectedJunkPaths = selectedJunkPaths.intersection(Set((sys + dev).map { $0.path }))
        }
        orphanedItems = orphanedItems.filter { $0.items.contains { fm.fileExists(atPath: $0.path) } }
        selectedOrphanIds = selectedOrphanIds.intersection(Set(orphanedItems.map { $0.id }))
        refreshDiskStats()
    }

    private func refreshJunk() async {
        let summary = await CleanerBridge.shared.scanJunk()
        self.junkSummary = summary
        let valid = Set((summary.systemJunk + summary.developerJunk).map { $0.path })
        self.selectedJunkPaths = self.selectedJunkPaths.intersection(valid)
        refreshDiskStats()
    }

    private func refreshOrphans() async {
        let orphaned = await CleanerBridge.shared.scanOrphaned()
        self.orphanedItems = orphaned.sorted { $0.totalBytes > $1.totalBytes }
        let validIds = Set(self.orphanedItems.map { $0.id })
        self.selectedOrphanIds = self.selectedOrphanIds.intersection(validIds)
        refreshDiskStats()
    }

    public func cleanLeftovers(_ leftover: AppLeftover) async {
        let paths = leftover.items.map { $0.path }
        isCleaning = true
        orphanCleanResult = nil
        let res = await CleanerBridge.shared.safeTrashPaths(paths, operation: "App Leftovers (\(leftover.appName))")
        selectedOrphanIds.remove(leftover.id)
        pruneDeletedEntries()
        isCleaning = false
        self.lastCleanResult = res
        self.orphanCleanResult = res
        self.statusMessage = L10n.Orphaned.feedback(for: res, lang).message
        await refreshOrphans()
    }

    public func cleanSelectedOrphans() async {
        let paths = orphanedItems
            .filter { selectedOrphanIds.contains($0.id) }
            .flatMap { $0.items.map { $0.path } }
        guard !paths.isEmpty else { return }

        isCleaning = true
        orphanCleanResult = nil
        statusMessage = "Cleaning orphaned residues..."
        let res = await CleanerBridge.shared.safeTrashPaths(paths, operation: "Clean Orphaned Leftovers")
        selectedOrphanIds.removeAll()
        pruneDeletedEntries()
        isCleaning = false
        self.lastCleanResult = res
        self.orphanCleanResult = res
        self.statusMessage = L10n.Orphaned.feedback(for: res, lang).message
        await refreshOrphans()
    }

    public func cleanSelectedJunk() async {
        let paths = Array(selectedJunkPaths)
        guard !paths.isEmpty else { return }

        isCleaning = true
        statusMessage = "Cleaning selected junk & caches..."
        let res = await CleanerBridge.shared.safeTrashPaths(paths, operation: "Clean Selected Junk")
        selectedJunkPaths.removeAll()
        pruneDeletedEntries()
        isCleaning = false
        self.lastCleanResult = res
        statusMessage = res.successCount > 0
            ? "Cleaned \(res.formattedFreed) safely to macOS Trash"
            : L10n.Common.cleanFailed(lang)
        await refreshJunk()
    }

    public func cleanAllSmartCare() async {
        guard let summary = junkSummary else { return }
        let safePaths = (summary.systemJunk + summary.developerJunk)
            .filter { $0.safety == .safe }
            .map { $0.path }

        guard !safePaths.isEmpty else { return }

        isCleaning = true
        statusMessage = "Running Smart Care cleanup..."
        let res = await CleanerBridge.shared.safeTrashPaths(safePaths, operation: "Smart Care Cleanup")
        isCleaning = false
        await scanAll()
        self.lastCleanResult = res
        statusMessage = res.successCount > 0
            ? "Smart Care freed \(res.formattedFreed) (\(res.successCount) items moved to Trash)"
            : L10n.Common.cleanFailed(lang)
    }

    public func purgeAllCachesQuick() async {
        guard let summary = junkSummary else {
            await scanAll()
            return
        }
        guard !isCleaning else { return }
        isCleaning = true
        defer { isCleaning = false }
        let safePaths = (summary.systemJunk + summary.developerJunk)
            .filter { $0.safety == .safe }
            .map { $0.path }
        let res = await CleanerBridge.shared.safeTrashPaths(safePaths, operation: "Quick Cache Purge")
        self.lastCleanResult = res
        pruneDeletedEntries()
        await refreshJunk()
    }

    public func openActivityLog() {
        CleanerBridge.shared.openLogFile()
    }

    public func startTrashWatcher() {
        AppTrashWatcher.shared.start { leftover in
            Task { @MainActor in
                self.recentUninstalledAlert = leftover
                self.hasUnreadAlerts = true
                self.statusMessage = "\(leftover.appName) removed — \(leftover.formattedSize) leftovers detected"
                StatusBarController.shared.setAlertBadge(true)
            }
        }
    }

    public func dismissUninstalledAlert() {
        self.recentUninstalledAlert = nil
        self.hasUnreadAlerts = false
        StatusBarController.shared.setAlertBadge(false)
    }

    /// Memory optimization: called when window is hidden
    public func optimizeMemoryOnWindowClose() {
        self.selectedAppLeftover = nil
        NSApp.setActivationPolicy(.accessory)
    }

    /// Switch to regular mode when window opens
    public func restoreRegularActivationPolicy() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}
