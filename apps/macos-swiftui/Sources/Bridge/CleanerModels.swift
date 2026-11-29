import Foundation

public enum SafetyLevel: String, Codable, Sendable {
    case safe = "Safe"
    case review = "Review"
    case caution = "Caution"
}

public struct LeftoverItem: Codable, Identifiable, Sendable {
    public var id: String { path }
    public let path: String
    public let sizeBytes: UInt64
    public let category: String

    enum CodingKeys: String, CodingKey {
        case path
        case sizeBytes = "size_bytes"
        case category
    }

    public var formattedSize: String {
        ByteFormatter.format(sizeBytes)
    }
}

public struct AppLeftover: Codable, Identifiable, Sendable {
    public var id: String {
        if let firstPath = items.first?.path, !firstPath.isEmpty {
            return firstPath
        }
        return bundleId.isEmpty ? appName : bundleId
    }
    public let appName: String
    public let bundleId: String
    public let iconPath: String?
    public let appPath: String?
    public let items: [LeftoverItem]
    public let totalBytes: UInt64
    public let safety: SafetyLevel

    enum CodingKeys: String, CodingKey {
        case appName = "app_name"
        case bundleId = "bundle_id"
        case iconPath = "icon_path"
        case appPath = "app_path"
        case items
        case totalBytes = "total_bytes"
        case safety
    }

    public var formattedSize: String {
        ByteFormatter.format(totalBytes)
    }
}

public struct AppBundleInfo: Codable, Identifiable, Sendable {
    public var id: String { bundleId.isEmpty ? appPath : bundleId }
    public let name: String
    public let bundleId: String
    public let version: String?
    public let iconPath: String?
    public let appPath: String
    public let isProtected: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case bundleId = "bundle_id"
        case version
        case iconPath = "icon_path"
        case appPath = "app_path"
        case isProtected = "is_protected"
    }
}

public struct JunkItem: Codable, Identifiable, Sendable {
    public var id: String { path }
    public let name: String
    public let path: String
    public let category: String
    public let sizeBytes: UInt64
    public let description: String
    public let safety: SafetyLevel

    enum CodingKeys: String, CodingKey {
        case name
        case path
        case category
        case sizeBytes = "size_bytes"
        case description
        case safety
    }

    public var formattedSize: String {
        ByteFormatter.format(sizeBytes)
    }
}

public struct JunkScanSummary: Codable, Sendable {
    public let systemJunk: [JunkItem]
    public let developerJunk: [JunkItem]
    public let totalSystemBytes: UInt64
    public let totalDevBytes: UInt64

    enum CodingKeys: String, CodingKey {
        case systemJunk = "system_junk"
        case developerJunk = "developer_junk"
        case totalSystemBytes = "total_system_bytes"
        case totalDevBytes = "total_dev_bytes"
    }

    public var totalCombinedBytes: UInt64 {
        totalSystemBytes + totalDevBytes
    }

    public var formattedTotal: String {
        ByteFormatter.format(totalCombinedBytes)
    }
}

public struct CleanResult: Codable, Sendable {
    public let successCount: UInt64
    public let freedBytes: UInt64
    public let failedPaths: [String]

    enum CodingKeys: String, CodingKey {
        case successCount = "success_count"
        case freedBytes = "freed_bytes"
        case failedPaths = "failed_paths"
    }

    public var formattedFreed: String {
        ByteFormatter.format(freedBytes)
    }
}

public enum ByteFormatter {
    private static let formatter: ByteCountFormatter = {
        let f = ByteCountFormatter()
        f.allowedUnits = [.useAll]
        f.countStyle = .file
        return f
    }()

    public static func format(_ bytes: UInt64) -> String {
        formatter.string(fromByteCount: Int64(bytes))
    }
}

public enum BrushAppInfo {
    public static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
            ?? devVersionFallback
    }

    public static var build: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "dev"
    }

    public static var displayVersion: String {
        "v\(version)"
    }

    public static var fullVersion: String {
        "v\(version) (Build \(build))"
    }

    #if DEBUG
    // Debug runs have no Info.plist; read the repo's VERSION file so the
    // displayed version stays in sync without a hardcoded literal here.
    private static var devVersionFallback: String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // Bridge
            .deletingLastPathComponent()  // Sources
            .deletingLastPathComponent()  // macos-swiftui
            .deletingLastPathComponent()  // apps
            .deletingLastPathComponent()  // repo root
            .appendingPathComponent("VERSION")
        return (try? String(contentsOf: url, encoding: .utf8))?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "dev"
    }
    #else
    private static var devVersionFallback: String { "dev" }
    #endif

    public static var architecture: String {
        #if arch(arm64)
        return "Apple Silicon (arm64)"
        #elseif arch(x86_64)
        return "Intel (x86_64)"
        #else
        return "macOS"
        #endif
    }

    public static var macOSVersion: String {
        ProcessInfo.processInfo.operatingSystemVersionString
    }
}

public struct MemoryStats: Codable, Sendable {
    public let totalBytes: UInt64
    public let usedBytes: UInt64
    public let availableBytes: UInt64
    public let activeBytes: UInt64
    public let wiredBytes: UInt64
    public let compressedBytes: UInt64
    public let inactiveBytes: UInt64

    enum CodingKeys: String, CodingKey {
        case totalBytes = "total_bytes"
        case usedBytes = "used_bytes"
        case availableBytes = "available_bytes"
        case activeBytes = "active_bytes"
        case wiredBytes = "wired_bytes"
        case compressedBytes = "compressed_bytes"
        case inactiveBytes = "inactive_bytes"
    }

    public var usedRatio: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, Double(usedBytes) / Double(totalBytes))
    }

    public var usedPercentage: Int {
        Int(usedRatio * 100.0)
    }

    public var formattedTotal: String { ByteFormatter.format(totalBytes) }
    public var formattedUsed: String { ByteFormatter.format(usedBytes) }
    public var formattedAvailable: String { ByteFormatter.format(availableBytes) }
    public var formattedActive: String { ByteFormatter.format(activeBytes) }
    public var formattedWired: String { ByteFormatter.format(wiredBytes) }
    public var formattedCompressed: String { ByteFormatter.format(compressedBytes) }
    public var formattedInactive: String { ByteFormatter.format(inactiveBytes) }
}

public struct RunningProcessInfo: Identifiable, Sendable {
    public var id: Int32 { pid }
    public let pid: Int32
    public let name: String
    public let bundlePath: String?
    public let memoryBytes: UInt64
    public let cpuPercent: Double
    public let isUserApp: Bool
    public let isProtected: Bool

    public var formattedMemory: String {
        ByteFormatter.format(memoryBytes)
    }
}

public struct MemoryFreeResult: Sendable {
    public let beforeAvailableBytes: UInt64
    public let afterAvailableBytes: UInt64
    public let freedBytes: UInt64
    public let closedProcessesCount: Int

    public var formattedFreed: String {
        ByteFormatter.format(freedBytes)
    }
}
