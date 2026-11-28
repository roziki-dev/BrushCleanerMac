import Foundation

public enum ResolvedLanguage: String, Sendable {
    case en
    case id
}

public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case indonesian = "id"
    case english = "en"
    case system = "system"

    public var id: String { rawValue }

    /// Resolves `.system` dynamically against macOS preferred languages; defaults to English.
    public var resolved: ResolvedLanguage {
        switch self {
        case .indonesian:
            return .id
        case .english:
            return .en
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            if preferred.hasPrefix("id") || preferred.hasPrefix("in") {
                return .id
            }
            return .en
        }
    }

    public func displayName(in lang: ResolvedLanguage) -> String {
        switch self {
        case .indonesian:
            return "Bahasa Indonesia"
        case .english:
            return "English"
        case .system:
            return lang == .id ? "Ikuti Bahasa Sistem" : "Follow System Language"
        }
    }
}
