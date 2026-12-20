import SwiftUI

/// Authentic Lucide outline vector icons (24x24 viewBox, round cap & round join)
/// rendered natively in SwiftUI without external package dependencies.
public enum LucideIconName: String, Sendable {
    case layoutGrid
    case cpu
    case sparkles
    case package
    case folderSearch
    case trash2
    case globe
    case settings
    case search
    case refreshCw
    case fileText
    case bell
    case chevronRight
    case chevronsLeft
    case chevronsRight
    case chevronUpDown
    case check
    case checkCircle2
    case circle
    case alertTriangle
    case x
    case xCircle
    case copy
    case externalLink
    case folder
    case hardDrive
    case gauge
    case zap
    case arrowDownCircle
    case arrowUpCircle
    case clock
    case lock
    case shieldCheck
    case shieldAlert
    case terminal
    case hammer
    case smartphone
    case box
    case wrench
    case gamepad2
    case info
    case power
    case eye
    case snowflake
    case wifi
    case activity
    case server
    case monitor
    case appWindow
    case menu
    case layers
    case flame
    case arrowUpRight
    case video
    case star
}

public struct LucideIcon: View {
    public let name: LucideIconName
    public var size: CGFloat = 16
    public var strokeWidth: CGFloat = 1.45
    public var color: Color = BrushTheme.inkPrimary

    public init(
        _ name: LucideIconName,
        size: CGFloat = 16,
        strokeWidth: CGFloat = 1.45,
        color: Color = BrushTheme.inkPrimary
    ) {
        self.name = name
        self.size = size
        self.strokeWidth = strokeWidth
        self.color = color
    }

    private var refinedStrokeWidth: CGFloat {
        let base = max(1.15, min(1.5, strokeWidth * 0.72))
        return size <= 13 ? max(1.05, base * 0.88) : base
    }

    public var body: some View {
        LucideShape(name: name)
            .stroke(
                color,
                style: StrokeStyle(
                    lineWidth: refinedStrokeWidth,
                    lineCap: .round,
                    lineJoin: .round
                )
            )
            .frame(width: size, height: size)
    }
}

private struct LucideShape: Shape {
    let name: LucideIconName

    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24.0
        let sy = rect.height / 24.0
        var p = Path()

        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
            p.move(to: pt(x1, y1))
            p.addLine(to: pt(x2, y2))
        }
        func poly(_ pts: [(CGFloat, CGFloat)], close: Bool = false) {
            guard let first = pts.first else { return }
            p.move(to: pt(first.0, first.1))
            for pair in pts.dropFirst() {
                p.addLine(to: pt(pair.0, pair.1))
            }
            if close { p.closeSubpath() }
        }
        func roundedRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) {
            let rRect = CGRect(x: rect.minX + x * sx, y: rect.minY + y * sy, width: w * sx, height: h * sy)
            p.addRoundedRect(in: rRect, cornerSize: CGSize(width: r * sx, height: r * sy))
        }
        func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
            let cRect = CGRect(
                x: rect.minX + (cx - r) * sx,
                y: rect.minY + (cy - r) * sy,
                width: r * 2 * sx,
                height: r * 2 * sy
            )
            p.addEllipse(in: cRect)
        }

        switch name {
        case .layoutGrid:
            roundedRect(3, 3, 7, 7, 1.5)
            roundedRect(14, 3, 7, 7, 1.5)
            roundedRect(14, 14, 7, 7, 1.5)
            roundedRect(3, 14, 7, 7, 1.5)

        case .cpu:
            roundedRect(4, 4, 16, 16, 2)
            roundedRect(9, 9, 6, 6, 1)
            line(9, 1, 9, 4); line(15, 1, 15, 4)
            line(9, 20, 9, 23); line(15, 20, 15, 23)
            line(20, 9, 23, 9); line(20, 14, 23, 14)
            line(1, 9, 4, 9); line(1, 14, 4, 14)

        case .sparkles:
            p.move(to: pt(12, 3))
            p.addQuadCurve(to: pt(19, 10), control: pt(12.8, 9.2))
            p.addQuadCurve(to: pt(12, 17), control: pt(12.8, 10.8))
            p.addQuadCurve(to: pt(5, 10), control: pt(11.2, 10.8))
            p.addQuadCurve(to: pt(12, 3), control: pt(11.2, 9.2))
            line(19, 15, 19, 21)
            line(16, 18, 22, 18)
            line(5, 2, 5, 6)
            line(3, 4, 7, 4)

        case .package:
            poly([(12, 2.5), (20.5, 7.2), (20.5, 16.8), (12, 21.5), (3.5, 16.8), (3.5, 7.2)], close: true)
            poly([(3.5, 7.2), (12, 12), (20.5, 7.2)])
            line(12, 12, 12, 21.5)
            line(7.7, 4.9, 16.3, 9.6)

        case .folderSearch:
            poly([(4, 20), (4, 5), (9.5, 5), (11.5, 7.5), (20, 7.5), (20, 12)])
            line(4, 20, 11.5, 20)
            circle(17, 17, 3)
            line(19.3, 19.3, 21.5, 21.5)

        case .trash2:
            line(3, 6, 21, 6)
            poly([(8, 6), (8, 4), (16, 4), (16, 6)])
            poly([(19, 6), (18, 20), (6, 20), (5, 6)])
            line(10, 11, 10, 16)
            line(14, 11, 14, 16)

        case .globe:
            circle(12, 12, 9.5)
            line(2.5, 12, 21.5, 12)
            let oval = CGRect(x: rect.minX + 7.5 * sx, y: rect.minY + 2.5 * sy, width: 9 * sx, height: 19 * sy)
            p.addEllipse(in: oval)

        case .settings:
            circle(12, 12, 3)
            let outerR: CGFloat = 9.2
            let innerR: CGFloat = 7.0
            for i in 0..<8 {
                let a = CGFloat(i) * .pi / 4.0
                line(12 + cos(a) * innerR, 12 + sin(a) * innerR, 12 + cos(a) * outerR, 12 + sin(a) * outerR)
            }
            circle(12, 12, 6.8)

        case .search:
            circle(11, 11, 7.5)
            line(16.6, 16.6, 21, 21)

        case .refreshCw:
            p.addArc(center: pt(12, 12), radius: 8.2 * min(sx, sy), startAngle: .degrees(-60), endAngle: .degrees(240), clockwise: false)
            poly([(18, 4), (19.5, 8.5), (15, 8.5)])

        case .fileText:
            poly([(14, 2), (6, 2), (6, 22), (18, 22), (18, 6)], close: true)
            poly([(14, 2), (14, 6), (18, 6)])
            line(9, 13, 15, 13)
            line(9, 17, 15, 17)
            line(9, 9, 11, 9)

        case .bell:
            p.move(to: pt(6, 9))
            p.addQuadCurve(to: pt(18, 9), control: pt(12, 1.5))
            p.addLine(to: pt(19.5, 17))
            p.addLine(to: pt(4.5, 17))
            p.closeSubpath()
            p.move(to: pt(10, 20))
            p.addQuadCurve(to: pt(14, 20), control: pt(12, 22.2))

        case .chevronRight:
            poly([(9, 6), (15, 12), (9, 18)])

        case .chevronsLeft:
            poly([(11, 7), (6, 12), (11, 17)])
            poly([(17, 7), (12, 12), (17, 17)])

        case .chevronsRight:
            poly([(7, 7), (12, 12), (7, 17)])
            poly([(13, 7), (18, 12), (13, 17)])

        case .chevronUpDown:
            poly([(8, 9), (12, 5), (16, 9)])
            poly([(8, 15), (12, 19), (16, 15)])

        case .check:
            poly([(5, 12.5), (10, 17.5), (19, 7.5)])

        case .checkCircle2:
            circle(12, 12, 9.5)
            poly([(8.5, 12.2), (11, 14.8), (16, 9.5)])

        case .circle:
            circle(12, 12, 9.2)

        case .alertTriangle:
            poly([(12, 3), (21.5, 19.5), (2.5, 19.5)], close: true)
            line(12, 9.5, 12, 13.8)
            line(12, 16.8, 12, 17.0)

        case .x:
            line(6, 6, 18, 18)
            line(18, 6, 6, 18)

        case .xCircle:
            circle(12, 12, 9.5)
            line(9, 9, 15, 15)
            line(15, 9, 9, 15)

        case .copy:
            roundedRect(9, 9, 12, 12, 2)
            poly([(5, 15), (4, 15), (4, 4), (15, 4), (15, 5)])

        case .externalLink:
            poly([(15, 3), (21, 3), (21, 9)])
            line(10, 14, 21, 3)
            poly([(18, 13), (18, 19), (5, 19), (5, 6), (11, 6)])

        case .folder:
            poly([(3, 6), (3, 19), (21, 19), (21, 8), (12, 8), (10, 5), (3, 5)], close: true)

        case .hardDrive:
            roundedRect(2.5, 5, 19, 14, 2.5)
            line(2.5, 13.5, 21.5, 13.5)
            line(6, 16.5, 6.2, 16.5)
            line(9.5, 16.5, 9.7, 16.5)

        case .gauge:
            p.addArc(center: pt(12, 14), radius: 8.5 * min(sx, sy), startAngle: .degrees(160), endAngle: .degrees(20), clockwise: false)
            line(12, 14, 16.5, 9.5)
            circle(12, 14, 1.3)

        case .zap:
            poly([(13, 2), (4, 13.5), (12, 13.5), (11, 22), (20, 10.5), (12, 10.5)], close: true)

        case .arrowDownCircle:
            circle(12, 12, 9.5)
            line(12, 8, 12, 16)
            poly([(8.5, 12.5), (12, 16), (15.5, 12.5)])

        case .arrowUpCircle:
            circle(12, 12, 9.5)
            line(12, 16, 12, 8)
            poly([(8.5, 11.5), (12, 8), (15.5, 11.5)])

        case .clock:
            circle(12, 12, 9.5)
            poly([(12, 6.5), (12, 12), (16, 14)])

        case .lock:
            roundedRect(5, 11, 14, 10, 2)
            p.move(to: pt(8, 11))
            p.addLine(to: pt(8, 7.5))
            p.addQuadCurve(to: pt(16, 7.5), control: pt(12, 2.5))
            p.addLine(to: pt(16, 11))

        case .shieldCheck:
            poly([(12, 2.5), (20, 6), (19.5, 13.5), (12, 21.5), (4.5, 13.5), (4, 6)], close: true)
            poly([(9, 12), (11.2, 14.2), (15.5, 9.8)])

        case .shieldAlert:
            poly([(12, 2.5), (20, 6), (19.5, 13.5), (12, 21.5), (4.5, 13.5), (4, 6)], close: true)
            line(12, 8.5, 12, 13)
            line(12, 16, 12, 16.2)

        case .terminal:
            poly([(4, 17), (10, 11), (4, 5)])
            line(12, 19, 20, 19)

        case .hammer:
            poly([(14, 4), (20, 10), (17.5, 12.5), (11.5, 6.5)], close: true)
            line(13, 8, 4.5, 16.5)
            line(4.5, 16.5, 7.5, 19.5)
            line(7.5, 19.5, 15.5, 11.5)

        case .smartphone:
            roundedRect(6, 2.5, 12, 19, 2)
            line(12, 18, 12.1, 18)

        case .box:
            poly([(12, 2.5), (20, 7), (20, 17), (12, 21.5), (4, 17), (4, 7)], close: true)
            poly([(4, 7), (12, 11.5), (20, 7)])
            line(12, 11.5, 12, 21.5)

        case .wrench:
            p.move(to: pt(14.7, 6.3))
            p.addLine(to: pt(17.7, 9.3))
            p.addLine(to: pt(7.5, 19.5))
            p.addLine(to: pt(4.5, 16.5))
            p.closeSubpath()
            circle(16.5, 7.5, 4)

        case .gamepad2:
            roundedRect(2.5, 7, 19, 10, 4)
            line(7.5, 10, 7.5, 14)
            line(5.5, 12, 9.5, 12)
            line(15.5, 11, 15.6, 11)
            line(17.5, 13, 17.6, 13)

        case .info:
            circle(12, 12, 9.5)
            line(12, 16, 12, 11.5)
            line(12, 8, 12, 8.2)

        case .power:
            line(12, 2.5, 12, 12)
            p.addArc(center: pt(12, 12.5), radius: 7.5 * min(sx, sy), startAngle: .degrees(-50), endAngle: .degrees(230), clockwise: false)

        case .eye:
            p.move(to: pt(2.5, 12))
            p.addQuadCurve(to: pt(21.5, 12), control: pt(12, 3.5))
            p.addQuadCurve(to: pt(2.5, 12), control: pt(12, 20.5))
            circle(12, 12, 3)

        case .snowflake:
            line(12, 2.5, 12, 21.5)
            line(2.5, 12, 21.5, 12)
            line(5.5, 5.5, 18.5, 18.5)
            line(18.5, 5.5, 5.5, 18.5)

        case .wifi:
            p.addArc(center: pt(12, 18), radius: 11 * min(sx, sy), startAngle: .degrees(225), endAngle: .degrees(315), clockwise: false)
            p.addArc(center: pt(12, 18), radius: 7.2 * min(sx, sy), startAngle: .degrees(225), endAngle: .degrees(315), clockwise: false)
            p.addArc(center: pt(12, 18), radius: 3.6 * min(sx, sy), startAngle: .degrees(225), endAngle: .degrees(315), clockwise: false)
            circle(12, 19, 0.8)

        case .activity:
            poly([(2.5, 12), (6.5, 12), (9.5, 4.5), (14.5, 19.5), (17.5, 12), (21.5, 12)])

        case .server:
            roundedRect(3, 3, 18, 7.5, 2)
            roundedRect(3, 13.5, 18, 7.5, 2)
            line(7, 6.8, 7.2, 6.8)
            line(7, 17.2, 7.2, 17.2)

        case .monitor:
            roundedRect(2.5, 3.5, 19, 13, 2)
            line(8, 20.5, 16, 20.5)
            line(12, 16.5, 12, 20.5)

        case .appWindow:
            roundedRect(2.5, 4, 19, 16, 2)
            line(2.5, 9, 21.5, 9)
            line(6.5, 6.5, 6.7, 6.5)
            line(10, 6.5, 10.2, 6.5)

        case .menu:
            line(4, 6, 20, 6)
            line(4, 12, 20, 12)
            line(4, 18, 20, 18)

        case .layers:
            poly([(12, 2.5), (21, 7.5), (12, 12.5), (3, 7.5)], close: true)
            poly([(3, 12.5), (12, 17.5), (21, 12.5)])
            poly([(3, 17), (12, 21.5), (21, 17)])

        case .flame:
            p.move(to: pt(12, 2.5))
            p.addQuadCurve(to: pt(19, 13.5), control: pt(19.5, 7.5))
            p.addQuadCurve(to: pt(12, 21.5), control: pt(18.5, 21))
            p.addQuadCurve(to: pt(5, 13.5), control: pt(5.5, 21))
            p.addQuadCurve(to: pt(12, 2.5), control: pt(4.5, 8.5))

        case .arrowUpRight:
            line(7, 17, 17, 7)
            poly([(8, 7), (17, 7), (17, 16)])

        case .video:
            roundedRect(2, 6, 13.5, 12, 2)
            poly([(15.5, 10.5), (22, 7), (22, 17), (15.5, 13.5)], close: true)

        case .star:
            poly([
                (12, 2.5), (14.9, 8.4), (21.4, 9.3), (16.7, 13.9),
                (17.8, 20.4), (12, 17.3), (6.2, 20.4), (7.3, 13.9),
                (2.6, 9.3), (9.1, 8.4)
            ], close: true)
        }

        return p
    }
}
