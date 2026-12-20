import SwiftUI
import AppKit
import CoreText

// MARK: - Plus Jakarta Sans Font Loader & Typography Scale
public enum BrushFonts {
    private static var hasRegistered = false

    public static func registerAll() {
        guard !hasRegistered else { return }
        hasRegistered = true

        let fontNames = [
            "PlusJakartaSans-Regular",
            "PlusJakartaSans-Medium",
            "PlusJakartaSans-SemiBold",
            "PlusJakartaSans-Bold"
        ]

        var candidateDirs: [URL] = []
        if let mainRes = Bundle.main.resourceURL {
            candidateDirs.append(mainRes)
            candidateDirs.append(mainRes.appendingPathComponent("Fonts"))
        }
        // Safely probe SwiftPM's resource bundle without invoking Bundle.module,
        // which calls fatalError() when packaged into a standalone .app bundle.
        let spmBundleName = "BrushCleanerMac_BrushCleanerMac.bundle"
        for root in [Bundle.main.resourceURL, Bundle.main.bundleURL].compactMap({ $0 }) {
            if let spmBundle = Bundle(url: root.appendingPathComponent(spmBundleName)),
               let modURL = spmBundle.resourceURL {
                candidateDirs.append(modURL)
                candidateDirs.append(modURL.appendingPathComponent("Fonts"))
            }
        }
        let sourceFontsDir = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // Theme
            .deletingLastPathComponent() // Sources
            .appendingPathComponent("Resources/Fonts")
        candidateDirs.append(sourceFontsDir)

        for name in fontNames {
            for dir in candidateDirs {
                let fileURL = dir.appendingPathComponent("\(name).ttf")
                if FileManager.default.fileExists(atPath: fileURL.path) {
                    CTFontManagerRegisterFontsForURL(fileURL as CFURL, .process, nil)
                    break
                }
            }
        }
    }
}

public enum BrushFont {
    public static func regular(_ size: CGFloat) -> Font {
        .custom("PlusJakartaSans-Regular", size: size)
    }

    public static func medium(_ size: CGFloat) -> Font {
        .custom("PlusJakartaSans-Regular", size: size)
    }

    public static func semibold(_ size: CGFloat) -> Font {
        .custom("PlusJakartaSans-Medium", size: size)
    }

    public static func bold(_ size: CGFloat) -> Font {
        .custom("PlusJakartaSans-SemiBold", size: size)
    }

    public static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

// MARK: - Light Bento Design System (ACRU-Inspired)
public enum BrushTheme {
    // Canvas & Card Surfaces
    public static let canvasBg = Color(red: 0.957, green: 0.961, blue: 0.969)         // #F4F5F7
    public static let sidebarBg = Color.white                                        // #FFFFFF
    public static let cardBg = Color.white                                           // #FFFFFF
    public static let cardSurface = Color(red: 0.961, green: 0.965, blue: 0.973)     // #F5F6F8
    public static let cardSurfaceHover = Color(red: 0.933, green: 0.941, blue: 0.953)// #EEF0F3
    public static let cardBorder = Color(red: 0.910, green: 0.922, blue: 0.937)      // #E8EBF0
    public static let subtleDivider = Color.black.opacity(0.06)

    // Ink Hierarchy
    public static let inkPrimary = Color(red: 0.067, green: 0.075, blue: 0.094)      // #111318
    public static let inkSecondary = Color(red: 0.400, green: 0.439, blue: 0.522)    // #667085
    public static let inkMuted = Color(red: 0.596, green: 0.635, blue: 0.702)        // #98A2B3

    // Aliases for smooth compatibility across views
    public static let subtleText = inkSecondary
    public static let mutedText = inkMuted
    public static let bgTop = canvasBg
    public static let bgMid = canvasBg
    public static let bgBottom = canvasBg

    // Signature Accents (Fresh Lime, Lemon, Warm Amber, Crisp Charcoal)
    public static let lime = Color(red: 0.525, green: 0.808, blue: 0.149)            // #86CE26
    public static let limeBright = Color(red: 0.620, green: 0.878, blue: 0.255)      // #9EE041
    public static let limeDeep = Color(red: 0.369, green: 0.639, blue: 0.118)        // #5EA31E
    public static let lemon = Color(red: 0.918, green: 0.945, blue: 0.349)           // #EAF159
    public static let amber = Color(red: 0.961, green: 0.635, blue: 0.286)           // #F5A249
    public static let coral = Color(red: 0.937, green: 0.333, blue: 0.333)           // #EF5555
    public static let sky = Color(red: 0.145, green: 0.588, blue: 0.922)             // #2596EB
    public static let indigo = Color(red: 0.388, green: 0.400, blue: 0.945)          // #6366F1

    // Signature Gradients
    public static let smartCareGradient = LinearGradient(
        colors: [limeBright, limeDeep],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let memoryGradient = LinearGradient(
        colors: [Color(red: 0.56, green: 0.84, blue: 0.20), Color(red: 0.24, green: 0.72, blue: 0.42)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let junkGradient = LinearGradient(
        colors: [Color(red: 0.16, green: 0.62, blue: 0.94), Color(red: 0.26, green: 0.46, blue: 0.94)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let uninstallerGradient = LinearGradient(
        colors: [Color(red: 0.95, green: 0.38, blue: 0.38), Color(red: 0.96, green: 0.56, blue: 0.26)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let orphanedGradient = LinearGradient(
        colors: [Color(red: 0.97, green: 0.68, blue: 0.26), Color(red: 0.93, green: 0.46, blue: 0.26)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let trashGradient = LinearGradient(
        colors: [Color(red: 0.93, green: 0.32, blue: 0.42), Color(red: 0.82, green: 0.24, blue: 0.48)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let networkGradient = LinearGradient(
        colors: [Color(red: 0.18, green: 0.60, blue: 0.96), Color(red: 0.14, green: 0.76, blue: 0.68)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let settingsGradient = LinearGradient(
        colors: [Color(red: 0.22, green: 0.25, blue: 0.32), Color(red: 0.11, green: 0.13, blue: 0.18)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let successGradient = LinearGradient(
        colors: [limeBright, limeDeep],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Clean Light Canvas Background
public struct CosmicBackgroundView: View {
    public let accentColor: Color

    public init(accentColor: Color) {
        self.accentColor = accentColor
    }

    public var body: some View {
        BrushTheme.canvasBg
            .ignoresSafeArea()
    }
}

// MARK: - Bento Card Modifier (Crisp White Card + Subtle Border & Soft Shadow)
public struct GlassCardModifier: ViewModifier {
    public var cornerRadius: CGFloat
    public var padding: CGFloat

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(BrushTheme.cardBg)
                    .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(BrushTheme.cardBorder, lineWidth: 1)
            )
    }
}

public extension View {
    func glassCard(cornerRadius: CGFloat = 18, padding: CGFloat = 16) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, padding: padding))
    }

    func bentoCard(cornerRadius: CGFloat = 18, padding: CGFloat = 16) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}

// MARK: - Primary Pill Button (Crisp Dark #111318 when Enabled, Soft Gray when Disabled)
public struct GradientPillButtonStyle: ButtonStyle {
    public let gradient: LinearGradient
    public var glowColor: Color = BrushTheme.lime
    public var useAccentFill: Bool = false

    public init(gradient: LinearGradient = BrushTheme.smartCareGradient, glowColor: Color = BrushTheme.lime, useAccentFill: Bool = false) {
        self.gradient = gradient
        self.glowColor = glowColor
        self.useAccentFill = useAccentFill
    }

    public func makeBody(configuration: Configuration) -> some View {
        PrimaryPillButtonBody(
            configuration: configuration,
            gradient: gradient,
            glowColor: glowColor,
            useAccentFill: useAccentFill
        )
    }

    private struct PrimaryPillButtonBody: View {
        @Environment(\.isEnabled) private var isEnabled
        let configuration: Configuration
        let gradient: LinearGradient
        let glowColor: Color
        let useAccentFill: Bool

        var body: some View {
            configuration.label
                .font(BrushFont.semibold(13))
                .foregroundColor(isEnabled ? .white : BrushTheme.inkMuted)
                .padding(.horizontal, 18)
                .padding(.vertical, 9.5)
                .background(
                    Group {
                        if isEnabled {
                            if useAccentFill {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(gradient)
                                    .shadow(color: glowColor.opacity(configuration.isPressed ? 0.14 : 0.28), radius: configuration.isPressed ? 4 : 10, y: 3)
                            } else {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(BrushTheme.inkPrimary)
                                    .shadow(color: Color.black.opacity(configuration.isPressed ? 0.08 : 0.16), radius: configuration.isPressed ? 4 : 10, y: 3)
                            }
                        } else {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(Color(red: 0.898, green: 0.906, blue: 0.922))
                        }
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(isEnabled ? Color.black.opacity(0.06) : BrushTheme.cardBorder, lineWidth: 1)
                )
                .scaleEffect(isEnabled && configuration.isPressed ? 0.97 : 1.0)
                .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
                .animation(.easeInOut(duration: 0.2), value: isEnabled)
        }
    }
}

// MARK: - Secondary Clean Outline Button Style
public struct GlassButtonStyle: ButtonStyle {
    public func makeBody(configuration: Configuration) -> some View {
        SecondaryButtonBody(configuration: configuration)
    }

    private struct SecondaryButtonBody: View {
        @Environment(\.isEnabled) private var isEnabled
        let configuration: Configuration

        var body: some View {
            configuration.label
                .font(BrushFont.medium(12.5))
                .foregroundColor(isEnabled ? BrushTheme.inkPrimary : BrushTheme.inkMuted)
                .padding(.horizontal, 13)
                .padding(.vertical, 7.5)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isEnabled ? (configuration.isPressed ? BrushTheme.cardSurfaceHover : Color.white) : BrushTheme.cardSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(isEnabled ? BrushTheme.cardBorder : Color.black.opacity(0.05), lineWidth: 1)
                )
                .scaleEffect(isEnabled && configuration.isPressed ? 0.97 : 1.0)
                .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
                .animation(.easeInOut(duration: 0.18), value: isEnabled)
        }
    }
}

// MARK: - Safety Badge Pill (Light Tinted)
public struct SafetyBadgeView: View {
    public let level: SafetyLevel
    public var lang: ResolvedLanguage = .en

    private var fgColor: Color {
        switch level {
        case .safe: return BrushTheme.limeDeep
        case .review: return Color(red: 0.80, green: 0.45, blue: 0.08)
        case .caution: return Color(red: 0.82, green: 0.20, blue: 0.24)
        }
    }

    private var bgColor: Color {
        switch level {
        case .safe: return BrushTheme.lime.opacity(0.16)
        case .review: return BrushTheme.amber.opacity(0.18)
        case .caution: return BrushTheme.coral.opacity(0.14)
        }
    }

    public var body: some View {
        Text(L10n.Common.safetyLabel(level, lang))
            .font(BrushFont.semibold(10.5))
            .foregroundColor(fgColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(Capsule().fill(bgColor))
    }
}

// MARK: - Lucide Icon Squircle Badge
public struct LucideBadgeView: View {
    public let icon: LucideIconName
    public var tint: Color = BrushTheme.inkPrimary
    public var background: Color = BrushTheme.cardSurface
    public var size: CGFloat = 38

    public init(
        icon: LucideIconName,
        tint: Color = BrushTheme.inkPrimary,
        background: Color = BrushTheme.cardSurface,
        size: CGFloat = 38
    ) {
        self.icon = icon
        self.tint = tint
        self.background = background
        self.size = size
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(background)
                .frame(width: size, height: size)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                        .strokeBorder(BrushTheme.cardBorder, lineWidth: 1)
                )
            LucideIcon(icon, size: size * 0.48, strokeWidth: 1.8, color: tint)
        }
    }
}

// Backward-compatible wrapper mapping to crisp light rounded badge
public struct IconBadgeView: View {
    public let systemName: String
    public let gradient: LinearGradient
    public var size: CGFloat = 32

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(gradient)
                .frame(width: size, height: size)
            Image(systemName: systemName)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundColor(.white)
        }
    }
}

// MARK: - Signature ACRU Diagonal Hatched Lime Progress Bar
public struct HatchedProgressBar: View {
    public let progress: Double // 0...1
    public var tint: Color = BrushTheme.lime
    public var height: CGFloat = 18

    public init(progress: Double, tint: Color = BrushTheme.lime, height: CGFloat = 18) {
        self.progress = min(1.0, max(0.0, progress))
        self.tint = tint
        self.height = height
    }

    public var body: some View {
        GeometryReader { geo in
            let fillWidth = max(progress > 0 ? 12 : 0, geo.size.width * CGFloat(progress))
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(BrushTheme.cardSurface)

                if fillWidth > 0 {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(tint)
                        Canvas { context, size in
                            let spacing: CGFloat = 7
                            var x: CGFloat = -size.height
                            while x < size.width + size.height {
                                var line = Path()
                                line.move(to: CGPoint(x: x, y: size.height))
                                line.addLine(to: CGPoint(x: x + size.height, y: 0))
                                context.stroke(line, with: .color(Color.white.opacity(0.24)), lineWidth: 2)
                                x += spacing
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .frame(width: fillWidth)
                    .animation(.easeOut(duration: 0.45), value: progress)
                }
            }
        }
        .frame(height: height)
    }
}

// MARK: - Signature ACRU Segmented Semicircle Health Gauge
public struct SemicircleHealthGauge: View {
    public let score: Int // 0...100
    public let subtitle: String

    public init(score: Int, subtitle: String) {
        self.score = min(100, max(0, score))
        self.subtitle = subtitle
    }

    public var body: some View {
        ZStack {
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height * 0.86)
                let radius = min(size.width * 0.43, size.height * 0.72)
                let strokeW: CGFloat = 22
                let segments: [(start: Double, end: Double, color: Color)] = [
                    (180, 232, BrushTheme.lemon),
                    (238, 296, BrushTheme.limeBright),
                    (302, 360, BrushTheme.limeDeep)
                ]

                let activeEndAngle = 180.0 + (Double(score) / 100.0) * 180.0

                for seg in segments {
                    var bgArc = Path()
                    bgArc.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(seg.start),
                        endAngle: .degrees(seg.end),
                        clockwise: false
                    )
                    context.stroke(bgArc, with: .color(BrushTheme.cardSurface), style: StrokeStyle(lineWidth: strokeW, lineCap: .butt))

                    if activeEndAngle > seg.start {
                        let clampedEnd = min(seg.end, activeEndAngle)
                        var fgArc = Path()
                        fgArc.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(seg.start),
                            endAngle: .degrees(clampedEnd),
                            clockwise: false
                        )
                        context.stroke(fgArc, with: .color(seg.color), style: StrokeStyle(lineWidth: strokeW, lineCap: .butt))
                    }
                }
            }

            VStack(spacing: 2) {
                Spacer()
                Text("\(score)%")
                    .font(BrushFont.bold(24))
                    .foregroundColor(BrushTheme.inkPrimary)
                    .monospacedDigit()
                Text(subtitle)
                    .font(BrushFont.regular(11))
                    .foregroundColor(BrushTheme.inkSecondary)
                    .lineLimit(1)
            }
            .padding(.bottom, 10)
        }
    }
}

// MARK: - Monochrome Status Bar Brush Icon Mark (Matches Light Bento Design)
public struct StatusBarBrandIconView: View {
    public var size: CGFloat = 30
    public var iconColor: Color = BrushTheme.limeBright
    public var backgroundColor: Color = BrushTheme.inkPrimary

    private static let cachedTemplate: NSImage? = {
        if let named = NSImage(named: "StatusBarIcon") {
            named.isTemplate = true
            return named
        }
        if let resPath = Bundle.main.path(forResource: "StatusBarIcon@2x", ofType: "png"),
           let img = NSImage(contentsOfFile: resPath) {
            img.isTemplate = true
            return img
        }
        let repoStatusIcon = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // Theme
            .deletingLastPathComponent() // Sources
            .deletingLastPathComponent() // macos-swiftui
            .deletingLastPathComponent() // apps
            .deletingLastPathComponent() // repo root
            .appendingPathComponent("assets/StatusBarIcon@2x.png")
            .path
        let fallbacks = [
            "assets/StatusBarIcon@2x.png",
            "../../assets/StatusBarIcon@2x.png",
            repoStatusIcon
        ]
        for rel in fallbacks {
            if FileManager.default.fileExists(atPath: rel),
               let img = NSImage(contentsOfFile: rel) {
                img.isTemplate = true
                return img
            }
        }
        return nil
    }()

    public init(
        size: CGFloat = 30,
        iconColor: Color = BrushTheme.limeBright,
        backgroundColor: Color = BrushTheme.inkPrimary
    ) {
        self.size = size
        self.iconColor = iconColor
        self.backgroundColor = backgroundColor
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(backgroundColor)
                .frame(width: size, height: size)

            if let nsImage = Self.cachedTemplate {
                Image(nsImage: nsImage)
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .foregroundColor(iconColor)
                    .frame(width: size * 0.62, height: size * 0.62)
            } else {
                LucideIcon(.sparkles, size: size * 0.5, strokeWidth: 1.8, color: iconColor)
            }
        }
    }
}

// MARK: - Brand App Launcher Icon View (Cached)
public struct AppBrandIconView: View {
    public var size: CGFloat = 32

    private static let cachedIcon: NSImage? = {
        if let bundleIcon = Bundle.main.path(forResource: "AppIcon", ofType: "icns"),
           let img = NSImage(contentsOfFile: bundleIcon) {
            return img
        }
        let repoAssetsIcon = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // Theme
            .deletingLastPathComponent() // Sources
            .deletingLastPathComponent() // macos-swiftui
            .deletingLastPathComponent() // apps
            .deletingLastPathComponent() // repo root
            .appendingPathComponent("assets/AppIcon-1024.png")
            .path
        let fallbackPaths = [
            "assets/AppIcon-1024.png",
            "assets/AppIcon.icns",
            "../../assets/AppIcon-1024.png",
            "../../assets/AppIcon.icns",
            repoAssetsIcon
        ]
        for rel in fallbackPaths {
            if FileManager.default.fileExists(atPath: rel),
               let img = NSImage(contentsOfFile: rel) {
                return img
            }
        }
        return nil
    }()

    public init(size: CGFloat = 32) {
        self.size = size
    }

    public var body: some View {
        if let nsImage = Self.cachedIcon {
            Image(nsImage: nsImage)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: size, height: size)
        } else {
            LucideBadgeView(icon: .sparkles, tint: .white, background: BrushTheme.inkPrimary, size: size)
        }
    }
}

// MARK: - Subtle Optional Snowfall Ambient Effect (Adapted for Light Canvas)
public struct SnowfallView: View {
    private struct Snowflake {
        let xSeed: Double
        let yOffset: Double
        let speed: Double
        let radius: Double
        let driftAmp: Double
        let driftFreq: Double
        let opacity: Double
    }

    private static let sharedStartDate = Date()
    private let flakes: [Snowflake]

    public init(flakeCount: Int = 36) {
        var generated: [Snowflake] = []
        generated.reserveCapacity(flakeCount)
        for i in 0..<flakeCount {
            let s1 = Double((i * 73 + 17) % 1000) / 1000.0
            let s2 = Double((i * 197 + 43) % 1000) / 1000.0
            let s3 = Double((i * 313 + 89) % 1000) / 1000.0
            let s4 = Double((i * 461 + 11) % 1000) / 1000.0

            let depth = s3
            generated.append(Snowflake(
                xSeed: s1,
                yOffset: s2,
                speed: 7.0 + depth * 12.0,
                radius: 1.3 + depth * 2.2,
                driftAmp: 8.0 + s4 * 14.0,
                driftFreq: 0.22 + s4 * 0.32,
                opacity: 0.08 + depth * 0.14
            ))
        }
        self.flakes = generated
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let elapsed = timeline.date.timeIntervalSince(Self.sharedStartDate)

            Canvas { context, size in
                guard size.width > 0, size.height > 0 else { return }
                for flake in flakes {
                    let totalH = size.height + 24.0
                    let rawY = (flake.yOffset * totalH + elapsed * flake.speed).truncatingRemainder(dividingBy: totalH)
                    let y = rawY - 12.0
                    let drift = sin(elapsed * flake.driftFreq + flake.xSeed * 12.0) * flake.driftAmp
                    var x = (flake.xSeed * size.width + drift).truncatingRemainder(dividingBy: size.width)
                    if x < 0 { x += size.width }

                    let rect = CGRect(
                        x: x - flake.radius,
                        y: y - flake.radius,
                        width: flake.radius * 2,
                        height: flake.radius * 2
                    )
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color(BrushTheme.limeDeep.opacity(flake.opacity))
                    )
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}

// MARK: - Full-Window Clean Light Modal Loading Popup
public struct FullScreenLoadingOverlay: View {
    public let title: String
    public let message: String
    public let gradient: LinearGradient
    public var lucideIcon: LucideIconName = .sparkles
    public var lang: ResolvedLanguage = .en

    @State private var rotation: Double = 0

    public init(
        title: String,
        message: String,
        gradient: LinearGradient,
        lucideIcon: LucideIconName = .sparkles,
        lang: ResolvedLanguage = .en
    ) {
        self.title = title
        self.message = message
        self.gradient = gradient
        self.lucideIcon = lucideIcon
        self.lang = lang
    }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.28)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(BrushTheme.lime.opacity(0.14))
                        .frame(width: 68, height: 68)

                    Circle()
                        .stroke(BrushTheme.cardBorder, lineWidth: 4)
                        .frame(width: 60, height: 60)

                    Circle()
                        .trim(from: 0.0, to: 0.68)
                        .stroke(BrushTheme.smartCareGradient, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 60, height: 60)
                        .rotationEffect(.degrees(rotation))
                        .onAppear {
                            withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                                rotation = 360
                            }
                        }

                    LucideIcon(lucideIcon, size: 22, strokeWidth: 1.9, color: BrushTheme.inkPrimary)
                }

                VStack(spacing: 6) {
                    Text(title)
                        .font(BrushFont.bold(16.5))
                        .foregroundColor(BrushTheme.inkPrimary)

                    Text(message)
                        .font(BrushFont.medium(12.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 310)
                }

                Text(L10n.Common.pleaseWait(lang))
                    .font(BrushFont.regular(11))
                    .foregroundColor(BrushTheme.inkMuted)
            }
            .padding(.horizontal, 34)
            .padding(.vertical, 28)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.14), radius: 28, y: 12)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(BrushTheme.cardBorder, lineWidth: 1)
            )
        }
        .contentShape(Rectangle())
    }
}
