import Foundation

public final class CleanerBridge: @unchecked Sendable {
    public static let shared = CleanerBridge()

    private init() {}

    /// Check macOS Full Disk Access (TCC)
    public func checkFullDiskAccess() -> Bool {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let containers = home.appendingPathComponent("Library/Containers")
        return (try? FileManager.default.contentsOfDirectory(atPath: containers.path)) != nil
    }

    /// Open System Settings to Full Disk Access pane
    public func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Scan installed applications
    public func scanInstalledApps() async -> [AppBundleInfo] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var results: [AppBundleInfo] = []
                let searchPaths = [
                    "/Applications",
                    "/System/Applications",
                    FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path
                ]

                for dir in searchPaths {
                    guard let contents = try? FileManager.default.contentsOfDirectory(atPath: dir) else { continue }
                    for item in contents where item.hasSuffix(".app") {
                        let appUrl = URL(fileURLWithPath: dir).appendingPathComponent(item)
                        let plistUrl = appUrl.appendingPathComponent("Contents/Info.plist")

                        var bundleId = ""
                        var appName = item.replacingOccurrences(of: ".app", with: "")
                        var version: String? = nil

                        if let data = try? Data(contentsOf: plistUrl),
                           let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] {
                            bundleId = plist["CFBundleIdentifier"] as? String ?? ""
                            if let displayName = plist["CFBundleDisplayName"] as? String {
                                appName = displayName
                            } else if let bName = plist["CFBundleName"] as? String {
                                appName = bName
                            }
                            version = (plist["CFBundleShortVersionString"] as? String) ?? (plist["CFBundleVersion"] as? String)
                        }

                        results.append(AppBundleInfo(
                            name: appName,
                            bundleId: bundleId,
                            version: version,
                            iconPath: nil,
                            appPath: appUrl.path
                        ))
                    }
                }
                continuation.resume(returning: results)
            }
        }
    }

    /// Find leftovers for a specific app
    public func findLeftovers(bundleId: String, appName: String, appPath: String?) async -> AppLeftover {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let home = FileManager.default.homeDirectoryForCurrentUser
                let lib = home.appendingPathComponent("Library")
                var items: [LeftoverItem] = []

                let candidates: [(URL, String)] = [
                    (lib.appendingPathComponent("Containers/\(bundleId)"), "Sandbox Container"),
                    (lib.appendingPathComponent("Caches/\(bundleId)"), "Cache"),
                    (lib.appendingPathComponent("Logs/\(bundleId)"), "Logs"),
                    (lib.appendingPathComponent("Application Support/\(bundleId)"), "Application Support"),
                    (lib.appendingPathComponent("Application Support/\(appName)"), "Application Support"),
                    (lib.appendingPathComponent("Saved Application State/\(bundleId).savedState"), "Saved State"),
                    (lib.appendingPathComponent("Preferences/\(bundleId).plist"), "Preferences"),
                ]

                if let appPath = appPath, FileManager.default.fileExists(atPath: appPath) {
                    let size = self.calculateSize(at: URL(fileURLWithPath: appPath))
                    items.append(LeftoverItem(path: appPath, sizeBytes: size, category: "Application Bundle"))
                }

                for (candUrl, category) in candidates {
                    if FileManager.default.fileExists(atPath: candUrl.path) {
                        let size = self.calculateSize(at: candUrl)
                        items.append(LeftoverItem(path: candUrl.path, sizeBytes: size, category: category))
                    }
                }

                let total = items.reduce(0) { $0 + $1.sizeBytes }
                let leftover = AppLeftover(
                    appName: appName,
                    bundleId: bundleId,
                    iconPath: nil,
                    appPath: appPath,
                    items: items,
                    totalBytes: total,
                    safety: .safe
                )
                continuation.resume(returning: leftover)
            }
        }
    }

    /// Scan orphaned leftovers
    public func scanOrphaned(installedIds: Set<String>) async -> [AppLeftover] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let home = FileManager.default.homeDirectoryForCurrentUser
                let lib = home.appendingPathComponent("Library")
                var orphaned: [AppLeftover] = []

                let scanDirs = [
                    (lib.appendingPathComponent("Containers"), "Sandbox Container"),
                    (lib.appendingPathComponent("Caches"), "Cache"),
                    (lib.appendingPathComponent("Saved Application State"), "Saved State")
                ]

                for (dir, category) in scanDirs {
                    guard let contents = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else { continue }
                    for name in contents {
                        let lower = name.lowercased()
                        if lower.hasPrefix("com.apple.") || lower.hasPrefix("group.com.apple.") { continue }

                        let isBundleFormat = lower.hasPrefix("com.") || lower.hasPrefix("io.") || lower.hasPrefix("org.")
                        if isBundleFormat {
                            let cleanId = lower
                                .replacingOccurrences(of: ".savedstate", with: "")
                                .replacingOccurrences(of: ".plist", with: "")

                            if !installedIds.contains(cleanId) {
                                let itemUrl = dir.appendingPathComponent(name)
                                let size = self.calculateSize(at: itemUrl)
                                if size > 0 {
                                    orphaned.append(AppLeftover(
                                        appName: cleanId,
                                        bundleId: cleanId,
                                        iconPath: nil,
                                        appPath: nil,
                                        items: [LeftoverItem(path: itemUrl.path, sizeBytes: size, category: category)],
                                        totalBytes: size,
                                        safety: .review
                                    ))
                                }
                            }
                        }
                    }
                }
                continuation.resume(returning: orphaned)
            }
        }
    }

    /// Scan all system and developer junk
    public func scanJunk() async -> JunkScanSummary {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let home = FileManager.default.homeDirectoryForCurrentUser
                var sysItems: [JunkItem] = []
                var devItems: [JunkItem] = []

                // System Logs
                let logs = home.appendingPathComponent("Library/Logs")
                let logSize = self.calculateSize(at: logs)
                if logSize > 0 {
                    sysItems.append(JunkItem(
                        name: "System & User Logs",
                        path: logs.path,
                        category: "System Logs",
                        sizeBytes: logSize,
                        description: "Old diagnostic and application runtime logs",
                        safety: .safe
                    ))
                }

                // Developer targets
                let devTargets: [(URL, String, String)] = [
                    (home.appendingPathComponent("Library/Developer/Xcode/DerivedData"), "Xcode DerivedData", "Xcode build output and intermediate indices"),
                    (home.appendingPathComponent("Library/Developer/CoreSimulator/Caches"), "iOS Simulator Caches", "CoreSimulator runtime cache files"),
                    (home.appendingPathComponent("Library/Caches/Homebrew"), "Homebrew Cache", "Downloaded package bottles"),
                    (home.appendingPathComponent(".cargo/registry/cache"), "Cargo Registry Cache", "Cached Rust crate archives"),
                    (home.appendingPathComponent(".gradle/caches"), "Gradle Build Cache", "Downloaded Java dependencies and tasks"),
                    (home.appendingPathComponent(".npm/_cacache"), "npm Cache", "npm package tarballs")
                ]

                for (url, name, desc) in devTargets {
                    if FileManager.default.fileExists(atPath: url.path) {
                        let size = self.calculateSize(at: url)
                        if size > 0 {
                            devItems.append(JunkItem(
                                name: name,
                                path: url.path,
                                category: "Developer Junk",
                                sizeBytes: size,
                                description: desc,
                                safety: .safe
                            ))
                        }
                    }
                }

                let totalSys = sysItems.reduce(0) { $0 + $1.sizeBytes }
                let totalDev = devItems.reduce(0) { $0 + $1.sizeBytes }

                continuation.resume(returning: JunkScanSummary(
                    systemJunk: sysItems,
                    developerJunk: devItems,
                    totalSystemBytes: totalSys,
                    totalDevBytes: totalDev
                ))
            }
        }
    }

    /// Move paths to macOS Trash safely, recording every deleted item into the activity log file
    public func safeTrashPaths(_ paths: [String], operation: String = "App Cleanup") async -> CleanResult {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var successCount: UInt64 = 0
                var freedBytes: UInt64 = 0
                var failedPaths: [String] = []

                self.logActivity(level: "START", message: "Starting operation '\(operation)' on \(paths.count) item(s)")

                for path in paths {
                    let url = URL(fileURLWithPath: path)
                    let size = self.calculateSize(at: url)
                    do {
                        try FileManager.default.trashItem(at: url, resultingItemURL: nil)
                        successCount += 1
                        freedBytes += size
                        self.logDeletion(operation: operation, path: path, sizeBytes: size, success: true, error: nil)
                    } catch {
                        failedPaths.append(path)
                        self.logDeletion(operation: operation, path: path, sizeBytes: size, success: false, error: error.localizedDescription)
                    }
                }

                self.logActivity(level: "COMPLETE", message: "Finished '\(operation)': \(successCount) items moved to Trash, freed \(ByteFormatter.format(freedBytes)), \(failedPaths.count) failed")

                continuation.resume(returning: CleanResult(
                    successCount: successCount,
                    freedBytes: freedBytes,
                    failedPaths: failedPaths
                ))
            }
        }
    }

    /// Primary activity log file path: ~/Library/Logs/BrushCleanerMac/activity.log
    public var logFileURL: URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let logsDir = home.appendingPathComponent("Library/Logs/BrushCleanerMac")
        try? FileManager.default.createDirectory(at: logsDir, withIntermediateDirectories: true)
        return logsDir.appendingPathComponent("activity.log")
    }

    /// Log file deletion activity with date/time, operation, file path, size, and status
    public func logDeletion(operation: String, path: String, sizeBytes: UInt64, success: Bool, error: String?) {
        let timestamp = ISO8601DateFormatter.string(from: Date(), timeZone: .current, formatOptions: [.withFullDate, .withTime, .withSpaceBetweenDateAndTime])
        let sizeStr = ByteFormatter.format(sizeBytes)
        let statusStr = success ? "Moved to macOS Trash" : "FAILED - \(error ?? "Unknown error")"
        let line = "[\(timestamp)] [DELETED] Operation: \(operation) | Path: \(path) | Size: \(sizeStr) | Status: \(statusStr)\n"

        appendLogLine(line)
    }

    /// General activity logging
    public func logActivity(level: String, message: String) {
        let timestamp = ISO8601DateFormatter.string(from: Date(), timeZone: .current, formatOptions: [.withFullDate, .withTime, .withSpaceBetweenDateAndTime])
        let line = "[\(timestamp)] [\(level)] \(message)\n"
        appendLogLine(line)
    }

    private func appendLogLine(_ line: String) {
        let url = logFileURL
        if let data = line.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: url.path) {
                if let fileHandle = try? FileHandle(forWritingTo: url) {
                    fileHandle.seekToEndOfFile()
                    fileHandle.write(data)
                    fileHandle.closeFile()
                }
            } else {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    /// Open activity.log in default application
    public func openLogFile() {
        let url = logFileURL
        if !FileManager.default.fileExists(atPath: url.path) {
            logActivity(level: "INIT", message: "Log initialized.")
        }
        NSWorkspace.shared.open(url)
    }

    private func calculateSize(at url: URL) -> UInt64 {
        var size: UInt64 = 0
        let fm = FileManager.default
        var isDir: ObjCBool = false

        guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { return 0 }

        if !isDir.boolValue {
            let attrs = try? fm.attributesOfItem(atPath: url.path)
            return (attrs?[.size] as? NSNumber)?.uint64Value ?? 0
        }

        if let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey], options: [.skipsPackageDescendants]) {
            for case let fileURL as URL in enumerator {
                if let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
                   resourceValues.isRegularFile == true {
                    size += UInt64(resourceValues.fileSize ?? 0)
                }
            }
        }
        return size
    }
}
