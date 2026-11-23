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
    public var id: String { bundleId.isEmpty ? appName : bundleId }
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

    enum CodingKeys: String, CodingKey {
        case name
        case bundleId = "bundle_id"
        case version
        case iconPath = "icon_path"
        case appPath = "app_path"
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
