import SwiftUI
import AppKit

public struct MenuBarPopoverView: View {
    @ObservedObject var state: AppState
    var onOpenFullApp: () -> Void

    public var body: some View {
        ZStack {
            BrushTheme.canvasBg
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 11) {
                // Header
                HStack(alignment: .center, spacing: 10) {
                    StatusBarBrandIconView(size: 30)
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 6) {
                            Text("BrushCleaner")
                                .font(BrushFont.bold(14))
                                .foregroundColor(BrushTheme.inkPrimary)
                            Text(BrushAppInfo.displayVersion)
                                .font(BrushFont.semibold(9.5))
                                .foregroundColor(BrushTheme.inkSecondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.white))
                                .overlay(Capsule().strokeBorder(BrushTheme.cardBorder, lineWidth: 1))
                        }
                        Text(L10n.MenuBar.quickCare(state.lang))
                            .font(BrushFont.regular(10.5))
                            .foregroundColor(BrushTheme.inkMuted)
                    }
                    Spacer()
                    if state.isScanning || state.isCleaning {
                        ProgressView()
                            .controlSize(.small)
                    }
                }

                // 1. Contextual Alert Card (from Trash Watcher)
                if let alert = state.recentUninstalledAlert {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            LucideIcon(.bell, size: 14, strokeWidth: 2, color: BrushTheme.amber)
                            Text(L10n.MenuBar.appRemoved(alert.appName, state.lang))
                                .font(BrushFont.bold(12.5))
                                .foregroundColor(BrushTheme.inkPrimary)
                        }
                        Text(L10n.MenuBar.leftoversDetected(count: alert.items.count, size: alert.formattedSize, state.lang))
                            .font(BrushFont.regular(11))
                            .foregroundColor(BrushTheme.inkSecondary)

                        HStack {
                            Spacer()
                            Button {
                                Task {
                                    await state.cleanLeftovers(alert)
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
                            .buttonStyle(GradientPillButtonStyle())
                            .disabled(state.isCleaning)
                        }
                    }
                    .bentoCard(cornerRadius: 14, padding: 11)
                }

                // 2. Quick Cache Summary & 1-Click Purge
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.MenuBar.cleanableCache(state.lang))
                            .font(BrushFont.medium(11))
                            .foregroundColor(BrushTheme.inkSecondary)
                        Text(state.junkSummary?.formattedTotal ?? L10n.SmartCare.scanning(state.lang))
                            .font(BrushFont.bold(18))
                            .foregroundColor(BrushTheme.inkPrimary)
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
                    .buttonStyle(GradientPillButtonStyle())
                    .disabled(state.isCleaning)
                }
                .bentoCard(cornerRadius: 14, padding: 12)

                // 2b. Quick RAM Monitor & Free Up
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.MenuBar.memoryUsed(state.memoryStats.usedPercentage, state.lang))
                            .font(BrushFont.medium(11))
                            .foregroundColor(BrushTheme.inkSecondary)
                        Text(L10n.MenuBar.freeSuffix(state.memoryStats.formattedAvailable, state.lang))
                            .font(BrushFont.bold(16))
                            .foregroundColor(BrushTheme.limeDeep)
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
                    .buttonStyle(GlassButtonStyle())
                    .disabled(state.isFreeingMemory)
                }
                .bentoCard(cornerRadius: 14, padding: 12)

                // 3. SSD Disk Bar
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        HStack(spacing: 6) {
                            LucideIcon(.hardDrive, size: 13, strokeWidth: 1.8, color: BrushTheme.inkPrimary)
                            Text("Macintosh HD")
                                .font(BrushFont.semibold(11.5))
                                .foregroundColor(BrushTheme.inkPrimary)
                        }
                        Spacer()
                        Text(L10n.MenuBar.freeSuffix(ByteFormatter.format(state.diskAvailableBytes), state.lang))
                            .font(BrushFont.medium(11))
                            .foregroundColor(BrushTheme.inkSecondary)
                            .monospacedDigit()
                    }

                    HatchedProgressBar(progress: state.diskUsedRatio, tint: BrushTheme.lime, height: 10)
                }
                .bentoCard(cornerRadius: 14, padding: 12)

                // 4. Footer Buttons
                HStack {
                    Button {
                        onOpenFullApp()
                    } label: {
                        HStack(spacing: 5) {
                            LucideIcon(.appWindow, size: 13.5, strokeWidth: 1.8, color: BrushTheme.inkPrimary)
                            Text(L10n.MenuBar.openFullApp(state.lang))
                                .font(BrushFont.semibold(12))
                                .foregroundColor(BrushTheme.inkPrimary)
                        }
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button(L10n.MenuBar.logs(state.lang)) {
                        state.openActivityLog()
                    }
                    .buttonStyle(.plain)
                    .font(BrushFont.medium(11.5))
                    .foregroundColor(BrushTheme.inkSecondary)

                    Text("•")
                        .font(.caption2)
                        .foregroundColor(BrushTheme.inkMuted)

                    Button(L10n.MenuBar.quit(state.lang)) {
                        NSApplication.shared.terminate(nil)
                    }
                    .buttonStyle(.plain)
                    .font(BrushFont.medium(11.5))
                    .foregroundColor(BrushTheme.inkSecondary)
                }
                .padding(.top, 2)
            }
            .padding(14)
        }
        .frame(width: 320)
        .preferredColorScheme(.light)
    }
}
