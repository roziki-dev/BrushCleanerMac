import SwiftUI

public struct JunkCleanerSection: View {
    @ObservedObject var state: AppState

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Section Header
            HStack(alignment: .center, spacing: 14) {
                IconBadgeView(
                    systemName: "bolt.shield.fill",
                    gradient: BrushTheme.junkGradient,
                    size: 44
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.Junk.title(state.lang))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(L10n.Junk.subtitle(state.lang))
                        .font(.system(size: 12.5))
                        .foregroundColor(BrushTheme.subtleText)
                }

                Spacer()

                if let summary = state.junkSummary {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(summary.formattedTotal)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(BrushTheme.junkGradient)
                            .monospacedDigit()
                        Text(L10n.Junk.totalFound(state.lang))
                            .font(.system(size: 11))
                            .foregroundColor(BrushTheme.mutedText)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)

            if let summary = state.junkSummary {
                if summary.developerJunk.isEmpty && summary.systemJunk.isEmpty {
                    VStack(spacing: 14) {
                        IconBadgeView(systemName: "checkmark", gradient: BrushTheme.successGradient, size: 54)
                        Text(L10n.Junk.spotlessTitle(state.lang))
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text(L10n.Junk.spotlessSubtitle(state.lang))
                            .font(.system(size: 13))
                            .foregroundColor(BrushTheme.subtleText)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 16) {
                            if !summary.developerJunk.isEmpty {
                                JunkGroupCard(
                                    title: L10n.Junk.devGroupTitle(state.lang),
                                    totalBytes: summary.totalDevBytes,
                                    items: summary.developerJunk,
                                    state: state
                                )
                            }

                            if !summary.systemJunk.isEmpty {
                                JunkGroupCard(
                                    title: L10n.Junk.sysGroupTitle(state.lang),
                                    totalBytes: summary.totalSystemBytes,
                                    items: summary.systemJunk,
                                    state: state
                                )
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 12)
                    }
                }

                // Bottom Action Bar
                let totalJunkCount = summary.systemJunk.count + summary.developerJunk.count
                let allJunkSelected = totalJunkCount > 0 && state.selectedJunkPaths.count == totalJunkCount

                HStack(spacing: 12) {
                    if totalJunkCount > 0 {
                        Button(allJunkSelected ? L10n.Common.deselectAll(state.lang) : L10n.Common.selectAll(state.lang)) {
                            state.toggleSelectAllJunk()
                        }
                        .buttonStyle(GlassButtonStyle())
                    }

                    if let result = state.lastCleanResult, state.selectedJunkPaths.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: result.successCount > 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundColor(result.successCount > 0 ? Color(red: 0.20, green: 0.85, blue: 0.58) : .orange)
                            Text(result.successCount > 0
                                 ? L10n.Junk.freedSummary(size: result.formattedFreed, count: result.successCount, state.lang)
                                 : L10n.Common.cleanFailed(state.lang))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.9))
                        }
                    } else {
                        Text(L10n.Junk.selectedCount(state.selectedJunkPaths.count, state.lang))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(BrushTheme.subtleText)
                    }

                    Spacer()

                    Button {
                        Task { await state.cleanSelectedJunk() }
                    } label: {
                        HStack(spacing: 6) {
                            if state.isCleaning {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                Image(systemName: "sparkles")
                            }
                            Text(
                                state.selectedJunkBytes > 0
                                    ? L10n.SmartCare.cleanAmount(ByteFormatter.format(state.selectedJunkBytes), state.lang)
                                    : L10n.Junk.cleanSelected(state.lang)
                            )
                        }
                    }
                    .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.junkGradient, glowColor: .cyan))
                    .disabled(state.selectedJunkPaths.isEmpty || state.isCleaning)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            } else {
                VStack(spacing: 12) {
                    ProgressView()
                        .tint(.white)
                    Text(L10n.Junk.analyzing(state.lang))
                        .font(.system(size: 13))
                        .foregroundColor(BrushTheme.subtleText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

private struct JunkGroupCard: View {
    let title: String
    let totalBytes: UInt64
    let items: [JunkItem]
    @ObservedObject var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.92))
                Spacer()
                Text(ByteFormatter.format(totalBytes))
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundColor(BrushTheme.subtleText)
                    .monospacedDigit()
            }
            .padding(.bottom, 2)

            ForEach(items) { item in
                let isSelected = state.selectedJunkPaths.contains(item.path)
                let style = styleForItem(item)
                Button {
                    state.toggleJunkSelection(item.path)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 17))
                            .foregroundStyle(isSelected ? AnyShapeStyle(BrushTheme.junkGradient) : AnyShapeStyle(Color.white.opacity(0.3)))

                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(style.color.opacity(0.16))
                                .frame(width: 28, height: 28)
                            Image(systemName: style.icon)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundColor(style.color)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                            Text(item.description)
                                .font(.system(size: 11))
                                .foregroundColor(BrushTheme.mutedText)
                                .lineLimit(1)
                        }

                        Spacer()

                        SafetyBadgeView(level: item.safety, lang: state.lang)

                        Text(item.formattedSize)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                            .monospacedDigit()
                            .frame(minWidth: 72, alignment: .trailing)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(isSelected ? Color.white.opacity(0.06) : Color.clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .glassCard(cornerRadius: 16, padding: 16)
    }

    private func styleForItem(_ item: JunkItem) -> (icon: String, color: Color) {
        let lower = item.name.lowercased()

        if item.category == "System Logs" || lower.contains("log") {
            return ("doc.text.fill", Color(red: 0.68, green: 0.48, blue: 0.98))
        }
        if item.category == "Raw Installers" || lower.contains("installer") || lower.contains("shipit") || lower.contains("updater") {
            return ("arrow.down.doc.fill", Color(red: 0.22, green: 0.84, blue: 0.54))
        }
        if lower.contains("xcode") {
            return ("hammer.fill", Color(red: 0.22, green: 0.62, blue: 1.00))
        }
        if lower.contains("simulator") {
            return ("iphone", Color(red: 0.45, green: 0.48, blue: 1.00))
        }
        if lower.contains("homebrew") {
            return ("mug.fill", Color(red: 0.98, green: 0.68, blue: 0.20))
        }
        if lower.contains("cargo") {
            return ("shippingbox.fill", Color(red: 0.95, green: 0.46, blue: 0.22))
        }
        if lower.contains("npm") || lower.contains("yarn") || lower.contains("pnpm") || lower.contains("node") {
            return ("cube.box.fill", Color(red: 0.95, green: 0.34, blue: 0.36))
        }
        if lower.contains("gradle") {
            return ("gearshape.2.fill", Color(red: 0.16, green: 0.82, blue: 0.68))
        }
        if lower.contains("maven") {
            return ("building.columns.fill", Color(red: 0.88, green: 0.38, blue: 0.68))
        }
        if lower.contains("cocoapods") {
            return ("puzzlepiece.extension.fill", Color(red: 0.96, green: 0.38, blue: 0.54))
        }
        if lower.contains("pip") || lower.contains("python") {
            return ("terminal.fill", Color(red: 0.96, green: 0.80, blue: 0.24))
        }
        if lower.contains("google") || lower.contains("chrome") || lower.contains("firefox") || lower.contains("brave") || lower.contains("arc") || lower.contains("playwright") {
            return ("globe", Color(red: 0.24, green: 0.68, blue: 0.98))
        }
        if lower.contains("swiftpm") || lower.contains("typescript") || lower.contains("vscode") || lower.contains("ccache") || lower.contains("dotslash") || lower.contains("claude") || lower.contains("antigravity") || lower.contains("jetbrains") {
            return ("wrench.and.screwdriver.fill", Color(red: 0.18, green: 0.84, blue: 0.74))
        }
        if lower.contains("steam") || lower.contains("spotify") || lower.contains("discord") {
            return ("gamecontroller.fill", Color(red: 0.56, green: 0.46, blue: 0.98))
        }
        if lower.contains("geoservices") || lower.contains("siri") || lower.contains("animoji") || lower.contains("askpermission") || lower.contains("pfscene") {
            return ("cpu.fill", Color(red: 0.92, green: 0.44, blue: 0.72))
        }
        return ("archivebox.fill", Color(red: 0.20, green: 0.78, blue: 0.96))
    }
}
