import SwiftUI

public struct SidebarView: View {
    @ObservedObject var state: AppState

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Brand Header
            HStack(spacing: 11) {
                AppBrandIconView(size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text("BrushCleaner")
                        .font(.system(size: 15.5, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("\(L10n.Nav.optimizerSubtitle(state.lang)) • \(BrushAppInfo.displayVersion)")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(BrushTheme.mutedText)
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 34)

            // Navigation List
            VStack(spacing: 6) {
                ForEach(NavigationSection.allCases) { section in
                    SidebarNavItem(
                        section: section,
                        title: L10n.Nav.title(for: section, state.lang),
                        isSelected: state.selectedSection == section,
                        badgeText: badgeText(for: section)
                    ) {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            state.selectedSection = section
                        }
                    }
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            // Live Disk Storage Glass Widget
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "internaldrive.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(BrushTheme.junkGradient)
                    Text("Macintosh HD")
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))
                    Spacer()
                    Text("\(Int(state.diskUsedRatio * 100))%")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(BrushTheme.subtleText)
                        .monospacedDigit()
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.1))
                        Capsule()
                            .fill(BrushTheme.junkGradient)
                            .frame(width: max(8, geo.size.width * CGFloat(min(1.0, state.diskUsedRatio))))
                    }
                }
                .frame(height: 6)

                Text(L10n.Nav.availableStorage(ByteFormatter.format(state.diskAvailableBytes), state.lang))
                    .font(.system(size: 10.5))
                    .foregroundColor(BrushTheme.mutedText)
                    .monospacedDigit()
            }
            .glassCard(cornerRadius: 12, padding: 12)
            .padding(.horizontal, 12)

            // Quick Actions Footer
            HStack(spacing: 8) {
                Button {
                    Task { await state.scanAll() }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                        Text(L10n.Nav.rescan(state.lang))
                            .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .foregroundColor(.white.opacity(0.9))
                .disabled(state.isScanning || state.isCleaning)

                Button {
                    state.openActivityLog()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.text.fill")
                            .font(.system(size: 11))
                        Text(L10n.Nav.log(state.lang))
                            .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .foregroundColor(.white.opacity(0.9))
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 14)
        }
        .frame(width: 248)
        .background(
            BrushTheme.sidebarBg.opacity(0.92)
                .overlay(
                    Rectangle()
                        .fill(Color.white.opacity(0.07))
                        .frame(width: 1),
                    alignment: .trailing
                )
        )
    }

    private func badgeText(for section: NavigationSection) -> String? {
        switch section {
        case .smartCare:
            return nil
        case .memory:
            return "\(state.memoryStats.usedPercentage)%"
        case .junk:
            guard let total = state.junkSummary?.totalCombinedBytes, total > 0 else { return nil }
            return ByteFormatter.format(total)
        case .uninstaller:
            return state.installedApps.isEmpty ? nil : "\(state.installedApps.count)"
        case .orphaned:
            return state.orphanedItems.isEmpty ? nil : "\(state.orphanedItems.count)"
        case .settings:
            return nil
        }
    }
}

private struct SidebarNavItem: View {
    let section: NavigationSection
    let title: String
    let isSelected: Bool
    let badgeText: String?
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                IconBadgeView(
                    systemName: section.iconName,
                    gradient: section.gradient,
                    size: 28
                )

                Text(title)
                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium, design: .rounded))
                    .foregroundColor(isSelected ? .white : .white.opacity(0.78))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 4)

                if let badge = badgeText {
                    Text(badge)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.88))
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(isSelected ? 0.18 : 0.08))
                        )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(
                        isSelected
                            ? Color.white.opacity(0.13)
                            : (isHovering ? Color.white.opacity(0.06) : Color.clear)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(isSelected ? Color.white.opacity(0.16) : Color.clear, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
