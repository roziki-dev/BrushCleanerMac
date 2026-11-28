import Foundation
import AppKit
import Darwin
import ServiceManagement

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

                        let isProtected = appUrl.path.hasPrefix("/System/")
                            || bundleId.lowercased().hasPrefix("com.apple.")
                            || appName == "BrushCleanerMac"

                        results.append(AppBundleInfo(
                            name: appName,
                            bundleId: bundleId,
                            version: version,
                            iconPath: nil,
                            appPath: appUrl.path,
                            isProtected: isProtected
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

    /// Scan orphaned leftovers (capped by total time budget so startup never stalls)
    public func scanOrphaned(installedIds: Set<String>) async -> [AppLeftover] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let home = FileManager.default.homeDirectoryForCurrentUser
                let lib = home.appendingPathComponent("Library")
                var orphaned: [AppLeftover] = []
                let overallDeadline = CFAbsoluteTimeGetCurrent() + 2.5

                let scanDirs = [
                    (lib.appendingPathComponent("Containers"), "Sandbox Container"),
                    (lib.appendingPathComponent("Caches"), "Cache"),
                    (lib.appendingPathComponent("Saved Application State"), "Saved State")
                ]

                outer: for (dir, category) in scanDirs {
                    guard let contents = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else { continue }
                    for name in contents {
                        if CFAbsoluteTimeGetCurrent() > overallDeadline { break outer }
                        let lower = name.lowercased()
                        if lower.hasPrefix("com.apple.") || lower.hasPrefix("group.com.apple.") { continue }

                        let isBundleFormat = lower.hasPrefix("com.") || lower.hasPrefix("io.") || lower.hasPrefix("org.")
                        if isBundleFormat {
                            let cleanId = lower
                                .replacingOccurrences(of: ".savedstate", with: "")
                                .replacingOccurrences(of: ".plist", with: "")

                            if !installedIds.contains(cleanId) {
                                let itemUrl = dir.appendingPathComponent(name)
                                let size = self.calculateSize(at: itemUrl, maxDuration: 0.15)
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

    /// Gracefully quit a running app by bundle identifier before uninstalling it
    public func quitRunningApp(bundleId: String) async {
        guard !bundleId.isEmpty else { return }
        let hadRunning: Bool = await MainActor.run {
            let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId)
            guard !apps.isEmpty else { return false }
            for app in apps {
                app.terminate()
            }
            return true
        }
        if hadRunning {
            try? await Task.sleep(nanoseconds: 800_000_000)
        }
    }

    /// Move paths to macOS Trash safely, with automatic macOS Admin Auth fallback for root-owned /Applications bundles.
    /// Records every deleted item into activity.log.
    public func safeTrashPaths(_ paths: [String], operation: String = "App Cleanup") async -> CleanResult {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var successCount: UInt64 = 0
                var freedBytes: UInt64 = 0
                var pendingAdminItems: [(path: String, size: UInt64, error: String)] = []
                var failedPaths: [String] = []

                self.logActivity(level: "START", message: "Starting operation '\(operation)' on \(paths.count) item(s)")

                // Pass 1: Standard user-level macOS Trash
                for path in paths {
                    let url = URL(fileURLWithPath: path)
                    guard FileManager.default.fileExists(atPath: path) else { continue }
                    let size = self.calculateSize(at: url, maxDuration: 0.4)
                    do {
                        try FileManager.default.trashItem(at: url, resultingItemURL: nil)
                        successCount += 1
                        freedBytes += size
                        self.logDeletion(operation: operation, path: path, sizeBytes: size, success: true, error: nil)
                    } catch {
                        pendingAdminItems.append((path: path, size: size, error: error.localizedDescription))
                    }
                }

                // Pass 2: If any items failed (e.g., root-owned /Applications/*.app), prompt macOS Admin Auth once to move safely to ~/.Trash
                if !pendingAdminItems.isEmpty {
                    let trashDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash").path
                    let timestamp = Int(Date().timeIntervalSince1970)

                    var shellCommands: [String] = []
                    for (idx, item) in pendingAdminItems.enumerated() {
                        let baseName = URL(fileURLWithPath: item.path).lastPathComponent
                        let destBase = (trashDir as NSString).appendingPathComponent(baseName)
                        let destPath = FileManager.default.fileExists(atPath: destBase)
                            ? (trashDir as NSString).appendingPathComponent("\(timestamp)_\(idx)_\(baseName)")
                            : destBase

                        let srcEsc = self.shellQuote(item.path)
                        let dstEsc = self.shellQuote(destPath)
                        shellCommands.append("mv -f \(srcEsc) \(dstEsc)")
                    }

                    let combinedShell = shellCommands.joined(separator: " ; ")
                    let appleScriptEscaped = combinedShell
                        .replacingOccurrences(of: "\\", with: "\\\\")
                        .replacingOccurrences(of: "\"", with: "\\\"")

                    let osa = Process()
                    osa.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
                    osa.arguments = ["-e", "do shell script \"\(appleScriptEscaped)\" with administrator privileges"]
                    let errPipe = Pipe()
                    osa.standardError = errPipe
                    osa.standardOutput = FileHandle.nullDevice

                    var osaErrorText = ""
                    do {
                        try osa.run()
                        osa.waitUntilExit()
                        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                        osaErrorText = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    } catch {
                        osaErrorText = error.localizedDescription
                    }

                    // Verify which items were successfully moved to Trash
                    for item in pendingAdminItems {
                        if !FileManager.default.fileExists(atPath: item.path) {
                            successCount += 1
                            freedBytes += item.size
                            self.logDeletion(operation: "\(operation) [Admin]", path: item.path, sizeBytes: item.size, success: true, error: nil)
                        } else {
                            failedPaths.append(item.path)
                            let reason = osaErrorText.isEmpty ? item.error : osaErrorText
                            self.logDeletion(operation: operation, path: item.path, sizeBytes: item.size, success: false, error: reason)
                        }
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

    private func shellQuote(_ str: String) -> String {
        "'" + str.replacingOccurrences(of: "'", with: "'\\''") + "'"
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

    // MARK: - Memory & Process Management

    /// Read live macOS physical & virtual memory statistics via Darwin host_statistics64
    public func getMemoryStats() -> MemoryStats {
        let totalBytes = ProcessInfo.processInfo.physicalMemory
        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let page = UInt64(pageSize)

        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)

        let result = withUnsafeMutablePointer(to: &vmStats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }

        guard result == KERN_SUCCESS else {
            return MemoryStats(
                totalBytes: totalBytes,
                usedBytes: 0,
                availableBytes: totalBytes,
                activeBytes: 0,
                wiredBytes: 0,
                compressedBytes: 0,
                inactiveBytes: 0
            )
        }

        let active = UInt64(vmStats.active_count) * page
        let wired = UInt64(vmStats.wire_count) * page
        let compressed = UInt64(vmStats.compressor_page_count) * page
        let inactive = UInt64(vmStats.inactive_count) * page
        let free = UInt64(vmStats.free_count) * page
        let speculative = UInt64(vmStats.speculative_count) * page

        let used = min(totalBytes, active + wired + compressed)
        let available = min(totalBytes, free + inactive + speculative)

        return MemoryStats(
            totalBytes: totalBytes,
            usedBytes: used,
            availableBytes: available,
            activeBytes: active,
            wiredBytes: wired,
            compressedBytes: compressed,
            inactiveBytes: inactive
        )
    }

    /// Fetch top memory-consuming processes on macOS, enriched with NSWorkspace app metadata
    public func getTopMemoryProcesses(limit: Int = 25) async -> [RunningProcessInfo] {
        // Safely collect NSWorkspace app metadata on the MainActor (AppKit requirement)
        let appMetadata: [Int32: (name: String?, bundlePath: String?, isRegular: Bool)] = await MainActor.run {
            var map: [Int32: (name: String?, bundlePath: String?, isRegular: Bool)] = [:]
            for app in NSWorkspace.shared.runningApplications {
                map[app.processIdentifier] = (
                    name: app.localizedName,
                    bundlePath: app.bundleURL?.path,
                    isRegular: app.activationPolicy == .regular
                )
            }
            return map
        }

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let protectedNames: Set<String> = [
                    "kernel_task", "launchd", "WindowServer", "Finder", "Dock",
                    "SystemUIServer", "loginwindow", "mds", "mds_stores", "coreaudiod",
                    "BrushCleanerMac", "ControlCenter", "NotificationCenter"
                ]

                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/bin/ps")
                process.arguments = ["-axm", "-o", "pid=,rss=,pcpu=,comm="]

                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = FileHandle.nullDevice

                var results: [RunningProcessInfo] = []
                do {
                    try process.run()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    process.waitUntilExit()

                    if let output = String(data: data, encoding: .utf8) {
                        for line in output.split(separator: "\n") {
                            let trimmed = line.trimmingCharacters(in: .whitespaces)
                            if trimmed.isEmpty { continue }

                            let parts = trimmed.split(maxSplits: 3, omittingEmptySubsequences: true, whereSeparator: { $0.isWhitespace })
                            guard parts.count >= 4,
                                  let pid = Int32(parts[0]),
                                  let rssKB = UInt64(parts[1]) else { continue }

                            let cpu = Double(parts[2].replacingOccurrences(of: ",", with: ".")) ?? 0.0
                            let commPath = String(parts[3])
                            let memBytes = rssKB * 1024
                            if memBytes < 10 * 1024 * 1024 { continue } // Skip tiny <10MB processes

                            let meta = appMetadata[pid]
                            let baseName = meta?.name
                                ?? URL(fileURLWithPath: commPath).lastPathComponent

                            let isProtected = protectedNames.contains(baseName)
                                || pid <= 1
                                || pid == ProcessInfo.processInfo.processIdentifier
                                || commPath.hasPrefix("/System/Library/")
                                || commPath.hasPrefix("/usr/libexec/")
                                || commPath.hasPrefix("/usr/sbin/")

                            let isUserApp = (meta?.isRegular == true)
                                || commPath.contains(".app/")

                            results.append(RunningProcessInfo(
                                pid: pid,
                                name: baseName,
                                bundlePath: meta?.bundlePath,
                                memoryBytes: memBytes,
                                cpuPercent: cpu,
                                isUserApp: isUserApp,
                                isProtected: isProtected
                            ))

                            if results.count >= limit { break }
                        }
                    }
                } catch {
                    self.logActivity(level: "ERROR", message: "Failed to list processes: \(error.localizedDescription)")
                }

                continuation.resume(returning: results)
            }
        }
    }

    /// Gracefully terminate a user application or process to reclaim RAM, logging to activity.log
    public func terminateProcess(_ proc: RunningProcessInfo) async -> Bool {
        guard !proc.isProtected else { return false }

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var terminated = false

                if let app = NSRunningApplication(processIdentifier: proc.pid) {
                    terminated = app.terminate()
                }

                if !terminated {
                    terminated = (kill(proc.pid, SIGTERM) == 0)
                }

                let status = terminated ? "Terminated cleanly" : "Failed to terminate"
                self.logActivity(
                    level: "MEMORY",
                    message: "Process: \(proc.name) (PID \(proc.pid)) | Memory: \(proc.formattedMemory) | Status: \(status)"
                )

                continuation.resume(returning: terminated)
            }
        }
    }

    /// Free up inactive/purgeable RAM and optionally close selected heavy processes
    public func freeUpMemory(processesToClose: [RunningProcessInfo] = []) async -> MemoryFreeResult {
        let beforeStats = getMemoryStats()

        var closedCount = 0
        for proc in processesToClose where !proc.isProtected {
            if await terminateProcess(proc) {
                closedCount += 1
            }
        }

        // Perform a safe, brief user-space memory pressure & cache trim pass
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInitiated).async {
                // Attempt macOS `purge` if user has privileges (silently ignored if non-root)
                let purgeProc = Process()
                purgeProc.executableURL = URL(fileURLWithPath: "/usr/sbin/purge")
                purgeProc.standardOutput = FileHandle.nullDevice
                purgeProc.standardError = FileHandle.nullDevice
                try? purgeProc.run()
                purgeProc.waitUntilExit()

                // Release local URLCache / autorelease pools and give macOS VM compressor a moment to settle
                URLCache.shared.removeAllCachedResponses()
                Thread.sleep(forTimeInterval: 0.45)
                continuation.resume()
            }
        }

        let afterStats = getMemoryStats()
        let deltaAvail = afterStats.availableBytes > beforeStats.availableBytes
            ? afterStats.availableBytes - beforeStats.availableBytes
            : 0
        let estimatedFromClosed = processesToClose.reduce(UInt64(0)) { $0 + $1.memoryBytes }
        let freedBytes = max(deltaAvail, closedCount > 0 ? estimatedFromClosed : deltaAvail)

        logActivity(
            level: "MEMORY",
            message: "Free Up RAM completed | Closed \(closedCount) process(es) | Freed: \(ByteFormatter.format(freedBytes)) | Available RAM: \(afterStats.formattedAvailable)"
        )

        return MemoryFreeResult(
            beforeAvailableBytes: beforeStats.availableBytes,
            afterAvailableBytes: afterStats.availableBytes,
            freedBytes: freedBytes,
            closedProcessesCount: closedCount
        )
    }

    // MARK: - Auto Startup (Launch at Login via SMAppService / LaunchAgent)

    private var launchAgentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/com.brushcleaner.mac.plist")
    }

    private var isRunningAsAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension.lowercased() == "app" && Bundle.main.bundleIdentifier != nil
    }

    /// Check real macOS auto-startup state (SMAppService for .app bundles, LaunchAgent plist for bare binaries)
    public func getLaunchAtLoginStatus() -> (enabled: Bool, detail: String) {
        if isRunningAsAppBundle, SMAppService.mainApp.status == .enabled {
            return (true, "Active via macOS Login Items (SMAppService)")
        }
        if FileManager.default.fileExists(atPath: launchAgentURL.path) {
            return (true, "Active via LaunchAgent (\(launchAgentURL.path))")
        }
        return (false, "Disabled")
    }

    /// Enable or disable macOS auto startup cleanly
    public func setLaunchAtLogin(_ enabled: Bool) -> (enabled: Bool, detail: String) {
        let fm = FileManager.default

        if enabled {
            // 1. Prefer native SMAppService only when running inside a real .app bundle
            if isRunningAsAppBundle {
                do {
                    try SMAppService.mainApp.register()
                    logActivity(level: "SETTINGS", message: "Auto Startup enabled via SMAppService")
                    return (true, "Active via macOS Login Items (SMAppService)")
                } catch {
                    logActivity(level: "SETTINGS", message: "SMAppService register fallback to LaunchAgent: \(error.localizedDescription)")
                }
            }

            // 2. Fallback: write standard user LaunchAgent plist for bare SwiftPM or direct binaries
            let execPath = Bundle.main.executablePath ?? ProcessInfo.processInfo.arguments.first ?? ""
            guard !execPath.isEmpty else {
                return (false, "Failed: could not resolve executable path")
            }

            let launchAgentsDir = launchAgentURL.deletingLastPathComponent()
            try? fm.createDirectory(at: launchAgentsDir, withIntermediateDirectories: true)

            let plistDict: [String: Any] = [
                "Label": "com.brushcleaner.mac",
                "ProgramArguments": [execPath],
                "RunAtLoad": true,
                "KeepAlive": false
            ]

            do {
                let data = try PropertyListSerialization.data(fromPropertyList: plistDict, format: .xml, options: 0)
                try data.write(to: launchAgentURL, options: .atomic)
                logActivity(level: "SETTINGS", message: "Auto Startup enabled via LaunchAgent: \(launchAgentURL.path)")
                return (true, "Active via LaunchAgent (\(launchAgentURL.path))")
            } catch {
                logActivity(level: "ERROR", message: "Failed to write LaunchAgent plist: \(error.localizedDescription)")
                return (false, "Failed: \(error.localizedDescription)")
            }
        } else {
            // Disable both SMAppService (if .app bundle) and LaunchAgent plist if present
            if isRunningAsAppBundle {
                try? SMAppService.mainApp.unregister()
            }
            if fm.fileExists(atPath: launchAgentURL.path) {
                try? fm.removeItem(at: launchAgentURL)
            }
            logActivity(level: "SETTINGS", message: "Auto Startup disabled")
            return (false, "Disabled")
        }
    }

    private func calculateSize(at url: URL, maxDuration: TimeInterval = 0.6) -> UInt64 {
        var size: UInt64 = 0
        let fm = FileManager.default
        var isDir: ObjCBool = false

        guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { return 0 }

        // Never follow top-level symlinks
        if let vals = try? url.resourceValues(forKeys: [.isSymbolicLinkKey, .fileSizeKey]),
           vals.isSymbolicLink == true {
            return UInt64(vals.fileSize ?? 0)
        }

        if !isDir.boolValue {
            let attrs = try? fm.attributesOfItem(atPath: url.path)
            return (attrs?[.size] as? NSNumber)?.uint64Value ?? 0
        }

        let startTime = CFAbsoluteTimeGetCurrent()
        let keys: [URLResourceKey] = [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey, .isDirectoryKey]
        var visitedCount = 0

        if let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: keys,
            options: [.skipsPackageDescendants]
        ) {
            for case let fileURL as URL in enumerator {
                visitedCount += 1
                // Periodically enforce time budget so huge folders/network mounts never hang UI
                if visitedCount & 255 == 0 {
                    if CFAbsoluteTimeGetCurrent() - startTime > maxDuration {
                        break
                    }
                }

                guard let resourceValues = try? fileURL.resourceValues(forKeys: Set(keys)) else {
                    continue
                }

                // Skip symlinks (macOS Containers have symlinks to ~/Desktop, ~/Documents, iCloud, etc.)
                if resourceValues.isSymbolicLink == true {
                    enumerator.skipDescendants()
                    continue
                }

                if resourceValues.isRegularFile == true {
                    size += UInt64(resourceValues.fileSize ?? 0)
                }
            }
        }
        return size
    }
}
