import SwiftUI
import AppKit

public struct MenuBarPopoverView: View {
    @ObservedObject var state: AppState
    var onOpenFullApp: () -> Void

    public var body: some View {
        ZStack {
            CosmicBackgroundView(accentColor: Color(red: 0.85, green: 0.25, blue: 0.72))

            if state.snowEffectEnabled {
                SnowfallView(flakeCount: 24)
            }

            VStack(alignment: .leading, spacing: 12) {
                // Header
                HStack(spacing: 10) {
                    AppBrandIconView(size: 32)
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 6) {
                            Text("BrushCleaner")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            Text(BrushAppInfo.displayVersion)
                                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                                .foregroundColor(BrushTheme.subtleText)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(Color.white.opacity(0.1)))
                        }
                        Text(L10n.MenuBar.quickCare(state.lang))
                            .font(.system(size: 10.5))
                            .foregroundColor(BrushTheme.mutedText)
                    }
                    Spacer()
                    if state.isScanning || state.isCleaning {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.white)
                    }
                }

                // 1. Contextual Alert Card (from Trash Watcher)
                if let alert = state.recentUninstalledAlert {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: "bell.badge.fill")
                                .foregroundColor(.orange)
                            Text(L10n.MenuBar.appRemoved(alert.appName, state.lang))
                                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                        Text(L10n.MenuBar.leftoversDetected(count: alert.items.count, size: alert.formattedSize, state.lang))
                            .font(.system(size: 11))
                            .foregroundColor(BrushTheme.subtleText)

                        HStack {
                            Spacer()
                            Button {
                                Task {
                                    await state.cleanLeftovers(alert)
                                    // Keep the alert visible on failure so the user can retry
                                    if (state.orphanCleanResult?.successCount ?? 0) > 0 {
                                        state.dismissUninstalledAlert()
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    if state.isCleaning {
                                        ProgressView()
                                            .controlSize(.small)
                                            .tint(.white)
                                    } else {
                                        Text(L10n.MenuBar.cleanNow(state.lang))
                                    }
                                }
                            }
                            .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.orphanedGradient, glowColor: .orange))
                            .disabled(state.isCleaning)
                        }
                    }
                    .glassCard(cornerRadius: 12, padding: 10)
                }

                // 2. Quick Cache Summary & 1-Click Purge
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.MenuBar.cleanableCache(state.lang))
                            .font(.system(size: 11))
                            .foregroundColor(BrushTheme.subtleText)
                        Text(state.junkSummary?.formattedTotal ?? L10n.SmartCare.scanning(state.lang))
                            .font(.system(size: 19, weight: .bold, design: .rounded))
                            .foregroundStyle(BrushTheme.junkGradient)
                            .monospacedDigit()
                    }
                    Spacer()
                    Button {
                        Task { await state.purgeAllCachesQuick() }
                    } label: {
                        HStack(spacing: 6) {
                            if state.isCleaning {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                Text(L10n.MenuBar.purge(state.lang))
                            }
                        }
                    }
                    .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.junkGradient, glowColor: .cyan))
                    .disabled(state.isCleaning)
                }
                .glassCard(cornerRadius: 12, padding: 11)

                // 2b. Quick RAM Monitor & Free Up
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.MenuBar.memoryUsed(state.memoryStats.usedPercentage, state.lang))
                            .font(.system(size: 11))
                            .foregroundColor(BrushTheme.subtleText)
                        Text(L10n.MenuBar.freeSuffix(state.memoryStats.formattedAvailable, state.lang))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(BrushTheme.memoryGradient)
                            .monospacedDigit()
                    }
                    Spacer()
                    Button {
                        Task { await state.freeUpMemory(includeSelectedProcesses: false) }
                    } label: {
                        HStack(spacing: 6) {
                            if state.isFreeingMemory {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                Text(L10n.MenuBar.freeUp(state.lang))
                            }
                        }
                    }
                    .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.memoryGradient, glowColor: .green))
                    .disabled(state.isFreeingMemory)
                }
                .glassCard(cornerRadius: 12, padding: 11)

                // 3. SSD Disk Bar
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("Macintosh HD", systemImage: "internaldrive.fill")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Text(L10n.MenuBar.freeSuffix(ByteFormatter.format(state.diskAvailableBytes), state.lang))
                            .font(.system(size: 11))
                            .foregroundColor(BrushTheme.subtleText)
                            .monospacedDigit()
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.1))
                            Capsule()
                                .fill(BrushTheme.smartCareGradient)
                                .frame(width: max(8, geo.size.width * CGFloat(min(1.0, state.diskUsedRatio))))
                        }
                    }
                    .frame(height: 6)
                }
                .glassCard(cornerRadius: 12, padding: 11)

                // 4. Footer Buttons
                HStack {
                    Button {
                        onOpenFullApp()
                    } label: {
                        Label(L10n.MenuBar.openFullApp(state.lang), systemImage: "macwindow")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button(L10n.MenuBar.logs(state.lang)) {
                        state.openActivityLog()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11.5))
                    .foregroundColor(BrushTheme.subtleText)

                    Text("•")
                        .font(.caption2)
                        .foregroundColor(BrushTheme.mutedText)

                    Button(L10n.MenuBar.quit(state.lang)) {
                        NSApplication.shared.terminate(nil)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11.5))
                    .foregroundColor(BrushTheme.subtleText)
                }
                .padding(.top, 2)
            }
            .padding(14)
        }
        .frame(width: 320)
        .preferredColorScheme(.dark)
    }
}
