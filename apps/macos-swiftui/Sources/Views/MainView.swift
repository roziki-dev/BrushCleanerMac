import SwiftUI

public struct MainView: View {
    @ObservedObject var state: AppState

    private var isBusy: Bool {
        state.isScanning || state.isCleaning || state.isFreeingMemory
    }

    private var busyTitle: String {
        if state.isCleaning { return L10n.Common.cleaningTitle(state.lang) }
        if state.isFreeingMemory { return L10n.Common.optimizingMemoryTitle(state.lang) }
        return L10n.Common.scanningTitle(state.lang)
    }

    private var busyIconName: String {
        if state.isCleaning { return "sparkles" }
        if state.isFreeingMemory { return "memorychip.fill" }
        return "magnifyingglass"
    }

    private var busyGradient: LinearGradient {
        if state.isFreeingMemory { return BrushTheme.memoryGradient }
        return state.selectedSection.gradient
    }

    public var body: some View {
        ZStack {
            HStack(spacing: 0) {
            SidebarView(state: state)

            ZStack {
                CosmicBackgroundView(accentColor: state.selectedSection.accentColor)
                    .animation(.easeInOut(duration: 0.35), value: state.selectedSection)

                if state.snowEffectEnabled {
                    SnowfallView(flakeCount: 55)
                }

                VStack(spacing: 0) {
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
                        case .settings:
                            SettingsSection(state: state)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Bottom Frosted Status Bar
                    HStack(spacing: 10) {
                        if state.isScanning || state.isCleaning {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white)
                        } else {
                            Circle()
                                .fill(Color(red: 0.20, green: 0.85, blue: 0.58))
                                .frame(width: 7, height: 7)
                        }

                        Text(state.statusMessage)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(BrushTheme.subtleText)
                            .lineLimit(1)

                        Spacer()

                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                state.snowEffectEnabled.toggle()
                            }
                        } label: {
                            Label(state.snowEffectEnabled ? L10n.Common.snowOn(state.lang) : L10n.Common.snowOff(state.lang), systemImage: "snowflake")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(state.snowEffectEnabled ? .cyan : BrushTheme.mutedText)
                        }
                        .buttonStyle(.plain)

                        Circle()
                            .fill(Color.white.opacity(0.2))
                            .frame(width: 3, height: 3)

                        Button {
                            state.openActivityLog()
                        } label: {
                            Label(L10n.Common.activityLog(state.lang), systemImage: "doc.text")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(BrushTheme.subtleText)
                        }
                        .buttonStyle(.plain)

                        Circle()
                            .fill(Color.white.opacity(0.2))
                            .frame(width: 3, height: 3)

                        HStack(spacing: 5) {
                            Image(systemName: state.hasFullDiskAccess ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                                .font(.system(size: 11))
                                .foregroundColor(state.hasFullDiskAccess ? Color(red: 0.20, green: 0.85, blue: 0.58) : .orange)
                            Text(state.hasFullDiskAccess ? L10n.Common.fullDiskAccessGranted(state.lang) : L10n.Common.fullDiskAccessMissing(state.lang))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(state.hasFullDiskAccess ? BrushTheme.subtleText : .orange)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(Color.black.opacity(0.26))
                    .overlay(
                        Rectangle()
                            .fill(Color.white.opacity(0.07))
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
                iconName: busyIconName,
                lang: state.lang
            )
            .transition(.opacity)
        }
        }
        .animation(.easeInOut(duration: 0.2), value: isBusy)
        .frame(minWidth: 940, minHeight: 610)
        .preferredColorScheme(.dark)
    }
}
