import SwiftUI

public struct SmartCareSection: View {
    @ObservedObject var state: AppState
    @State private var pulseAnimation = false

    private var selectedTotalBytes: UInt64 {
        state.selectedJunkBytes + state.selectedOrphanBytes
    }

    public var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 10)

            // Hero Header
            VStack(spacing: 8) {
                Text("Smart Care")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text(subtitleText)
                    .font(.system(size: 13.5, weight: .regular))
                    .foregroundColor(BrushTheme.subtleText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)
            }

            // Iconic Glowing Circular Orb
            ZStack {
                // Outer animated pulse ring
                Circle()
                    .stroke(BrushTheme.smartCareGradient, lineWidth: 2)
                    .frame(width: 210, height: 210)
                    .scaleEffect(pulseAnimation ? 1.18 : 0.96)
                    .opacity(pulseAnimation ? 0.0 : (state.isScanning || state.isCleaning ? 0.65 : 0.25))
                    .animation(
                        .easeOut(duration: state.isScanning || state.isCleaning ? 1.2 : 2.6)
                            .repeatForever(autoreverses: false),
                        value: pulseAnimation
                    )

                // Soft ambient glow behind orb
                Circle()
                    .fill(
                        state.lastCleanResult != nil
                            ? BrushTheme.successGradient
                            : BrushTheme.smartCareGradient
                    )
                    .frame(width: 170, height: 170)
                    .blur(radius: 36)
                    .opacity(0.45)

                // Frosted glass orb
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.18),
                                Color.white.opacity(0.06),
                                Color.black.opacity(0.25)
                            ],
                            center: .topLeading,
                            startRadius: 12,
                            endRadius: 110
                        )
                    )
                    .frame(width: 176, height: 176)
                    .overlay(
                        Circle()
                            .strokeBorder(
                                state.lastCleanResult != nil
                                    ? BrushTheme.successGradient
                                    : BrushTheme.smartCareGradient,
                                lineWidth: 2.5
                            )
                    )
                    .shadow(color: Color.black.opacity(0.35), radius: 20, y: 10)

                // Orb inner content
                VStack(spacing: 6) {
                    if state.isScanning || state.isCleaning {
                        ProgressView()
                            .scaleEffect(1.3)
                            .tint(.white)
                        Text(state.isScanning ? "Scanning..." : "Cleaning...")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                            .padding(.top, 6)
                    } else if let result = state.lastCleanResult {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 38))
                            .foregroundStyle(BrushTheme.successGradient)
                        Text(result.formattedFreed)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .monospacedDigit()
                        Text("Freed Safely")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(BrushTheme.subtleText)
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 32, weight: .semibold))
                            .foregroundStyle(BrushTheme.smartCareGradient)
                        Text(ByteFormatter.format(state.totalReclaimableBytes))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .monospacedDigit()
                        Text("Ready to Clean")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(BrushTheme.subtleText)
                    }
                }
            }
            .padding(.vertical, 4)
            .onAppear {
                pulseAnimation = true
            }

            // 3 Metric Summary Cards
            HStack(spacing: 14) {
                SmartMetricCard(
                    title: "System & Dev Junk",
                    value: state.junkSummary?.formattedTotal ?? "0 B",
                    detail: "\((state.junkSummary?.systemJunk.count ?? 0) + (state.junkSummary?.developerJunk.count ?? 0)) items found",
                    icon: "bolt.shield.fill",
                    gradient: BrushTheme.junkGradient
                ) {
                    state.selectedSection = .junk
                }

                SmartMetricCard(
                    title: "Orphaned Files",
                    value: ByteFormatter.format(state.totalOrphanedBytes),
                    detail: "\(state.orphanedItems.count) leftover folders",
                    icon: "shippingbox.fill",
                    gradient: BrushTheme.orphanedGradient
                ) {
                    state.selectedSection = .orphaned
                }

                SmartMetricCard(
                    title: "Applications",
                    value: "\(state.installedApps.count)",
                    detail: "Installed bundles",
                    icon: "square.grid.2x2.fill",
                    gradient: BrushTheme.uninstallerGradient
                ) {
                    state.selectedSection = .uninstaller
                }
            }
            .padding(.horizontal, 28)

            // Primary Action Buttons
            HStack(spacing: 14) {
                Button {
                    Task { await state.scanAll() }
                } label: {
                    Label(state.hasCompletedInitialScan ? "Scan Again" : "Scan Mac", systemImage: "arrow.clockwise")
                }
                .buttonStyle(GlassButtonStyle())
                .disabled(state.isScanning || state.isCleaning)

                if selectedTotalBytes > 0 && !state.isScanning {
                    Button {
                        Task { await state.cleanAllSmartCare() }
                    } label: {
                        Label("Clean \(ByteFormatter.format(selectedTotalBytes))", systemImage: "sparkles")
                            .padding(.horizontal, 8)
                    }
                    .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.smartCareGradient, glowColor: .pink))
                    .disabled(state.isCleaning)
                }
            }

            Spacer(minLength: 16)
        }
    }

    private var subtitleText: String {
        if state.isScanning {
            return state.statusMessage
        }
        if let result = state.lastCleanResult {
            return "Moved \(result.successCount) item(s) safely to macOS Trash and recorded everything in activity.log."
        }
        return "Keep your Mac fast and clutter-free. All deletions safely go to macOS Trash with full activity logging."
    }
}

private struct SmartMetricCard: View {
    let title: String
    let value: String
    let detail: String
    let icon: String
    let gradient: LinearGradient
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    IconBadgeView(systemName: icon, gradient: gradient, size: 32)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(BrushTheme.mutedText)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(BrushTheme.subtleText)
                    Text(value)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .monospacedDigit()
                    Text(detail)
                        .font(.system(size: 11))
                        .foregroundColor(BrushTheme.mutedText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isHovering ? BrushTheme.cardSurfaceHover : BrushTheme.cardSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isHovering ? Color.white.opacity(0.22) : BrushTheme.cardBorder, lineWidth: 1)
            )
            .scaleEffect(isHovering ? 1.015 : 1.0)
            .animation(.easeOut(duration: 0.16), value: isHovering)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
