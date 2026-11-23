import SwiftUI
import AppKit

public enum NavigationSection: String, CaseIterable, Identifiable {
    case uninstaller = "App Uninstaller"
    case orphaned = "Orphaned Files"
    case junk = "Junk & Dev Cache"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .uninstaller: return "trash"
        case .orphaned: return "shippingbox"
        case .junk: return "wrench.and.screwdriver"
        }
    }
}

@MainActor
public final class AppState: ObservableObject {
    public static let shared = AppState()

    @Published public var selectedSection: NavigationSection = .uninstaller
    @Published public var hasFullDiskAccess: Bool = true
    @Published public var isScanning: Bool = false
    @Published public var statusMessage: String = "Ready"

    // Apps & Leftovers
    @Published public var installedApps: [AppBundleInfo] = []
    @Published public var selectedAppLeftover: AppLeftover? = nil
    @Published public var selectedAppInfo: AppBundleInfo? = nil

    // Orphaned Items
    @Published public var orphanedItems: [AppLeftover] = []

    // Junk Items
    @Published public var junkSummary: JunkScanSummary? = nil

    // Trash Watcher Alerts
    @Published public var recentUninstalledAlert: AppLeftover? = nil
    @Published public var hasUnreadAlerts: Bool = false

    // Cleaning State
    @Published public var lastCleanResult: CleanResult? = nil
    @Published public var showCleanConfirmation: Bool = false

    private init() {
        checkPermissions()
    }

    public func checkPermissions() {
        self.hasFullDiskAccess = CleanerBridge.shared.checkFullDiskAccess()
    }

    public func scanAll() async {
        isScanning = true
        statusMessage = "Scanning apps & leftovers..."

        checkPermissions()
        let apps = await CleanerBridge.shared.scanInstalledApps()
        self.installedApps = apps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        let ids = Set(apps.map { $0.bundleId.lowercased() })
        statusMessage = "Scanning orphaned files..."
        self.orphanedItems = await CleanerBridge.shared.scanOrphaned(installedIds: ids)

        statusMessage = "Scanning developer & system junk..."
        self.junkSummary = await CleanerBridge.shared.scanJunk()

        isScanning = false
        statusMessage = "Scan complete."
    }

    public func selectApp(_ app: AppBundleInfo) async {
        self.selectedAppInfo = app
        self.selectedAppLeftover = await CleanerBridge.shared.findLeftovers(
            bundleId: app.bundleId,
            appName: app.name,
            appPath: app.appPath
        )
    }

    public func cleanLeftovers(_ leftover: AppLeftover) async {
        let paths = leftover.items.map { $0.path }
        let res = await CleanerBridge.shared.safeTrashPaths(paths, operation: "App Leftovers (\(leftover.appName))")
        self.lastCleanResult = res
        // Refresh
        await scanAll()
    }

    public func cleanJunk(safeOnly: Bool) async {
        guard let summary = junkSummary else { return }
        var paths: [String] = []
        for item in summary.systemJunk {
            if !safeOnly || item.safety == .safe { paths.push(item.path) }
        }
        for item in summary.developerJunk {
            if !safeOnly || item.safety == .safe { paths.push(item.path) }
        }

        let res = await CleanerBridge.shared.safeTrashPaths(paths, operation: safeOnly ? "Clean Safe Junk" : "Clean All Junk")
        self.lastCleanResult = res
        self.junkSummary = await CleanerBridge.shared.scanJunk()
    }

    public func purgeAllCachesQuick() async {
        guard let summary = junkSummary else {
            await scanAll()
            return
        }
        let safePaths = (summary.systemJunk + summary.developerJunk)
            .filter { $0.safety == .safe }
            .map { $0.path }
        _ = await CleanerBridge.shared.safeTrashPaths(safePaths, operation: "Quick Cache Purge")
        self.junkSummary = await CleanerBridge.shared.scanJunk()
    }

    public func openActivityLog() {
        CleanerBridge.shared.openLogFile()
    }

    /// Memory optimization: called when window is hidden
    public func optimizeMemoryOnWindowClose() {
        // Clear heavy UI selection and preview caches
        self.selectedAppLeftover = nil
        NSApp.setActivationPolicy(.accessory)
    }

    /// Switch to regular mode when window opens
    public func restoreRegularActivationPolicy() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}

private extension Array {
    mutating func push(_ element: Element) {
        append(element)
    }
}
