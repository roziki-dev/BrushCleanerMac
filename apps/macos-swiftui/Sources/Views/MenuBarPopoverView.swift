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
                    IconBadgeView(
                        systemName: "paintbrush.pointed.fill",
                        gradient: BrushTheme.smartCareGradient,
                        size: 28
                    )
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
                        Text("macOS Quick Care")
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
                            Text("\(alert.appName) removed")
                                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                        Text("\(alert.items.count) leftover items (\(alert.formattedSize)) detected.")
                            .font(.system(size: 11))
                            .foregroundColor(BrushTheme.subtleText)

                        HStack {
                            Spacer()
                            Button("Clean Now") {
                                Task {
                                    await state.cleanLeftovers(alert)
                                    state.dismissUninstalledAlert()
                                }
                            }
                            .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.orphanedGradient, glowColor: .orange))
                        }
                    }
                    .glassCard(cornerRadius: 12, padding: 10)
                }

                // 2. Quick Cache Summary & 1-Click Purge
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Cleanable Cache")
                            .font(.system(size: 11))
                            .foregroundColor(BrushTheme.subtleText)
                        Text(state.junkSummary?.formattedTotal ?? "Scanning...")
                            .font(.system(size: 19, weight: .bold, design: .rounded))
                            .foregroundStyle(BrushTheme.junkGradient)
                            .monospacedDigit()
                    }
                    Spacer()
                    Button("Purge") {
                        Task { await state.purgeAllCachesQuick() }
                    }
                    .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.junkGradient, glowColor: .cyan))
                }
                .glassCard(cornerRadius: 12, padding: 11)

                // 2b. Quick RAM Monitor & Free Up
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Memory (\(state.memoryStats.usedPercentage)% used)")
                            .font(.system(size: 11))
                            .foregroundColor(BrushTheme.subtleText)
                        Text("\(state.memoryStats.formattedAvailable) free")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(BrushTheme.memoryGradient)
                            .monospacedDigit()
                    }
                    Spacer()
                    Button("Free Up") {
                        Task { await state.freeUpMemory(includeSelectedProcesses: false) }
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
                        Text("\(ByteFormatter.format(state.diskAvailableBytes)) free")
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
                        Label("Open Full App", systemImage: "macwindow")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button("Logs") {
                        state.openActivityLog()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11.5))
                    .foregroundColor(BrushTheme.subtleText)

                    Text("•")
                        .font(.caption2)
                        .foregroundColor(BrushTheme.mutedText)

                    Button("Quit") {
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
