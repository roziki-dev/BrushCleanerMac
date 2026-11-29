import Foundation
import AppKit
import Darwin
import ServiceManagement
import CCleanerFFI

/// Swift bridge that delegates all core scanning, junk analysis, memory inspection,
/// safe trashing, and activity logging directly to the statically linked Rust `cleaner-core` engine.
public final class CleanerBridge: @unchecked Sendable {
    public static let shared = CleanerBridge()

    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    private init() {}

    // MARK: - Rust FFI String Helper

    private func takeRustString(_ ptr: UnsafeMutablePointer<CChar>?) -> String {
        guard let ptr = ptr else { return "" }
        defer { cleaner_free_string(ptr) }
        return String(cString: ptr)
    }

    private var rulesDirectoryPath: String {
        let candidates = [
            "rules",
            "../../rules",
            Bundle.main.resourcePath.map { ($0 as NSString).appendingPathComponent("rules") } ?? ""
        ]
        for path in candidates where !path.isEmpty && FileManager.default.fileExists(atPath: path) {
            return path
        }
        return ""
    }

    // MARK: - Permissions (Rust Core)

    /// Check macOS Full Disk Access (TCC) via Rust cleaner-core
    public func checkFullDiskAccess() -> Bool {
        cleaner_check_full_disk_access()
    }

    /// Open System Settings to Full Disk Access pane
    public func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - App & Leftover Scanning (Rust Core)

    /// Scan installed applications via Rust `cleaner_core::scan_installed_apps`
    public func scanInstalledApps() async -> [AppBundleInfo] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let json = self.takeRustString(cleaner_scan_installed_apps_json())
                let apps = (try? self.decoder.decode([AppBundleInfo].self, from: Data(json.utf8))) ?? []
                continuation.resume(returning: apps)
            }
        }
    }

    /// Find leftovers for a specific app via Rust `cleaner_core::find_app_leftovers`
    public func findLeftovers(bundleId: String, appName: String, appPath: String?) async -> AppLeftover {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let json = bundleId.withCString { bidPtr in
                    appName.withCString { namePtr in
                        (appPath ?? "").withCString { pathPtr in
                            "".withCString { iconPtr in
                                self.takeRustString(
                                    cleaner_find_app_leftovers_json(bidPtr, namePtr, pathPtr, iconPtr)
                                )
                            }
                        }
                    }
                }
                if let parsed = try? self.decoder.decode(AppLeftover.self, from: Data(json.utf8)) {
                    continuation.resume(returning: parsed)
                } else {
                    continuation.resume(returning: AppLeftover(
                        appName: appName,
                        bundleId: bundleId,
                        iconPath: nil,
                        appPath: appPath,
                        items: [],
                        totalBytes: 0,
                        safety: .safe
                    ))
                }
            }
        }
    }

    /// Scan orphaned leftovers + community TOML rules via Rust `cleaner_core::scan_orphaned_leftovers`
    public func scanOrphaned() async -> [AppLeftover] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let rulesDir = self.rulesDirectoryPath
                let json = rulesDir.withCString { ptr in
                    self.takeRustString(cleaner_scan_orphaned_leftovers_json(ptr))
                }
                let orphaned = (try? self.decoder.decode([AppLeftover].self, from: Data(json.utf8))) ?? []
                continuation.resume(returning: orphaned)
            }
        }
    }

    /// Scan all system and developer junk via Rust `cleaner_core::scan_all_junk`
    public func scanJunk() async -> JunkScanSummary {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let json = self.takeRustString(cleaner_scan_all_junk_json())
                if let summary = try? self.decoder.decode(JunkScanSummary.self, from: Data(json.utf8)) {
                    continuation.resume(returning: summary)
                } else {
                    continuation.resume(returning: JunkScanSummary(
                        systemJunk: [],
                        developerJunk: [],
                        totalSystemBytes: 0,
                        totalDevBytes: 0
                    ))
                }
            }
        }
    }

    // MARK: - Safe Trashing & Admin Auth Fallback (Rust Core + macOS Admin Auth)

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

    /// Move paths to macOS Trash via Rust `cleaner_core::safe_trash_many_with_op`,
    /// with automatic macOS Admin Auth fallback for root-owned /Applications bundles.
    public func safeTrashPaths(_ paths: [String], operation: String = "App Cleanup") async -> CleanResult {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let pathsJson = (try? String(data: self.encoder.encode(paths), encoding: .utf8)) ?? "[]"

                // Pass 1: Execute Rust safe trash (uses `trash` crate + logs every item to activity.log)
                let rawResult = pathsJson.withCString { pPtr in
                    operation.withCString { opPtr in
                        self.takeRustString(cleaner_safe_trash_paths_json(pPtr, opPtr))
                    }
                }

                let rustRes = (try? self.decoder.decode(CleanResult.self, from: Data(rawResult.utf8)))
                    ?? CleanResult(successCount: 0, freedBytes: 0, failedPaths: paths)

                var successCount = rustRes.successCount
                let freedBytes = rustRes.freedBytes
                var finalFailedPaths: [String] = []

                // Pass 2: If Rust failed on root-owned system paths outside $HOME (e.g. /Applications/*.app),
                // prompt macOS Admin Auth once to move safely to ~/.Trash. Skip ~/Library paths (TCC requires Full Disk Access, not root).
                let homePrefix = FileManager.default.homeDirectoryForCurrentUser.path + "/"
                let pendingAdminPaths = rustRes.failedPaths.filter {
                    !$0.hasPrefix(homePrefix) && FileManager.default.fileExists(atPath: $0)
                }
                let nonAdminFailedPaths = rustRes.failedPaths.filter { $0.hasPrefix(homePrefix) }
                finalFailedPaths.append(contentsOf: nonAdminFailedPaths)
                if !pendingAdminPaths.isEmpty {
                    let trashDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash").path
                    let timestamp = Int(Date().timeIntervalSince1970)

                    var shellCommands: [String] = []
                    for (idx, path) in pendingAdminPaths.enumerated() {
                        let baseName = URL(fileURLWithPath: path).lastPathComponent
                        let destBase = (trashDir as NSString).appendingPathComponent(baseName)
                        let destPath = FileManager.default.fileExists(atPath: destBase)
                            ? (trashDir as NSString).appendingPathComponent("\(timestamp)_\(idx)_\(baseName)")
                            : destBase
                        shellCommands.append("mv -f \(self.shellQuote(path)) \(self.shellQuote(destPath))")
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

                    for path in pendingAdminPaths {
                        if !FileManager.default.fileExists(atPath: path) {
                            successCount += 1
                            self.logDeletion(operation: "\(operation) [Admin]", path: path, sizeBytes: 0, success: true, error: nil)
                        } else {
                            finalFailedPaths.append(path)
                            self.logDeletion(operation: operation, path: path, sizeBytes: 0, success: false, error: osaErrorText)
                        }
                    }
                }

                continuation.resume(returning: CleanResult(
                    successCount: successCount,
                    freedBytes: freedBytes,
                    failedPaths: finalFailedPaths
                ))
            }
        }
    }

    private func shellQuote(_ str: String) -> String {
        "'" + str.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    // MARK: - Activity Logging (Rust Core)

    /// Primary activity log file path from Rust `cleaner_core::get_log_file_path`
    public var logFileURL: URL {
        let path = takeRustString(cleaner_get_log_file_path())
        return URL(fileURLWithPath: path)
    }

    public func logDeletion(operation: String, path: String, sizeBytes: UInt64, success: Bool, error: String?) {
        operation.withCString { opPtr in
            path.withCString { pathPtr in
                (error ?? "").withCString { errPtr in
                    cleaner_log_deletion(opPtr, pathPtr, sizeBytes, success, errPtr)
                }
            }
        }
    }

    public func logActivity(level: String, message: String) {
        level.withCString { lvlPtr in
            message.withCString { msgPtr in
                cleaner_log_activity(lvlPtr, msgPtr)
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

    // MARK: - Memory & Process Management (Rust Core + AppKit Metadata)

    private struct RustProcessInfo: Decodable {
        let pid: Int32
        let name: String
        let command: String
        let memory_bytes: UInt64
        let cpu_percent: Double
        let is_protected: Bool
    }

    private struct RustMemoryFreeResult: Decodable {
        let before_available_bytes: UInt64
        let after_available_bytes: UInt64
        let freed_bytes: UInt64
        let closed_pids: [Int32]
    }

    /// Read live macOS physical & virtual memory statistics via Rust `cleaner_core::get_memory_stats`
    public func getMemoryStats() -> MemoryStats {
        let json = takeRustString(cleaner_get_memory_stats_json())
        if let stats = try? decoder.decode(MemoryStats.self, from: Data(json.utf8)) {
            return stats
        }
        let total = ProcessInfo.processInfo.physicalMemory
        return MemoryStats(
            totalBytes: total,
            usedBytes: 0,
            availableBytes: total,
            activeBytes: 0,
            wiredBytes: 0,
            compressedBytes: 0,
            inactiveBytes: 0
        )
    }

    /// Fetch top memory-consuming processes via Rust `cleaner_core::get_top_memory_processes`,
    /// enriched with NSWorkspace app icons/names on MainActor
    public func getTopMemoryProcesses(limit: Int = 25) async -> [RunningProcessInfo] {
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
                let json = self.takeRustString(cleaner_get_top_memory_processes_json(UInt32(limit)))
                let rustProcs = (try? self.decoder.decode([RustProcessInfo].self, from: Data(json.utf8))) ?? []

                let mapped = rustProcs.map { p -> RunningProcessInfo in
                    let meta = appMetadata[p.pid]
                    return RunningProcessInfo(
                        pid: p.pid,
                        name: meta?.name ?? p.name,
                        bundlePath: meta?.bundlePath,
                        memoryBytes: p.memory_bytes,
                        cpuPercent: p.cpu_percent,
                        isUserApp: (meta?.isRegular == true) || p.command.contains(".app/"),
                        isProtected: p.is_protected
                    )
                }
                continuation.resume(returning: mapped)
            }
        }
    }

    /// Free up RAM and optionally close selected heavy processes via Rust `cleaner_core::free_up_memory`
    public func freeUpMemory(processesToClose: [RunningProcessInfo] = []) async -> MemoryFreeResult {
        // Gracefully ask GUI apps to terminate via AppKit first
        let pids = processesToClose.filter { !$0.isProtected }.map { $0.pid }
        if !pids.isEmpty {
            await MainActor.run {
                for pid in pids {
                    if let app = NSRunningApplication(processIdentifier: pid) {
                        app.terminate()
                    }
                }
            }
        }

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let pidsJson = (try? String(data: self.encoder.encode(pids), encoding: .utf8)) ?? "[]"
                let raw = pidsJson.withCString { ptr in
                    self.takeRustString(cleaner_free_up_memory_json(ptr))
                }
                if let rustRes = try? self.decoder.decode(RustMemoryFreeResult.self, from: Data(raw.utf8)) {
                    continuation.resume(returning: MemoryFreeResult(
                        beforeAvailableBytes: rustRes.before_available_bytes,
                        afterAvailableBytes: rustRes.after_available_bytes,
                        freedBytes: rustRes.freed_bytes,
                        closedProcessesCount: rustRes.closed_pids.count
                    ))
                } else {
                    let current = self.getMemoryStats()
                    continuation.resume(returning: MemoryFreeResult(
                        beforeAvailableBytes: current.availableBytes,
                        afterAvailableBytes: current.availableBytes,
                        freedBytes: 0,
                        closedProcessesCount: 0
                    ))
                }
            }
        }
    }

    // MARK: - Auto Startup (Launch at Login via SMAppService / LaunchAgent)

    private var launchAgentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/com.brushcleaner.mac.plist")
    }

    private var isRunningAsAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension.lowercased() == "app" && Bundle.main.bundleIdentifier != nil
    }

    public func getLaunchAtLoginStatus() -> (enabled: Bool, detail: String) {
        if isRunningAsAppBundle, SMAppService.mainApp.status == .enabled {
            return (true, "Active via macOS Login Items (SMAppService)")
        }
        if FileManager.default.fileExists(atPath: launchAgentURL.path) {
            return (true, "Active via LaunchAgent (\(launchAgentURL.path))")
        }
        return (false, "Disabled")
    }

    public func setLaunchAtLogin(_ enabled: Bool) -> (enabled: Bool, detail: String) {
        let fm = FileManager.default

        if enabled {
            if isRunningAsAppBundle {
                do {
                    try SMAppService.mainApp.register()
                    logActivity(level: "SETTINGS", message: "Auto Startup enabled via SMAppService")
                    return (true, "Active via macOS Login Items (SMAppService)")
                } catch {
                    logActivity(level: "SETTINGS", message: "SMAppService register fallback to LaunchAgent: \(error.localizedDescription)")
                }
            }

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

    // MARK: - Optional CLI (`brush-cleaner`) PATH Installer

    public struct CliStatus: Sendable {
        public let isInstalled: Bool
        public let isHomebrewManaged: Bool
        public let installedPath: String?
        public let bundledSourcePath: String?
    }

    private let usrLocalCliPath = "/usr/local/bin/brush-cleaner"
    private let homebrewCliPath = "/opt/homebrew/bin/brush-cleaner"

    /// Locate the bundled `brush-cleaner` binary inside the .app bundle (or local build output in dev mode)
    public func resolveBundledCliPath() -> String? {
        let fm = FileManager.default
        var candidates: [String] = []

        if let execDir = Bundle.main.executableURL?.deletingLastPathComponent().path {
            candidates.append((execDir as NSString).appendingPathComponent("brush-cleaner"))
        }
        candidates.append("/Applications/BrushCleanerMac.app/Contents/MacOS/brush-cleaner")
        candidates.append("dist/brush-cleaner")
        candidates.append("target/release/brush-cleaner")
        candidates.append("target/debug/brush-cleaner")
        candidates.append("../../dist/brush-cleaner")
        candidates.append("../../target/release/brush-cleaner")
        candidates.append("../../target/debug/brush-cleaner")

        for candidate in candidates {
            let absPath = URL(fileURLWithPath: candidate).standardizedFileURL.path
            if fm.isExecutableFile(atPath: absPath) {
                return absPath
            }
        }
        return nil
    }

    public func getCliStatus() -> CliStatus {
        let fm = FileManager.default
        let bundled = resolveBundledCliPath()

        if fm.isExecutableFile(atPath: usrLocalCliPath) {
            return CliStatus(
                isInstalled: true,
                isHomebrewManaged: false,
                installedPath: usrLocalCliPath,
                bundledSourcePath: bundled
            )
        }
        if fm.isExecutableFile(atPath: homebrewCliPath) {
            return CliStatus(
                isInstalled: true,
                isHomebrewManaged: true,
                installedPath: homebrewCliPath,
                bundledSourcePath: bundled
            )
        }
        return CliStatus(
            isInstalled: false,
            isHomebrewManaged: false,
            installedPath: nil,
            bundledSourcePath: bundled
        )
    }

    /// Symlink the bundled `brush-cleaner` binary to `/usr/local/bin/brush-cleaner` (with macOS Admin Auth fallback)
    public func installCliInPath() -> (success: Bool, message: String) {
        guard let sourcePath = resolveBundledCliPath() else {
            return (false, "Bundled brush-cleaner binary not found")
        }

        let fm = FileManager.default
        let binDir = "/usr/local/bin"

        // Pass 1: Attempt direct user-level symlink if /usr/local/bin is writable
        do {
            if !fm.fileExists(atPath: binDir) {
                try fm.createDirectory(atPath: binDir, withIntermediateDirectories: true)
            }
            if fm.fileExists(atPath: usrLocalCliPath) || (try? fm.destinationOfSymbolicLink(atPath: usrLocalCliPath)) != nil {
                try fm.removeItem(atPath: usrLocalCliPath)
            }
            try fm.createSymbolicLink(atPath: usrLocalCliPath, withDestinationPath: sourcePath)
            logActivity(level: "SETTINGS", message: "Installed CLI symlink: \(usrLocalCliPath) -> \(sourcePath)")
            return (true, usrLocalCliPath)
        } catch {
            // Pass 2: Prompt macOS Admin Auth via osascript
            let cmd = "mkdir -p /usr/local/bin && ln -sf \(shellQuote(sourcePath)) \(shellQuote(usrLocalCliPath))"
            let escaped = cmd
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")

            let osa = Process()
            osa.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            osa.arguments = ["-e", "do shell script \"\(escaped)\" with administrator privileges"]
            let errPipe = Pipe()
            osa.standardError = errPipe
            osa.standardOutput = FileHandle.nullDevice

            do {
                try osa.run()
                osa.waitUntilExit()
            } catch {
                logActivity(level: "ERROR", message: "CLI install osascript failed: \(error.localizedDescription)")
                return (false, error.localizedDescription)
            }

            if fm.isExecutableFile(atPath: usrLocalCliPath) {
                logActivity(level: "SETTINGS", message: "Installed CLI symlink [Admin]: \(usrLocalCliPath) -> \(sourcePath)")
                return (true, usrLocalCliPath)
            } else {
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                let errMsg = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Authorization cancelled"
                return (false, errMsg)
            }
        }
    }

    /// Remove `/usr/local/bin/brush-cleaner` symlink
    public func uninstallCliFromPath() -> (success: Bool, message: String) {
        let fm = FileManager.default
        guard fm.fileExists(atPath: usrLocalCliPath) || (try? fm.destinationOfSymbolicLink(atPath: usrLocalCliPath)) != nil else {
            return (true, "Already removed")
        }

        do {
            try fm.removeItem(atPath: usrLocalCliPath)
            logActivity(level: "SETTINGS", message: "Removed CLI symlink: \(usrLocalCliPath)")
            return (true, "Removed")
        } catch {
            let cmd = "rm -f \(shellQuote(usrLocalCliPath))"
            let escaped = cmd
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")

            let osa = Process()
            osa.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            osa.arguments = ["-e", "do shell script \"\(escaped)\" with administrator privileges"]
            osa.standardOutput = FileHandle.nullDevice
            osa.standardError = FileHandle.nullDevice
            try? osa.run()
            osa.waitUntilExit()

            if !fm.fileExists(atPath: usrLocalCliPath) {
                logActivity(level: "SETTINGS", message: "Removed CLI symlink [Admin]: \(usrLocalCliPath)")
                return (true, "Removed")
            }
            return (false, "Could not remove \(usrLocalCliPath)")
        }
    }
}
