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

    /// Open macOS Trash directly in Finder without requiring extra permissions.
    public func openTrashInFinder() {
        let trashURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        NSWorkspace.shared.open(trashURL)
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
                    ?? CleanResult(
                        successCount: 0,
                        freedBytes: 0,
                        failedPaths: paths,
                        failedItems: paths.map { FailedCleanItem(path: $0, reason: "Failed to process trash operation") }
                    )

                var successCount = rustRes.successCount
                let freedBytes = rustRes.freedBytes
                var finalFailedPaths: [String] = []
                var finalFailedItems: [FailedCleanItem] = []

                let rustReasonByPath = Dictionary(
                    rustRes.failedItems.map { ($0.path, $0.reason) },
                    uniquingKeysWith: { first, _ in first }
                )

                // Pass 2: If Rust failed on root-owned system paths outside $HOME (e.g. /Applications/*.app),
                // prompt macOS Admin Auth once to move safely to ~/.Trash. Skip ~/Library paths (TCC requires Full Disk Access, not root).
                let homePrefix = FileManager.default.homeDirectoryForCurrentUser.path + "/"
                var pendingAdminPaths: [String] = []
                for failedPath in rustRes.failedPaths {
                    if !failedPath.hasPrefix(homePrefix) && FileManager.default.fileExists(atPath: failedPath) {
                        pendingAdminPaths.append(failedPath)
                    } else {
                        finalFailedPaths.append(failedPath)
                        finalFailedItems.append(FailedCleanItem(
                            path: failedPath,
                            reason: rustReasonByPath[failedPath] ?? "Permission denied or item is in use"
                        ))
                    }
                }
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
                            let reason = osaErrorText.isEmpty
                                ? (rustReasonByPath[path] ?? "Administrator authorization failed or cancelled")
                                : osaErrorText
                            finalFailedItems.append(FailedCleanItem(path: path, reason: reason))
                            self.logDeletion(operation: operation, path: path, sizeBytes: 0, success: false, error: reason)
                        }
                    }
                }

                continuation.resume(returning: CleanResult(
                    successCount: successCount,
                    freedBytes: freedBytes,
                    failedPaths: finalFailedPaths,
                    failedItems: finalFailedItems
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

    // MARK: - Network, DNS Inspection, Flush DNS & Speed Test

    private func runQuickShell(_ executable: String, _ arguments: [String]) -> (status: Int32, stdout: String, stderr: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = arguments
        let outPipe = Pipe()
        let errPipe = Pipe()
        proc.standardOutput = outPipe
        proc.standardError = errPipe
        do {
            try proc.run()
            proc.waitUntilExit()
        } catch {
            return (-1, "", error.localizedDescription)
        }
        let outStr = String(data: outPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let errStr = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return (proc.terminationStatus, outStr, errStr)
    }

    /// Inspect active network interface, local/public IP, ISP provider, gateway, active DNS servers, and ping latency.
    public func fetchNetworkInfo() async -> NetworkInfo {
        async let publicIPTask = fetchPublicIP()
        async let ispTask = fetchPublicISPInfo()
        async let localDetailsTask: (
            interfaceName: String,
            connectionType: String,
            localIP: String?,
            gatewayIP: String?,
            dnsServers: [String]
        ) = withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                // 1. Default route -> active interface & gateway
                let routeOut = self.runQuickShell("/sbin/route", ["-n", "get", "default"]).stdout
                var iface = ""
                var gateway: String? = nil
                for rawLine in routeOut.split(whereSeparator: \.isNewline) {
                    let line = rawLine.trimmingCharacters(in: .whitespaces)
                    if line.hasPrefix("interface:") {
                        iface = line.replacingOccurrences(of: "interface:", with: "").trimmingCharacters(in: .whitespaces)
                    } else if line.hasPrefix("gateway:") {
                        gateway = line.replacingOccurrences(of: "gateway:", with: "").trimmingCharacters(in: .whitespaces)
                    }
                }

                // 2. Active DNS servers from scutil --dns (resolver #1)
                let dnsOut = self.runQuickShell("/usr/sbin/scutil", ["--dns"]).stdout
                var dnsServers: [String] = []
                var inPrimaryResolver = false
                for rawLine in dnsOut.split(whereSeparator: \.isNewline) {
                    let line = rawLine.trimmingCharacters(in: .whitespaces)
                    if line.hasPrefix("resolver #1") && (line == "resolver #1" || line.hasPrefix("resolver #1 ")) {
                        inPrimaryResolver = true
                        continue
                    }
                    if inPrimaryResolver && line.hasPrefix("resolver #") {
                        break
                    }
                    if inPrimaryResolver && line.hasPrefix("nameserver[") {
                        if let colonIdx = line.firstIndex(of: ":") {
                            let ip = line[line.index(after: colonIdx)...].trimmingCharacters(in: .whitespaces)
                            if !ip.isEmpty && !dnsServers.contains(ip) {
                                dnsServers.append(ip)
                            }
                        }
                    } else if inPrimaryResolver && iface.isEmpty && line.hasPrefix("if_index") {
                        if let open = line.firstIndex(of: "("), let close = line.firstIndex(of: ")"), open < close {
                            iface = String(line[line.index(after: open)..<close])
                        }
                    }
                }

                // 3. Hardware port friendly name (e.g. Wi-Fi, Ethernet)
                var connType = iface.isEmpty ? "Offline" : iface
                if !iface.isEmpty {
                    let portsOut = self.runQuickShell("/usr/sbin/networksetup", ["-listallhardwareports"]).stdout
                    var currentPort: String? = nil
                    for rawLine in portsOut.split(whereSeparator: \.isNewline) {
                        let line = rawLine.trimmingCharacters(in: .whitespaces)
                        if line.hasPrefix("Hardware Port:") {
                            currentPort = line.replacingOccurrences(of: "Hardware Port:", with: "").trimmingCharacters(in: .whitespaces)
                        } else if line.hasPrefix("Device:") {
                            let dev = line.replacingOccurrences(of: "Device:", with: "").trimmingCharacters(in: .whitespaces)
                            if dev == iface, let port = currentPort {
                                connType = port
                                break
                            }
                        }
                    }
                }

                // 4. Local IPv4 address
                var localIP: String? = nil
                if !iface.isEmpty {
                    let ipRes = self.runQuickShell("/usr/sbin/ipconfig", ["getifaddr", iface])
                    let candidate = ipRes.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
                    if ipRes.status == 0 && !candidate.isEmpty {
                        localIP = candidate
                    }
                }

                continuation.resume(returning: (iface, connType, localIP, gateway, dnsServers))
            }
        }

        async let pingTask = measurePing(target: "1.1.1.1")

        let details = await localDetailsTask
        let ipv4Public = await publicIPTask
        let ispDetails = await ispTask
        let ping = await pingTask

        let finalPublicIP = ipv4Public ?? ispDetails.ip
        let connected = (details.localIP != nil) || (finalPublicIP != nil) || (ping.avgMs != nil)

        return NetworkInfo(
            isConnected: connected,
            interfaceName: details.interfaceName.isEmpty ? "—" : details.interfaceName,
            connectionType: details.connectionType,
            localIP: details.localIP,
            publicIP: finalPublicIP,
            ispName: ispDetails.isp,
            ispLocation: ispDetails.location,
            gatewayIP: details.gatewayIP,
            dnsServers: details.dnsServers,
            pingMs: ping.avgMs,
            pingTarget: ping.target,
            packetLossPercent: ping.packetLoss,
            refreshedAt: Date()
        )
    }

    private struct IpWhoIsResponse: Decodable {
        struct Connection: Decodable {
            let org: String?
            let isp: String?
        }
        let ip: String?
        let success: Bool?
        let city: String?
        let country: String?
        let connection: Connection?
    }

    private func fetchPublicISPInfo() async -> (ip: String?, isp: String?, location: String?) {
        guard let url = URL(string: "https://ipwho.is/") else { return (nil, nil, nil) }
        var req = URLRequest(url: url)
        req.timeoutInterval = 4.5
        req.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  let parsed = try? self.decoder.decode(IpWhoIsResponse.self, from: data),
                  parsed.success != false else {
                return (nil, nil, nil)
            }
            let org = parsed.connection?.org?.trimmingCharacters(in: .whitespacesAndNewlines)
            let isp = parsed.connection?.isp?.trimmingCharacters(in: .whitespacesAndNewlines)
            let provider = (org?.isEmpty == false) ? org : ((isp?.isEmpty == false) ? isp : nil)

            let locParts = [parsed.city, parsed.country]
                .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            let location = locParts.isEmpty ? nil : locParts.joined(separator: ", ")
            return (parsed.ip, provider, location)
        } catch {
            return (nil, nil, nil)
        }
    }

    /// Sample cumulative RX/TX bytes on the active network interface via Darwin `getifaddrs`.
    public func readInterfaceByteCounters(interfaceName: String) -> (rxBytes: UInt64, txBytes: UInt64)? {
        var ifaddrPtr: UnsafeMutablePointer<ifaddrs>? = nil
        guard getifaddrs(&ifaddrPtr) == 0, let firstAddr = ifaddrPtr else { return nil }
        defer { freeifaddrs(ifaddrPtr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let flags = Int32(current.pointee.ifa_flags)
            let isUp = (flags & IFF_UP) != 0
            if isUp,
               let namePtr = current.pointee.ifa_name,
               let addr = current.pointee.ifa_addr,
               addr.pointee.sa_family == UInt8(AF_LINK),
               let dataPtr = current.pointee.ifa_data {
                let name = String(cString: namePtr)
                if name == interfaceName {
                    let ifData = dataPtr.assumingMemoryBound(to: if_data.self).pointee
                    return (UInt64(ifData.ifi_ibytes), UInt64(ifData.ifi_obytes))
                }
            }
            ptr = current.pointee.ifa_next
        }
        return nil
    }

    private func fetchPublicIP() async -> String? {
        guard let url = URL(string: "https://api.ipify.org") else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 4.0
        req.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }
            let ip = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            return (ip?.isEmpty == false) ? ip : nil
        } catch {
            return nil
        }
    }

    private func measurePing(target: String) async -> (avgMs: Double?, packetLoss: Double?, target: String) {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let res = self.runQuickShell("/sbin/ping", ["-c", "3", "-t", "4", target])
                var avgMs: Double? = nil
                var lossPct: Double? = nil

                for rawLine in res.stdout.split(whereSeparator: \.isNewline) {
                    let line = String(rawLine)
                    if line.contains("packet loss") {
                        // e.g. "3 packets transmitted, 3 packets received, 0.0% packet loss"
                        if let pctIdx = line.firstIndex(of: "%") {
                            let prefix = line[..<pctIdx]
                            if let lastSpace = prefix.lastIndex(of: " ") {
                                let numStr = prefix[prefix.index(after: lastSpace)...]
                                lossPct = Double(numStr)
                            }
                        }
                    } else if line.contains("round-trip") || line.contains("min/avg/max") {
                        // e.g. "round-trip min/avg/max/stddev = 13.123/14.567/16.012/1.180 ms"
                        if let eqIdx = line.firstIndex(of: "=") {
                            let rhs = line[line.index(after: eqIdx)...].trimmingCharacters(in: .whitespaces)
                            let statsToken = rhs.split(separator: " ").first ?? ""
                            let parts = statsToken.split(separator: "/")
                            if parts.count >= 2, let avg = Double(parts[1]) {
                                avgMs = avg
                            }
                        }
                    }
                }

                continuation.resume(returning: (avgMs, lossPct, target))
            }
        }
    }

    /// Flush macOS DNS cache (`dscacheutil -flushcache` + `killall -HUP mDNSResponder`) with Admin Auth.
    public func flushDNSCache() async -> (success: Bool, message: String) {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let script = "do shell script \"/usr/bin/dscacheutil -flushcache; /usr/bin/killall -HUP mDNSResponder\" with administrator privileges"
                let res = self.runQuickShell("/usr/bin/osascript", ["-e", script])
                if res.status == 0 {
                    self.logActivity(level: "NETWORK", message: "Flushed macOS DNS cache (dscacheutil + mDNSResponder)")
                    continuation.resume(returning: (true, "DNS cache flushed"))
                } else {
                    let err = res.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                    let msg = err.isEmpty ? "Authorization cancelled or failed" : err
                    self.logActivity(level: "ERROR", message: "Flush DNS cache failed: \(msg)")
                    continuation.resume(returning: (false, msg))
                }
            }
        }
    }

    private struct NetworkQualityOutput: Decodable {
        let dl_throughput: Double?
        let ul_throughput: Double?
        let base_rtt: Double?
        let responsiveness: Double?
        let test_endpoint: String?
        let interface_name: String?
    }

    /// Run a dedicated ping latency check (5 ICMP packets to 1.1.1.1).
    public func runPingTest(target: String = "1.1.1.1") async -> (avgMs: Double?, packetLoss: Double?) {
        let res = await measurePing(target: target)
        return (res.avgMs, res.packetLoss)
    }

    public struct SpeedPhaseOutput: Sendable {
        public let mbps: Double?
        public let rttMs: Double?
        public let rpm: Int
        public let server: String?
        public let interfaceName: String?
        public let error: String?
    }

    /// Run a download-only (`-u`) or upload-only (`-d`) Apple `networkQuality` phase for `durationSeconds`.
    /// If `networkQuality` converges early, runs an additional slice until `durationSeconds` is reached.
    public func runSpeedTestPhase(isUpload: Bool, durationSeconds: Int = 10) async -> SpeedPhaseOutput {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let phaseStart = Date()
                let targetDuration = TimeInterval(max(1, durationSeconds))
                let directionFlag = isUpload ? "-d" : "-u"

                var samplesMbps: [Double] = []
                var bestRtt: Double? = nil
                var bestRpm: Int = 0
                var lastServer: String? = nil
                var lastIface: String? = nil
                var lastError: String? = nil

                while true {
                    let elapsed = Date().timeIntervalSince(phaseStart)
                    let remaining = targetDuration - elapsed
                    if remaining < 1.0 && !samplesMbps.isEmpty {
                        break
                    }
                    let sliceSec = max(2, Int(ceil(remaining)))
                    let res = self.runQuickShell("/usr/bin/networkQuality", ["-c", directionFlag, "-M", "\(sliceSec)"])

                    if res.status == 0,
                       let data = res.stdout.data(using: .utf8),
                       let parsed = try? self.decoder.decode(NetworkQualityOutput.self, from: data) {
                        let bps = isUpload ? parsed.ul_throughput : parsed.dl_throughput
                        if let bps, bps > 0 {
                            samplesMbps.append(bps / 1_000_000.0)
                        }
                        if let rtt = parsed.base_rtt, rtt > 0 {
                            bestRtt = bestRtt.map { min($0, rtt) } ?? rtt
                        }
                        if let rpm = parsed.responsiveness, rpm > 0 {
                            bestRpm = max(bestRpm, Int(rpm.rounded()))
                        }
                        if let srv = parsed.test_endpoint, !srv.isEmpty {
                            lastServer = srv
                        }
                        if let iface = parsed.interface_name, !iface.isEmpty {
                            lastIface = iface
                        }
                    } else {
                        let err = res.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                        lastError = err.isEmpty ? "Speed test failed. Check your internet connection." : err
                        break
                    }

                    if Date().timeIntervalSince(phaseStart) >= targetDuration - 0.8 {
                        break
                    }
                }

                guard !samplesMbps.isEmpty else {
                    let msg = lastError ?? "Speed test failed. Check your internet connection."
                    self.logActivity(level: "ERROR", message: "\(isUpload ? "Upload" : "Download") speed phase failed: \(msg)")
                    continuation.resume(returning: SpeedPhaseOutput(
                        mbps: nil,
                        rttMs: bestRtt,
                        rpm: bestRpm,
                        server: lastServer,
                        interfaceName: lastIface,
                        error: msg
                    ))
                    return
                }

                let avgMbps = samplesMbps.reduce(0, +) / Double(samplesMbps.count)
                continuation.resume(returning: SpeedPhaseOutput(
                    mbps: avgMbps,
                    rttMs: bestRtt,
                    rpm: bestRpm,
                    server: lastServer,
                    interfaceName: lastIface,
                    error: nil
                ))
            }
        }
    }

    /// Run a multi-stream HTTP download test against a specific regional server URL for `durationSeconds`.
    public func runHTTPDownloadPhase(urlString: String, durationSeconds: Int = 10) async -> SpeedPhaseOutput {
        guard let url = URL(string: urlString) else {
            return SpeedPhaseOutput(mbps: nil, rttMs: nil, rpm: 0, server: nil, interfaceName: nil, error: "Invalid download URL")
        }

        final class ByteCounter: @unchecked Sendable {
            private let lock = NSLock()
            private var bytes: UInt64 = 0
            private var lastErr: String? = nil

            func add(_ count: Int) {
                lock.lock()
                bytes += UInt64(max(0, count))
                lock.unlock()
            }

            func recordError(_ msg: String) {
                lock.lock()
                if lastErr == nil { lastErr = msg }
                lock.unlock()
            }

            func snapshot() -> (UInt64, String?) {
                lock.lock()
                defer { lock.unlock() }
                return (bytes, lastErr)
            }
        }

        final class StreamDelegate: NSObject, URLSessionDataDelegate, @unchecked Sendable {
            let counter: ByteCounter
            let url: URL
            let deadline: Date
            weak var session: URLSession?

            init(counter: ByteCounter, url: URL, deadline: Date) {
                self.counter = counter
                self.url = url
                self.deadline = deadline
            }

            func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
                counter.add(data.count)
                if Date() >= deadline {
                    dataTask.cancel()
                }
            }

            func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
                if let err = error as NSError?, err.code != NSURLErrorCancelled {
                    counter.recordError(err.localizedDescription)
                    return
                }
                // Restart stream immediately if we still have time remaining
                if Date() < deadline {
                    var req = URLRequest(url: url)
                    req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
                    session.dataTask(with: req).resume()
                }
            }
        }

        let start = Date()
        let duration = TimeInterval(max(2, durationSeconds))
        let deadline = start.addingTimeInterval(duration)
        let counter = ByteCounter()
        let delegate = StreamDelegate(counter: counter, url: url, deadline: deadline)

        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = duration + 3
        config.httpMaximumConnectionsPerHost = 4

        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        delegate.session = session

        for _ in 0..<4 {
            var req = URLRequest(url: url)
            req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            session.dataTask(with: req).resume()
        }

        try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
        session.invalidateAndCancel()

        let elapsed = max(0.5, Date().timeIntervalSince(start))
        let (totalBytes, lastErr) = counter.snapshot()

        guard totalBytes > 0 else {
            return SpeedPhaseOutput(
                mbps: nil,
                rttMs: nil,
                rpm: 0,
                server: url.host,
                interfaceName: nil,
                error: lastErr ?? "Download test failed on \(url.host ?? "server")"
            )
        }

        let mbps = (Double(totalBytes) * 8.0) / (elapsed * 1_000_000.0)
        return SpeedPhaseOutput(
            mbps: mbps,
            rttMs: nil,
            rpm: 0,
            server: url.host,
            interfaceName: nil,
            error: nil
        )
    }

    /// Run a multi-stream HTTP upload test against a specific regional server URL for `durationSeconds`.
    public func runHTTPUploadPhase(
        urlString: String,
        fallbackURLString: String = "https://speed.cloudflare.com/__up",
        durationSeconds: Int = 10
    ) async -> SpeedPhaseOutput {
        guard let primaryURL = URL(string: urlString) else {
            return SpeedPhaseOutput(mbps: nil, rttMs: nil, rpm: 0, server: nil, interfaceName: nil, error: "Invalid upload URL")
        }

        final class UploadCounter: @unchecked Sendable {
            private let lock = NSLock()
            private var bytes: UInt64 = 0
            private var lastErr: String? = nil

            func add(_ count: Int64) {
                lock.lock()
                bytes += UInt64(max(0, count))
                lock.unlock()
            }

            func recordError(_ msg: String) {
                lock.lock()
                if lastErr == nil { lastErr = msg }
                lock.unlock()
            }

            func snapshot() -> (UInt64, String?) {
                lock.lock()
                defer { lock.unlock() }
                return (bytes, lastErr)
            }
        }

        final class UploadDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
            let counter: UploadCounter
            let payload: Data
            let deadline: Date
            private let urlLock = NSLock()
            private var activeURL: URL
            private let fallbackURL: URL?

            init(counter: UploadCounter, primaryURL: URL, fallbackURL: URL?, payload: Data, deadline: Date) {
                self.counter = counter
                self.activeURL = primaryURL
                self.fallbackURL = fallbackURL
                self.payload = payload
                self.deadline = deadline
            }

            func currentURL() -> URL {
                urlLock.lock()
                defer { urlLock.unlock() }
                return activeURL
            }

            func switchToFallbackIfAvailable() {
                urlLock.lock()
                if let fb = fallbackURL, activeURL != fb {
                    activeURL = fb
                }
                urlLock.unlock()
            }

            func urlSession(
                _ session: URLSession,
                task: URLSessionTask,
                didSendBodyData bytesSent: Int64,
                totalBytesSent: Int64,
                totalBytesExpectedToSend: Int64
            ) {
                counter.add(bytesSent)
                if Date() >= deadline {
                    task.cancel()
                }
            }

            func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
                if let err = error as NSError?, err.code != NSURLErrorCancelled {
                    counter.recordError(err.localizedDescription)
                    switchToFallbackIfAvailable()
                } else if let http = task.response as? HTTPURLResponse, http.statusCode >= 400 {
                    switchToFallbackIfAvailable()
                }
                if Date() < deadline {
                    var req = URLRequest(url: currentURL())
                    req.httpMethod = "POST"
                    req.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
                    req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
                    session.uploadTask(with: req, from: payload).resume()
                }
            }
        }

        let start = Date()
        let duration = TimeInterval(max(2, durationSeconds))
        let deadline = start.addingTimeInterval(duration)
        let payload = Data(count: 2 * 1024 * 1024) // 2 MB chunk per upload request
        let counter = UploadCounter()
        let fallbackURL = URL(string: fallbackURLString)
        let delegate = UploadDelegate(
            counter: counter,
            primaryURL: primaryURL,
            fallbackURL: fallbackURL,
            payload: payload,
            deadline: deadline
        )

        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = duration + 3
        config.httpMaximumConnectionsPerHost = 4

        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)

        for _ in 0..<4 {
            var req = URLRequest(url: primaryURL)
            req.httpMethod = "POST"
            req.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            session.uploadTask(with: req, from: payload).resume()
        }

        try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
        session.invalidateAndCancel()

        let elapsed = max(0.5, Date().timeIntervalSince(start))
        let (totalBytes, lastErr) = counter.snapshot()

        guard totalBytes > 0 else {
            return SpeedPhaseOutput(
                mbps: nil,
                rttMs: nil,
                rpm: 0,
                server: primaryURL.host,
                interfaceName: nil,
                error: lastErr ?? "Upload test failed on \(primaryURL.host ?? "server")"
            )
        }

        let mbps = (Double(totalBytes) * 8.0) / (elapsed * 1_000_000.0)
        return SpeedPhaseOutput(
            mbps: mbps,
            rttMs: nil,
            rpm: 0,
            server: delegate.currentURL().host,
            interfaceName: nil,
            error: nil
        )
    }

    /// Run an internet speed test using macOS built-in `/usr/bin/networkQuality -c`.
    public func runSpeedTest(maxSeconds: Int = 8) async -> (result: SpeedTestResult?, error: String?) {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let res = self.runQuickShell("/usr/bin/networkQuality", ["-c", "-M", "\(maxSeconds)"])
                guard res.status == 0, let data = res.stdout.data(using: .utf8) else {
                    let err = res.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                    let msg = err.isEmpty ? "Speed test failed. Check your internet connection." : err
                    self.logActivity(level: "ERROR", message: "Speed test failed: \(msg)")
                    continuation.resume(returning: (nil, msg))
                    return
                }

                guard let parsed = try? self.decoder.decode(NetworkQualityOutput.self, from: data) else {
                    self.logActivity(level: "ERROR", message: "Speed test returned unreadable output")
                    continuation.resume(returning: (nil, "Could not parse speed test output"))
                    return
                }

                let dlMbps = max(0, (parsed.dl_throughput ?? 0) / 1_000_000.0)
                let ulMbps = max(0, (parsed.ul_throughput ?? 0) / 1_000_000.0)
                let rttMs = max(0, parsed.base_rtt ?? 0)
                let rpm = max(0, Int((parsed.responsiveness ?? 0).rounded()))

                let result = SpeedTestResult(
                    downloadMbps: dlMbps,
                    uploadMbps: ulMbps,
                    latencyMs: rttMs,
                    responsivenessRPM: rpm,
                    testServer: parsed.test_endpoint,
                    interfaceName: parsed.interface_name,
                    measuredAt: Date()
                )
                self.logActivity(
                    level: "NETWORK",
                    message: String(
                        format: "Speed test complete: Down %.1f Mbps, Up %.1f Mbps, Latency %.1f ms, %d RPM",
                        dlMbps, ulMbps, rttMs, rpm
                    )
                )
                continuation.resume(returning: (result, nil))
            }
        }
    }
}
