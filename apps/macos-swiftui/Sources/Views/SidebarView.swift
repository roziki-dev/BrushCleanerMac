import SwiftUI

public struct SidebarView: View {
    @ObservedObject var state: AppState
    @State private var isCollapsed: Bool = false

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Brand Header (Status Bar Brush mark aligned with Light Bento design)
            HStack(alignment: .center, spacing: 10) {
                if isCollapsed {
                    StatusBarBrandIconView(size: 34)
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    HStack(alignment: .center, spacing: 9) {
                        StatusBarBrandIconView(size: 30)
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text("BRUSH")
                                .font(BrushFont.bold(16))
                                .tracking(0.4)
                                .foregroundColor(BrushTheme.inkPrimary)
                            Circle()
                                .fill(BrushTheme.lime)
                                .frame(width: 6, height: 6)
                                .offset(y: -1)
                        }
                    }
                    Spacer()
                    Text(BrushAppInfo.displayVersion)
                        .font(BrushFont.semibold(10))
                        .foregroundColor(BrushTheme.inkSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(BrushTheme.cardSurface))
                }
            }
            .padding(.horizontal, isCollapsed ? 12 : 16)
            .padding(.top, 36)
            .padding(.bottom, 4)

            // Primary Navigation List
            VStack(spacing: 3) {
                ForEach(NavigationSection.allCases) { section in
                    SidebarNavItem(
                        section: section,
                        title: L10n.Nav.title(for: section, state.lang),
                        isSelected: state.selectedSection == section,
                        isCollapsed: isCollapsed,
                        badgeText: badgeText(for: section)
                    ) {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            state.selectedSection = section
                        }
                    }
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            // Compact Storage Card (matching ACRU bottom sidebar card)
            if !isCollapsed {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(BrushTheme.inkPrimary)
                                .frame(width: 24, height: 24)
                            LucideIcon(.hardDrive, size: 12, strokeWidth: 2, color: .white)
                        }
                        Text("Macintosh HD")
                            .font(BrushFont.semibold(12.5))
                            .foregroundColor(BrushTheme.inkPrimary)
                        Spacer()
                        Text("\(Int(state.diskUsedRatio * 100))%")
                            .font(BrushFont.bold(11.5))
                            .foregroundColor(BrushTheme.inkPrimary)
                            .monospacedDigit()
                    }

                    HatchedProgressBar(progress: state.diskUsedRatio, tint: BrushTheme.lime, height: 10)

                    Text(L10n.Nav.availableStorage(ByteFormatter.format(state.diskAvailableBytes), state.lang))
                        .font(BrushFont.regular(11))
                        .foregroundColor(BrushTheme.inkSecondary)
                        .monospacedDigit()

                    Button {
                        Task { await state.scanAll() }
                    } label: {
                        HStack(spacing: 6) {
                            LucideIcon(.refreshCw, size: 12.5, strokeWidth: 2, color: .white)
                            Text(L10n.Nav.rescan(state.lang))
                                .font(BrushFont.semibold(12))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GradientPillButtonStyle())
                    .disabled(state.isScanning || state.isCleaning || state.isFlushingDNS)
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(BrushTheme.cardSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(BrushTheme.cardBorder, lineWidth: 1)
                )
                .padding(.horizontal, 12)
            }

            // Collapse Sidebar Footer (ACRU-style)
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isCollapsed.toggle()
                }
            } label: {
                HStack(spacing: 7) {
                    LucideIcon(
                        isCollapsed ? .chevronsRight : .chevronsLeft,
                        size: 14,
                        strokeWidth: 1.8,
                        color: BrushTheme.inkSecondary
                    )
                    if !isCollapsed {
                        Text(state.lang == .id ? "Ciutkan sidebar" : "Collapse sidebar")
                            .font(BrushFont.medium(12))
                            .foregroundColor(BrushTheme.inkSecondary)
                        Spacer()
                    }
                }
                .padding(.horizontal, isCollapsed ? 0 : 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: isCollapsed ? .center : .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 10)
            .padding(.bottom, 12)
        }
        .frame(width: isCollapsed ? 68 : 232)
        .background(
            BrushTheme.sidebarBg
                .overlay(
                    Rectangle()
                        .fill(BrushTheme.cardBorder)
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
        case .trash:
            return nil
        case .network:
            guard let ping = state.networkInfo?.pingMs else { return nil }
            return "\(Int(ping.rounded())) ms"
        case .settings:
            return nil
        }
    }
}

private struct SidebarNavItem: View {
    let section: NavigationSection
    let title: String
    let isSelected: Bool
    let isCollapsed: Bool
    let badgeText: String?
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if !isCollapsed {
                    Capsule()
                        .fill(isSelected ? BrushTheme.inkPrimary : Color.clear)
                        .frame(width: 3, height: 18)
                }

                LucideIcon(
                    section.lucideIcon,
                    size: 16.5,
                    strokeWidth: isSelected ? 2.0 : 1.75,
                    color: isSelected ? BrushTheme.inkPrimary : BrushTheme.inkSecondary
                )

                if !isCollapsed {
                    Text(title)
                        .font(isSelected ? BrushFont.semibold(13) : BrushFont.medium(13))
                        .foregroundColor(isSelected ? BrushTheme.inkPrimary : Color(red: 0.25, green: 0.29, blue: 0.36))
                        .lineLimit(1)
                        .truncationMode(.tail)

                    Spacer(minLength: 4)

                    if let badge = badgeText {
                        Text(badge)
                            .font(BrushFont.semibold(10))
                            .foregroundColor(isSelected ? .white : BrushTheme.inkPrimary)
                            .monospacedDigit()
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(
                                Capsule()
                                    .fill(isSelected ? BrushTheme.inkPrimary : BrushTheme.cardSurfaceHover)
                            )
                    }
                }
            }
            .padding(.leading, isCollapsed ? 0 : 6)
            .padding(.trailing, isCollapsed ? 0 : 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: isCollapsed ? .center : .leading)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(
                        isSelected
                            ? BrushTheme.cardSurface
                            : (isHovering ? BrushTheme.cardSurface.opacity(0.65) : Color.clear)
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(isCollapsed ? title : "")
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
