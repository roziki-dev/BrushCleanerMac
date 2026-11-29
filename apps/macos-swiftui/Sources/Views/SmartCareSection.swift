import SwiftUI

public struct SmartCareSection: View {
    @ObservedObject var state: AppState
    @State private var pulseAnimation = false

    public var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 10)

            // Hero Header
            VStack(spacing: 8) {
                Text(L10n.SmartCare.title(state.lang))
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
                        lastCleanSucceeded ? BrushTheme.successGradient : BrushTheme.smartCareGradient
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
                                lastCleanSucceeded
                                    ? BrushTheme.successGradient
                                    : BrushTheme.smartCareGradient,
                                lineWidth: 2.5
                            )
                    )
                    .shadow(color: Color.black.opacity(0.35), radius: 20, y: 10)

                // Orb inner content
                VStack(spacing: 6) {
                    if state.isScanning || state.isCleaning {
                        Image(systemName: state.isScanning ? "magnifyingglass" : "sparkles")
                            .font(.system(size: 32, weight: .semibold))
                            .foregroundStyle(BrushTheme.smartCareGradient)
                        Text(state.isScanning ? L10n.SmartCare.scanning(state.lang) : L10n.SmartCare.cleaning(state.lang))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                            .padding(.top, 4)
                    } else if let result = state.lastCleanResult, result.successCount > 0 {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 38))
                            .foregroundStyle(BrushTheme.successGradient)
                        Text(result.formattedFreed)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .monospacedDigit()
                        Text(L10n.SmartCare.freedSafely(state.lang))
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(BrushTheme.subtleText)
                    } else if state.lastCleanResult != nil {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 32, weight: .semibold))
                            .foregroundColor(.orange)
                        Text(L10n.SmartCare.cleanFailedShort(state.lang))
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text(L10n.Common.cleanFailed(state.lang))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(BrushTheme.subtleText)
                            .multilineTextAlignment(.center)
                    } else {
                        Image(systemName: "gauge.medium")
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(BrushTheme.smartCareGradient)
                        Text(ByteFormatter.format(state.safeSmartCareBytes))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .monospacedDigit()
                        Text(L10n.SmartCare.readyToClean(state.lang))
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
                    title: L10n.Nav.title(for: .junk, state.lang),
                    value: state.junkSummary?.formattedTotal ?? "0 B",
                    detail: L10n.SmartCare.itemsFound((state.junkSummary?.systemJunk.count ?? 0) + (state.junkSummary?.developerJunk.count ?? 0), state.lang),
                    icon: "bolt.shield.fill",
                    gradient: BrushTheme.junkGradient
                ) {
                    state.selectedSection = .junk
                }

                SmartMetricCard(
                    title: L10n.Nav.title(for: .orphaned, state.lang),
                    value: ByteFormatter.format(state.totalOrphanedBytes),
                    detail: L10n.SmartCare.leftoverFolders(state.orphanedItems.count, state.lang),
                    icon: "shippingbox.fill",
                    gradient: BrushTheme.orphanedGradient
                ) {
                    state.selectedSection = .orphaned
                }

                SmartMetricCard(
                    title: L10n.SmartCare.applicationsTitle(state.lang),
                    value: "\(state.installedApps.count)",
                    detail: L10n.SmartCare.installedBundles(state.lang),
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
                    HStack(spacing: 6) {
                        if state.isScanning {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text(state.hasCompletedInitialScan ? L10n.SmartCare.scanAgain(state.lang) : L10n.SmartCare.scanMac(state.lang))
                    }
                }
                .buttonStyle(GlassButtonStyle())
                .disabled(state.isScanning || state.isCleaning)

                if state.safeSmartCareBytes > 0 && !state.isScanning {
                    Button {
                        Task { await state.cleanAllSmartCare() }
                    } label: {
                        HStack(spacing: 6) {
                            if state.isCleaning {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                Image(systemName: "paintbrush.pointed.fill")
                            }
                            Text(L10n.SmartCare.cleanAmount(ByteFormatter.format(state.safeSmartCareBytes), state.lang))
                        }
                        .padding(.horizontal, 8)
                    }
                    .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.smartCareGradient, glowColor: .pink))
                    .disabled(state.isCleaning)
                }
            }

            Spacer(minLength: 16)
        }
    }

    private var lastCleanSucceeded: Bool {
        (state.lastCleanResult?.successCount ?? 0) > 0
    }

    private var subtitleText: String {
        if state.isScanning {
            return state.statusMessage
        }
        if let result = state.lastCleanResult {
            return result.successCount > 0
                ? L10n.SmartCare.cleanedSubtitle(count: result.successCount, state.lang)
                : L10n.Common.cleanFailed(state.lang)
        }
        return L10n.SmartCare.defaultSubtitle(state.lang)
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
