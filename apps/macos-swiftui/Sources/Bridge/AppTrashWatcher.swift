import Foundation
import AppKit

/// Lightweight kernel-level DispatchSource filesystem watcher for /Applications and ~/Applications.
/// Uses 0% CPU when idle and detects when a user drags an .app bundle to Trash via Finder.
public final class AppTrashWatcher: @unchecked Sendable {
    public static let shared = AppTrashWatcher()

    private let queue = DispatchQueue(label: "com.brushcleaner.trashwatcher", qos: .utility)
    private var sources: [DispatchSourceFileSystemObject] = []
    private var fileDescriptors: [Int32] = []
    private var appCache: [String: (name: String, bundleId: String)] = [:]
    private var isRunning = false
    private var onLeftoverDetected: ((AppLeftover) -> Void)?

    private init() {}

    public func start(onDetected: @escaping (AppLeftover) -> Void) {
        queue.async {
            self.onLeftoverDetected = onDetected
            guard !self.isRunning else { return }
            self.isRunning = true
            self.populateCache()

            let watchDirs = self.targetDirectories()
            for dir in watchDirs {
                self.watchDirectory(dir)
            }

            CleanerBridge.shared.logActivity(
                level: "WATCHER",
                message: "Background Trash Watcher started on \(watchDirs.joined(separator: ", "))"
            )
        }
    }

    public func stop() {
        queue.async {
            guard self.isRunning else { return }
            for source in self.sources {
                source.cancel()
            }
            self.sources.removeAll()
            self.fileDescriptors.removeAll()
            self.isRunning = false
            CleanerBridge.shared.logActivity(level: "WATCHER", message: "Background Trash Watcher stopped")
        }
    }

    private func targetDirectories() -> [String] {
        var dirs = ["/Applications"]
        let userApps = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications").path
        if FileManager.default.fileExists(atPath: userApps) {
            dirs.append(userApps)
        }
        return dirs
    }

    private func populateCache() {
        appCache.removeAll()
        for dir in targetDirectories() {
            for (path, info) in scanAppsInDirectory(dir) {
                appCache[path] = info
            }
        }
    }

    private func scanAppsInDirectory(_ dir: String) -> [String: (name: String, bundleId: String)] {
        var map: [String: (name: String, bundleId: String)] = [:]
        guard let entries = try? FileManager.default.contentsOfDirectory(atPath: dir) else { return map }

        for item in entries where item.hasSuffix(".app") {
            let fullPath = (dir as NSString).appendingPathComponent(item)
            let plistPath = (fullPath as NSString).appendingPathComponent("Contents/Info.plist")

            var bundleId = ""
            var name = item.replacingOccurrences(of: ".app", with: "")
            if let data = try? Data(contentsOf: URL(fileURLWithPath: plistPath)),
               let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] {
                bundleId = plist["CFBundleIdentifier"] as? String ?? ""
                if let displayName = plist["CFBundleDisplayName"] as? String {
                    name = displayName
                } else if let bName = plist["CFBundleName"] as? String {
                    name = bName
                }
            }
            map[fullPath] = (name: name, bundleId: bundleId)
        }
        return map
    }

    private func watchDirectory(_ dirPath: String) {
        let fd = open(dirPath, O_EVTONLY)
        guard fd >= 0 else { return }
        fileDescriptors.append(fd)

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .delete, .rename],
            queue: queue
        )

        source.setEventHandler { [weak self] in
            self?.handleDirectoryChange()
        }

        source.setCancelHandler {
            close(fd)
        }

        source.resume()
        sources.append(source)
    }

    private func handleDirectoryChange() {
        var currentApps: [String: (name: String, bundleId: String)] = [:]
        for dir in targetDirectories() {
            for (path, info) in scanAppsInDirectory(dir) {
                currentApps[path] = info
            }
        }

        // Find apps that were previously present and are now gone (moved to Trash / deleted)
        let removedPaths = Set(appCache.keys).subtracting(currentApps.keys)
        for removedPath in removedPaths {
            guard let info = appCache[removedPath] else { continue }
            // Skip Apple system apps
            if info.bundleId.lowercased().hasPrefix("com.apple.") { continue }

            CleanerBridge.shared.logActivity(
                level: "WATCHER",
                message: "Detected uninstalled app: \(info.name) (\(info.bundleId))"
            )

            Task {
                let leftover = await CleanerBridge.shared.findLeftovers(
                    bundleId: info.bundleId,
                    appName: info.name,
                    appPath: nil
                )
                if !leftover.items.isEmpty && leftover.totalBytes > 0 {
                    CleanerBridge.shared.logActivity(
                        level: "WATCHER",
                        message: "Found \(leftover.items.count) leftover(s) (\(leftover.formattedSize)) for \(info.name)"
                    )
                    self.onLeftoverDetected?(leftover)
                }
            }
        }

        appCache = currentApps
    }
}
