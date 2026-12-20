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

public struct FailedCleanItem: Codable, Identifiable, Sendable {
    public var id: String { path }
    public let path: String
    public let reason: String

    public init(path: String, reason: String) {
        self.path = path
        self.reason = reason
    }
}

public struct CleanResult: Codable, Sendable {
    public let successCount: UInt64
    public let freedBytes: UInt64
    public let failedPaths: [String]
    public let failedItems: [FailedCleanItem]

    enum CodingKeys: String, CodingKey {
        case successCount = "success_count"
        case freedBytes = "freed_bytes"
        case failedPaths = "failed_paths"
        case failedItems = "failed_items"
    }

    public init(
        successCount: UInt64,
        freedBytes: UInt64,
        failedPaths: [String],
        failedItems: [FailedCleanItem] = []
    ) {
        self.successCount = successCount
        self.freedBytes = freedBytes
        self.failedPaths = failedPaths
        self.failedItems = failedItems
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.successCount = try container.decode(UInt64.self, forKey: .successCount)
        self.freedBytes = try container.decode(UInt64.self, forKey: .freedBytes)
        self.failedPaths = try container.decode([String].self, forKey: .failedPaths)
        self.failedItems = (try? container.decodeIfPresent([FailedCleanItem].self, forKey: .failedItems)) ?? []
    }

    public var formattedFreed: String {
        ByteFormatter.format(freedBytes)
    }
}

public struct JunkFailedEntry: Identifiable, Sendable {
    public var id: String { path }
    public let name: String
    public let path: String
    public let category: String
    public let sizeBytes: UInt64
    public let reason: String

    public init(name: String, path: String, category: String, sizeBytes: UInt64, reason: String) {
        self.name = name
        self.path = path
        self.category = category
        self.sizeBytes = sizeBytes
        self.reason = reason
    }

    public var formattedSize: String {
        ByteFormatter.format(sizeBytes)
    }
}

public struct JunkCleanFailureReport: Identifiable, Sendable {
    public let id = UUID()
    public let successCount: UInt64
    public let freedBytes: UInt64
    public let failedEntries: [JunkFailedEntry]

    public init(successCount: UInt64, freedBytes: UInt64, failedEntries: [JunkFailedEntry]) {
        self.successCount = successCount
        self.freedBytes = freedBytes
        self.failedEntries = failedEntries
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

public struct NetworkInfo: Sendable {
    public let isConnected: Bool
    public let interfaceName: String
    public let connectionType: String
    public let localIP: String?
    public let publicIP: String?
    public let ispName: String?
    public let ispLocation: String?
    public let gatewayIP: String?
    public let dnsServers: [String]
    public let pingMs: Double?
    public let pingTarget: String
    public let packetLossPercent: Double?
    public let refreshedAt: Date

    public static func dnsProviderLabel(for ip: String) -> String? {
        let trimmed = ip.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch trimmed {
        case "1.1.1.1", "1.0.0.1", "2606:4700:4700::1111", "2606:4700:4700::1001":
            return "Cloudflare"
        case "8.8.8.8", "8.8.4.4", "2001:4860:4860::8888", "2001:4860:4860::8844":
            return "Google DNS"
        case "9.9.9.9", "149.112.112.112", "2620:fe::fe", "2620:fe::9":
            return "Quad9"
        case "208.67.222.222", "208.67.220.220":
            return "OpenDNS"
        case "94.140.14.14", "94.140.15.15":
            return "AdGuard DNS"
        default:
            if trimmed.hasPrefix("192.168.")
                || trimmed.hasPrefix("10.")
                || trimmed.hasPrefix("fe80::")
                || trimmed.hasPrefix("fd")
                || trimmed == "127.0.0.1"
                || trimmed == "::1" {
                return "Router / Local"
            }
            return nil
        }
    }
}

public struct SpeedTestServer: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let provider: String
    public let region: String
    public let pingHost: String
    public let downloadURL: String?
    public let uploadURL: String?
    public let isAuto: Bool

    public static let auto = SpeedTestServer(
        id: "auto",
        name: "Auto (Nearest)",
        provider: "Apple NetworkQuality CDN",
        region: "Auto-select nearest edge",
        pingHost: "1.1.1.1",
        downloadURL: nil,
        uploadURL: nil,
        isAuto: true
    )

    public static let presets: [SpeedTestServer] = [
        .auto,
        SpeedTestServer(
            id: "cloudflare",
            name: "Cloudflare Global",
            provider: "Cloudflare Edge",
            region: "Anycast (Nearest)",
            pingHost: "1.1.1.1",
            downloadURL: "https://speed.cloudflare.com/__down?bytes=25000000",
            uploadURL: "https://speed.cloudflare.com/__up",
            isAuto: false
        ),
        SpeedTestServer(
            id: "vultr-sgp",
            name: "Singapore",
            provider: "Vultr SG",
            region: "Singapore (SG)",
            pingHost: "sgp-ping.vultr.com",
            downloadURL: "https://sgp-ping.vultr.com/vultr.com.100MB.bin",
            uploadURL: "https://sgp-ping.vultr.com/",
            isAuto: false
        ),
        SpeedTestServer(
            id: "vultr-tyo",
            name: "Tokyo",
            provider: "Vultr JP",
            region: "Tokyo, Japan (JP)",
            pingHost: "hnd-jp-ping.vultr.com",
            downloadURL: "https://hnd-jp-ping.vultr.com/vultr.com.100MB.bin",
            uploadURL: "https://hnd-jp-ping.vultr.com/",
            isAuto: false
        ),
        SpeedTestServer(
            id: "vultr-syd",
            name: "Sydney",
            provider: "Vultr AU",
            region: "Sydney, Australia (AU)",
            pingHost: "syd-au-ping.vultr.com",
            downloadURL: "https://syd-au-ping.vultr.com/vultr.com.100MB.bin",
            uploadURL: "https://syd-au-ping.vultr.com/",
            isAuto: false
        ),
        SpeedTestServer(
            id: "vultr-fra",
            name: "Frankfurt",
            provider: "Vultr DE",
            region: "Frankfurt, Germany (EU)",
            pingHost: "fra-de-ping.vultr.com",
            downloadURL: "https://fra-de-ping.vultr.com/vultr.com.100MB.bin",
            uploadURL: "https://fra-de-ping.vultr.com/",
            isAuto: false
        ),
        SpeedTestServer(
            id: "vultr-lax",
            name: "Los Angeles",
            provider: "Vultr US",
            region: "Los Angeles, USA (US)",
            pingHost: "lax-ca-us-ping.vultr.com",
            downloadURL: "https://lax-ca-us-ping.vultr.com/vultr.com.100MB.bin",
            uploadURL: "https://lax-ca-us-ping.vultr.com/",
            isAuto: false
        ),
    ]
}

public struct SpeedTestResult: Sendable {
    public let downloadMbps: Double
    public let uploadMbps: Double
    public let latencyMs: Double
    public let responsivenessRPM: Int
    public let providerName: String?
    public let testServer: String?
    public let interfaceName: String?
    public let measuredAt: Date

    public init(
        downloadMbps: Double,
        uploadMbps: Double,
        latencyMs: Double,
        responsivenessRPM: Int,
        providerName: String? = nil,
        testServer: String?,
        interfaceName: String?,
        measuredAt: Date
    ) {
        self.downloadMbps = downloadMbps
        self.uploadMbps = uploadMbps
        self.latencyMs = latencyMs
        self.responsivenessRPM = responsivenessRPM
        self.providerName = providerName
        self.testServer = testServer
        self.interfaceName = interfaceName
        self.measuredAt = measuredAt
    }

    public var formattedDownload: String {
        String(format: "%.1f Mbps", downloadMbps)
    }

    public var formattedUpload: String {
        String(format: "%.1f Mbps", uploadMbps)
    }

    public var formattedLatency: String {
        String(format: "%.1f ms", latencyMs)
    }

    public var testProviderName: String {
        if let providerName, !providerName.isEmpty {
            return providerName
        }
        guard let server = testServer?.lowercased(), !server.isEmpty else {
            return "Apple NetworkQuality CDN"
        }
        if server.contains("aaplimg.com") || server.contains("apple.com") {
            return "Apple NetworkQuality CDN"
        }
        if server.contains("cloudflare") {
            return "Cloudflare Edge"
        }
        return server
    }

    public var gamingRating: Int {
        if latencyMs <= 25 && downloadMbps >= 15 && uploadMbps >= 5 { return 5 }
        if latencyMs <= 50 && downloadMbps >= 10 && uploadMbps >= 3 { return 4 }
        if latencyMs <= 90 && downloadMbps >= 5 && uploadMbps >= 2 { return 3 }
        if latencyMs <= 150 && downloadMbps >= 2 { return 2 }
        return 1
    }

    public var browsingRating: Int {
        if downloadMbps >= 25 && latencyMs <= 60 { return 5 }
        if downloadMbps >= 10 && latencyMs <= 120 { return 4 }
        if downloadMbps >= 4 { return 3 }
        if downloadMbps >= 1.5 { return 2 }
        return 1
    }

    public var streamingRating: Int {
        if downloadMbps >= 50 { return 5 }
        if downloadMbps >= 25 { return 4 }
        if downloadMbps >= 10 { return 3 }
        if downloadMbps >= 4 { return 2 }
        return 1
    }

    public var videoCallRating: Int {
        if uploadMbps >= 15 && downloadMbps >= 20 && latencyMs <= 50 { return 5 }
        if uploadMbps >= 8 && downloadMbps >= 10 && latencyMs <= 90 { return 4 }
        if uploadMbps >= 3 && downloadMbps >= 5 && latencyMs <= 140 { return 3 }
        if uploadMbps >= 1.2 && downloadMbps >= 2 { return 2 }
        return 1
    }
}
