import SwiftUI

public struct MainView: View {
    @ObservedObject var state: AppState

    private var isBusy: Bool {
        state.isScanning || state.isCleaning || state.isFreeingMemory || state.isFlushingDNS
    }

    private var busyTitle: String {
        if state.isFlushingDNS { return L10n.Network.flushingTitle(state.lang) }
        if state.isCleaning { return L10n.Common.cleaningTitle(state.lang) }
        if state.isFreeingMemory { return L10n.Common.optimizingMemoryTitle(state.lang) }
        return L10n.Common.scanningTitle(state.lang)
    }

    private var busyLucideIcon: LucideIconName {
        if state.isFlushingDNS { return .globe }
        if state.isCleaning { return .sparkles }
        if state.isFreeingMemory { return .cpu }
        return .search
    }

    private var busyGradient: LinearGradient {
        if state.isFlushingDNS { return BrushTheme.networkGradient }
        if state.isFreeingMemory { return BrushTheme.memoryGradient }
        return state.selectedSection.gradient
    }

    public var body: some View {
        ZStack {
            HStack(spacing: 0) {
                SidebarView(state: state)

                ZStack {
                    CosmicBackgroundView(accentColor: state.selectedSection.accentColor)

                    if state.snowEffectEnabled {
                        SnowfallView(flakeCount: 30)
                    }

                    VStack(spacing: 0) {
                        // Top Utility Bar
                        HStack(spacing: 10) {
                            Spacer()

                            // Top-right Icon Buttons
                            Button {
                                state.openActivityLog()
                            } label: {
                                LucideIcon(.fileText, size: 15, strokeWidth: 1.8, color: BrushTheme.inkPrimary)
                                    .frame(width: 34, height: 34)
                                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white))
                                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(BrushTheme.cardBorder, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .help(L10n.Common.activityLog(state.lang))

                            Button {
                                withAnimation(.easeInOut(duration: 0.16)) {
                                    state.selectedSection = .settings
                                }
                            } label: {
                                LucideIcon(.settings, size: 15, strokeWidth: 1.8, color: BrushTheme.inkPrimary)
                                    .frame(width: 34, height: 34)
                                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white))
                                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(BrushTheme.cardBorder, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .help(L10n.Settings.title(state.lang))

                            // FDA Status Chip
                            HStack(spacing: 6) {
                                LucideIcon(
                                    state.hasFullDiskAccess ? .shieldCheck : .shieldAlert,
                                    size: 14,
                                    strokeWidth: 1.9,
                                    color: state.hasFullDiskAccess ? BrushTheme.limeDeep : Color(red: 0.84, green: 0.45, blue: 0.08)
                                )
                                Text(state.hasFullDiskAccess ? L10n.Common.fullDiskAccessGranted(state.lang) : L10n.Common.fullDiskAccessMissing(state.lang))
                                    .font(BrushFont.semibold(11.5))
                                    .foregroundColor(BrushTheme.inkPrimary)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(BrushTheme.cardBorder, lineWidth: 1))

                            Button {
                                Task { await state.scanAll() }
                            } label: {
                                HStack(spacing: 6) {
                                    LucideIcon(.refreshCw, size: 13.5, strokeWidth: 2, color: BrushTheme.inkPrimary)
                                    Text(L10n.Nav.rescan(state.lang))
                                        .font(BrushFont.semibold(12))
                                }
                            }
                            .buttonStyle(GlassButtonStyle())
                            .disabled(isBusy)
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 16)
                        .padding(.bottom, 6)

                        FullDiskAccessBanner(state: state)

                        Group {
                            switch state.selectedSection {
                            case .smartCare:
                                SmartCareSection(state: state)
                            case .memory:
                                MemorySection(state: state)
                            case .junk:
                                JunkCleanerSection(state: state)
                            case .uninstaller:
                                AppUninstallerSection(state: state)
                            case .orphaned:
                                OrphanedSection(state: state)
                            case .trash:
                                TrashSection(state: state)
                            case .network:
                                NetworkSection(state: state)
                            case .settings:
                                SettingsSection(state: state)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // Bottom Clean Light Status Strip
                        HStack(spacing: 10) {
                            if isBusy || state.isRunningSpeedTest {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Circle()
                                    .fill(BrushTheme.lime)
                                    .frame(width: 7, height: 7)
                            }

                            Text(state.statusMessage)
                                .font(BrushFont.medium(11.5))
                                .foregroundColor(BrushTheme.inkSecondary)
                                .lineLimit(1)

                            Spacer()

                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    state.snowEffectEnabled.toggle()
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    LucideIcon(
                                        .snowflake,
                                        size: 12.5,
                                        strokeWidth: 1.8,
                                        color: state.snowEffectEnabled ? BrushTheme.limeDeep : BrushTheme.inkMuted
                                    )
                                    Text(state.snowEffectEnabled ? L10n.Common.snowOn(state.lang) : L10n.Common.snowOff(state.lang))
                                        .font(BrushFont.medium(11))
                                        .foregroundColor(state.snowEffectEnabled ? BrushTheme.inkPrimary : BrushTheme.inkMuted)
                                }
                            }
                            .buttonStyle(.plain)

                            Circle()
                                .fill(BrushTheme.cardBorder)
                                .frame(width: 3, height: 3)

                            Button {
                                state.openActivityLog()
                            } label: {
                                HStack(spacing: 5) {
                                    LucideIcon(.fileText, size: 12.5, strokeWidth: 1.8, color: BrushTheme.inkSecondary)
                                    Text(L10n.Common.activityLog(state.lang))
                                        .font(BrushFont.medium(11))
                                        .foregroundColor(BrushTheme.inkSecondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.92))
                        .overlay(
                            Rectangle()
                                .fill(BrushTheme.cardBorder)
                                .frame(height: 1),
                            alignment: .top
                        )
                    }
                }
            }

            if isBusy {
                FullScreenLoadingOverlay(
                    title: busyTitle,
                    message: state.statusMessage,
                    gradient: busyGradient,
                    lucideIcon: busyLucideIcon,
                    lang: state.lang
                )
                .zIndex(100)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isBusy)
        .frame(minWidth: 1020, minHeight: 660)
        .preferredColorScheme(.light)
    }
}
