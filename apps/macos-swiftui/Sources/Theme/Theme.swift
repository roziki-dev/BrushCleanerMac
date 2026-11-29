import SwiftUI
import AppKit

public enum BrushTheme {
    // Deep cosmic dark base tones inspired by CleanMyMac
    public static let bgTop = Color(red: 0.11, green: 0.08, blue: 0.21)      // #1C1436
    public static let bgMid = Color(red: 0.08, green: 0.07, blue: 0.15)      // #141226
    public static let bgBottom = Color(red: 0.06, green: 0.06, blue: 0.11)   // #0F0F1C
    public static let sidebarBg = Color(red: 0.09, green: 0.07, blue: 0.17)  // #17122B

    // Signature vibrant gradients
    public static let smartCareGradient = LinearGradient(
        colors: [Color(red: 0.93, green: 0.26, blue: 0.62), Color(red: 0.54, green: 0.24, blue: 0.96)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let junkGradient = LinearGradient(
        colors: [Color(red: 0.14, green: 0.78, blue: 0.88), Color(red: 0.22, green: 0.48, blue: 0.98)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let uninstallerGradient = LinearGradient(
        colors: [Color(red: 0.99, green: 0.36, blue: 0.45), Color(red: 0.96, green: 0.55, blue: 0.24)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let orphanedGradient = LinearGradient(
        colors: [Color(red: 0.98, green: 0.70, blue: 0.22), Color(red: 0.93, green: 0.39, blue: 0.31)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let successGradient = LinearGradient(
        colors: [Color(red: 0.16, green: 0.84, blue: 0.58), Color(red: 0.09, green: 0.67, blue: 0.75)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let memoryGradient = LinearGradient(
        colors: [Color(red: 0.14, green: 0.86, blue: 0.60), Color(red: 0.07, green: 0.62, blue: 0.84)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let settingsGradient = LinearGradient(
        colors: [Color(red: 0.56, green: 0.45, blue: 0.98), Color(red: 0.36, green: 0.32, blue: 0.82)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let cardSurface = Color.white.opacity(0.055)
    public static let cardSurfaceHover = Color.white.opacity(0.09)
    public static let cardBorder = Color.white.opacity(0.11)
    public static let subtleText = Color.white.opacity(0.62)
    public static let mutedText = Color.white.opacity(0.42)
}

// MARK: - Ambient Cosmic Background
public struct CosmicBackgroundView: View {
    public let accentColor: Color

    public init(accentColor: Color) {
        self.accentColor = accentColor
    }

    public var body: some View {
        ZStack {
            LinearGradient(
                colors: [BrushTheme.bgTop, BrushTheme.bgMid, BrushTheme.bgBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Soft radial ambient glow top-right
            RadialGradient(
                colors: [accentColor.opacity(0.24), accentColor.opacity(0.04), .clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 520
            )

            // Subtle secondary glow bottom-left
            RadialGradient(
                colors: [Color.purple.opacity(0.16), .clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Glass Card Modifier (Zero-lag GPU-friendly frosted glass)
public struct GlassCardModifier: ViewModifier {
    public var cornerRadius: CGFloat
    public var padding: CGFloat

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.085), Color.white.opacity(0.045)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(BrushTheme.cardBorder, lineWidth: 1)
            )
    }
}

public extension View {
    func glassCard(cornerRadius: CGFloat = 14, padding: CGFloat = 14) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}

// MARK: - Primary Gradient Pill Button
public struct GradientPillButtonStyle: ButtonStyle {
    public let gradient: LinearGradient
    public var glowColor: Color = .pink

    public init(gradient: LinearGradient, glowColor: Color = .pink) {
        self.gradient = gradient
        self.glowColor = glowColor
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 22)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(gradient)
                    .shadow(color: glowColor.opacity(configuration.isPressed ? 0.2 : 0.45), radius: configuration.isPressed ? 6 : 14, y: 4)
            )
            .overlay(
                Capsule()
                    .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Subtle Glass Button Style
public struct GlassButtonStyle: ButtonStyle {
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .medium, design: .rounded))
            .foregroundColor(.white.opacity(0.9))
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(Color.white.opacity(configuration.isPressed ? 0.14 : 0.08))
            )
            .overlay(
                Capsule()
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Safety Badge Pill
public struct SafetyBadgeView: View {
    public let level: SafetyLevel
    public var lang: ResolvedLanguage = .en

    private var color: Color {
        switch level {
        case .safe: return Color(red: 0.20, green: 0.85, blue: 0.58)
        case .review: return Color(red: 0.98, green: 0.72, blue: 0.24)
        case .caution: return Color(red: 0.98, green: 0.38, blue: 0.45)
        }
    }

    public var body: some View {
        Text(L10n.Common.safetyLabel(level, lang))
            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(color.opacity(0.15))
            )
            .overlay(
                Capsule()
                    .strokeBorder(color.opacity(0.32), lineWidth: 0.8)
            )
    }
}

// MARK: - Circular Gradient Icon Badge
public struct IconBadgeView: View {
    public let systemName: String
    public let gradient: LinearGradient
    public var size: CGFloat = 32

    public var body: some View {
        ZStack {
            Circle()
                .fill(gradient)
                .frame(width: size, height: size)
            Image(systemName: systemName)
                .font(.system(size: size * 0.46, weight: .semibold))
                .foregroundColor(.white)
        }
        .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
    }
}

// MARK: - Brand App Launcher Icon View (Cached)
public struct AppBrandIconView: View {
    public var size: CGFloat = 36

    private static let cachedIcon: NSImage? = {
        if let bundleIcon = Bundle.main.path(forResource: "AppIcon", ofType: "icns"),
           let img = NSImage(contentsOfFile: bundleIcon) {
            return img
        }
        let fallbackPaths = [
            "assets/AppIcon-1024.png",
            "assets/AppIcon.icns",
            "../../assets/AppIcon-1024.png",
            "../../assets/AppIcon.icns"
        ]
        for rel in fallbackPaths {
            if FileManager.default.fileExists(atPath: rel),
               let img = NSImage(contentsOfFile: rel) {
                return img
            }
        }
        return nil
    }()

    public init(size: CGFloat = 36) {
        self.size = size
    }

    public var body: some View {
        if let nsImage = Self.cachedIcon {
            Image(nsImage: nsImage)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: size, height: size)
                .shadow(color: Color.purple.opacity(0.35), radius: 6, y: 2)
        } else {
            IconBadgeView(
                systemName: "paintbrush.pointed.fill",
                gradient: BrushTheme.smartCareGradient,
                size: size
            )
        }
    }
}

// MARK: - GPU-Accelerated Snowfall Effect
public struct SnowfallView: View {
    private struct Snowflake {
        let xSeed: Double       // 0...1 normalized horizontal start
        let yOffset: Double     // 0...1 initial vertical phase
        let speed: Double       // points per second
        let radius: Double      // flake radius
        let driftAmp: Double    // horizontal sway amplitude
        let driftFreq: Double   // horizontal sway speed
        let opacity: Double
    }

    private static let sharedStartDate = Date()
    private let flakes: [Snowflake]

    public init(flakeCount: Int = 55) {
        var generated: [Snowflake] = []
        generated.reserveCapacity(flakeCount)
        for i in 0..<flakeCount {
            // Deterministic pseudo-random distribution for consistent smooth depth layers
            let s1 = Double((i * 73 + 17) % 1000) / 1000.0
            let s2 = Double((i * 197 + 43) % 1000) / 1000.0
            let s3 = Double((i * 313 + 89) % 1000) / 1000.0
            let s4 = Double((i * 461 + 11) % 1000) / 1000.0

            let depth = s3 // 0 = far, 1 = close
            generated.append(Snowflake(
                xSeed: s1,
                yOffset: s2,
                speed: 7.0 + depth * 14.0,
                radius: 1.2 + depth * 2.5,
                driftAmp: 8.0 + s4 * 16.0,
                driftFreq: 0.22 + s4 * 0.35,
                opacity: 0.18 + depth * 0.52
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
                        with: .color(Color.white.opacity(flake.opacity))
                    )
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}

// MARK: - Full-Window Blocking Loading Overlay
public struct FullScreenLoadingOverlay: View {
    public let title: String
    public let message: String
    public let gradient: LinearGradient
    public var iconName: String = "magnifyingglass"
    public var lang: ResolvedLanguage = .en

    @State private var rotation: Double = 0

    public init(
        title: String,
        message: String,
        gradient: LinearGradient,
        iconName: String = "magnifyingglass",
        lang: ResolvedLanguage = .en
    ) {
        self.title = title
        self.message = message
        self.gradient = gradient
        self.iconName = iconName
        self.lang = lang
    }

    public var body: some View {
        ZStack {
            // Dimmed full-window backdrop that blocks interaction until finished
            Color.black.opacity(0.62)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(gradient)
                        .frame(width: 68, height: 68)
                        .blur(radius: 22)
                        .opacity(0.55)

                    Circle()
                        .stroke(Color.white.opacity(0.12), lineWidth: 4.5)
                        .frame(width: 64, height: 64)

                    Circle()
                        .trim(from: 0.0, to: 0.68)
                        .stroke(gradient, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                        .frame(width: 64, height: 64)
                        .rotationEffect(.degrees(rotation))
                        .onAppear {
                            withAnimation(.linear(duration: 0.95).repeatForever(autoreverses: false)) {
                                rotation = 360
                            }
                        }

                    Image(systemName: iconName)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                }

                VStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text(message)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(BrushTheme.subtleText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 300)
                }

                Text(L10n.Common.pleaseWait(lang))
                    .font(.system(size: 11))
                    .foregroundColor(BrushTheme.mutedText)
            }
            .padding(.horizontal, 34)
            .padding(.vertical, 28)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(red: 0.11, green: 0.09, blue: 0.20).opacity(0.95))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.5), radius: 28, y: 12)
        }
        .contentShape(Rectangle())
    }
}
