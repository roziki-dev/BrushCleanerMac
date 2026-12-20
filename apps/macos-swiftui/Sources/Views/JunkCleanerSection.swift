import SwiftUI

public struct JunkCleanerSection: View {
    @ObservedObject var state: AppState

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Section Header
            HStack(alignment: .center, spacing: 14) {
                LucideBadgeView(
                    icon: .sparkles,
                    tint: BrushTheme.inkPrimary,
                    background: Color.white,
                    size: 42
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Junk.title(state.lang))
                        .font(BrushFont.bold(20))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(L10n.Junk.subtitle(state.lang))
                        .font(BrushFont.regular(12.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                }

                Spacer()

                if let summary = state.junkSummary {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(summary.formattedTotal)
                            .font(BrushFont.bold(22))
                            .foregroundColor(BrushTheme.inkPrimary)
                            .monospacedDigit()
                        Text(L10n.Junk.totalFound(state.lang))
                            .font(BrushFont.regular(11))
                            .foregroundColor(BrushTheme.inkMuted)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            if let summary = state.junkSummary {
                if summary.developerJunk.isEmpty && summary.systemJunk.isEmpty {
                    VStack(spacing: 14) {
                        LucideBadgeView(icon: .check, tint: BrushTheme.limeDeep, background: BrushTheme.lime.opacity(0.16), size: 54)
                        Text(L10n.Junk.spotlessTitle(state.lang))
                            .font(BrushFont.bold(18))
                            .foregroundColor(BrushTheme.inkPrimary)
                        Text(L10n.Junk.spotlessSubtitle(state.lang))
                            .font(BrushFont.regular(13))
                            .foregroundColor(BrushTheme.inkSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 14) {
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
                        HStack(spacing: 8) {
                            let hasFailures = !result.failedPaths.isEmpty
                            LucideIcon(
                                (!hasFailures && result.successCount > 0) ? .checkCircle2 : .alertTriangle,
                                size: 15,
                                strokeWidth: 2,
                                color: (!hasFailures && result.successCount > 0) ? BrushTheme.limeDeep : Color(red: 0.84, green: 0.45, blue: 0.08)
                            )
                            Text(
                                hasFailures
                                    ? L10n.Junk.cleanPartialOrFailedSummary(
                                        successCount: result.successCount,
                                        freedSize: result.formattedFreed,
                                        failedCount: result.failedPaths.count,
                                        state.lang
                                    )
                                    : (result.successCount > 0
                                        ? L10n.Junk.freedSummary(size: result.formattedFreed, count: result.successCount, state.lang)
                                        : L10n.Common.cleanFailed(state.lang))
                            )
                            .font(BrushFont.medium(12))
                            .foregroundColor(BrushTheme.inkPrimary)

                            if hasFailures, let report = state.lastJunkFailureReport {
                                Button(L10n.Junk.viewDetails(state.lang)) {
                                    state.activeJunkFailureReport = report
                                }
                                .buttonStyle(GlassButtonStyle())
                            }
                        }
                    } else {
                        Text(L10n.Junk.selectedCount(state.selectedJunkPaths.count, state.lang))
                            .font(BrushFont.medium(12))
                            .foregroundColor(BrushTheme.inkSecondary)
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
                                LucideIcon(
                                    .sparkles,
                                    size: 14,
                                    strokeWidth: 2,
                                    color: (!state.selectedJunkPaths.isEmpty && !state.isCleaning) ? .white : BrushTheme.inkMuted
                                )
                            }
                            Text(
                                state.selectedJunkBytes > 0
                                    ? L10n.SmartCare.cleanAmount(ByteFormatter.format(state.selectedJunkBytes), state.lang)
                                    : L10n.Junk.cleanSelected(state.lang)
                            )
                        }
                    }
                    .buttonStyle(GradientPillButtonStyle())
                    .disabled(state.selectedJunkPaths.isEmpty || state.isCleaning)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 14)
            } else {
                VStack(spacing: 12) {
                    ProgressView()
                    Text(L10n.Junk.analyzing(state.lang))
                        .font(BrushFont.regular(13))
                        .foregroundColor(BrushTheme.inkSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(item: $state.activeJunkFailureReport) { report in
            JunkCleanFailureSheet(report: report, state: state) {
                state.activeJunkFailureReport = nil
            }
        }
    }
}

struct JunkCleanFailureSheet: View {
    let report: JunkCleanFailureReport
    @ObservedObject var state: AppState
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                LucideBadgeView(
                    icon: .alertTriangle,
                    tint: Color(red: 0.84, green: 0.45, blue: 0.08),
                    background: BrushTheme.amber.opacity(0.18),
                    size: 42
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.Junk.failurePopupTitle(hasPartialSuccess: report.successCount > 0, state.lang))
                        .font(BrushFont.bold(16.5))
                        .foregroundColor(BrushTheme.inkPrimary)

                    Text(L10n.Junk.failurePopupSubtitle(
                        successCount: report.successCount,
                        freedSize: report.formattedFreed,
                        failedCount: report.failedEntries.count,
                        state.lang
                    ))
                    .font(BrushFont.regular(12.5))
                    .foregroundColor(BrushTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(report.failedEntries) { entry in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 8) {
                                LucideIcon(.xCircle, size: 14, strokeWidth: 2, color: BrushTheme.coral)

                                Text(entry.name)
                                    .font(BrushFont.semibold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                    .lineLimit(1)

                                Spacer()

                                if entry.sizeBytes > 0 {
                                    Text(entry.formattedSize)
                                        .font(BrushFont.semibold(12))
                                        .foregroundColor(BrushTheme.inkSecondary)
                                        .monospacedDigit()
                                }
                            }

                            Text(entry.path)
                                .font(BrushFont.mono(11, weight: .regular))
                                .foregroundColor(BrushTheme.inkMuted)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .help(entry.path)

                            Text(entry.reason)
                                .font(BrushFont.medium(11.5))
                                .foregroundColor(Color(red: 0.80, green: 0.36, blue: 0.08))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(BrushTheme.amber.opacity(0.45), lineWidth: 1)
                        )
                    }
                }
            }
            .frame(minHeight: 110, maxHeight: 260)

            HStack(alignment: .top, spacing: 8) {
                LucideIcon(.info, size: 14, strokeWidth: 1.9, color: BrushTheme.inkSecondary)
                    .padding(.top, 1)
                Text(L10n.Junk.failurePopupTip(state.lang))
                    .font(BrushFont.regular(11.5))
                    .foregroundColor(BrushTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(BrushTheme.cardBorder, lineWidth: 1)
            )

            HStack(spacing: 10) {
                Button {
                    state.openActivityLog()
                } label: {
                    HStack(spacing: 5) {
                        LucideIcon(.fileText, size: 13, strokeWidth: 1.8, color: BrushTheme.inkPrimary)
                        Text(L10n.Common.activityLog(state.lang))
                    }
                }
                .buttonStyle(GlassButtonStyle())

                if !state.hasFullDiskAccess {
                    Button(L10n.Common.grantAccess(state.lang)) {
                        CleanerBridge.shared.openFullDiskAccessSettings()
                    }
                    .buttonStyle(GlassButtonStyle())
                }

                Spacer()

                Button(L10n.Junk.close(state.lang)) {
                    onDismiss()
                }
                .buttonStyle(GradientPillButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 520)
        .background(BrushTheme.canvasBg)
        .preferredColorScheme(.light)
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
                    .font(BrushFont.semibold(13.5))
                    .foregroundColor(BrushTheme.inkPrimary)
                Spacer()
                Text(ByteFormatter.format(totalBytes))
                    .font(BrushFont.bold(12.5))
                    .foregroundColor(BrushTheme.inkSecondary)
                    .monospacedDigit()
            }
            .padding(.bottom, 2)

            ForEach(items) { item in
                let isSelected = state.selectedJunkPaths.contains(item.path)
                let failReason = state.failedJunkReasons[item.path]
                let style = styleForItem(item)
                Button {
                    state.toggleJunkSelection(item.path)
                } label: {
                    HStack(spacing: 12) {
                        LucideIcon(
                            isSelected ? .checkCircle2 : .circle,
                            size: 18,
                            strokeWidth: isSelected ? 2.1 : 1.7,
                            color: isSelected ? BrushTheme.limeDeep : BrushTheme.inkMuted
                        )

                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(style.color.opacity(0.13))
                                .frame(width: 30, height: 30)
                            LucideIcon(style.icon, size: 15, strokeWidth: 1.8, color: style.color)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                                .font(BrushFont.semibold(13))
                                .foregroundColor(BrushTheme.inkPrimary)
                            Text(failReason ?? item.description)
                                .font(BrushFont.regular(11))
                                .foregroundColor(failReason != nil ? Color(red: 0.80, green: 0.36, blue: 0.08) : BrushTheme.inkMuted)
                                .lineLimit(1)
                        }

                        Spacer()

                        if let failReason {
                            HStack(spacing: 4) {
                                LucideIcon(.alertTriangle, size: 10.5, strokeWidth: 2, color: Color(red: 0.82, green: 0.42, blue: 0.08))
                                Text(L10n.Junk.failedTag(state.lang))
                                    .font(BrushFont.semibold(10.5))
                            }
                            .foregroundColor(Color(red: 0.82, green: 0.42, blue: 0.08))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(BrushTheme.amber.opacity(0.18)))
                            .help(failReason)
                        }

                        SafetyBadgeView(level: item.safety, lang: state.lang)

                        Text(item.formattedSize)
                            .font(BrushFont.semibold(13))
                            .foregroundColor(BrushTheme.inkPrimary)
                            .monospacedDigit()
                            .frame(minWidth: 72, alignment: .trailing)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(
                                isSelected
                                    ? BrushTheme.lime.opacity(0.10)
                                    : (failReason != nil ? BrushTheme.amber.opacity(0.08) : BrushTheme.cardSurface.opacity(0.55))
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(
                                failReason != nil
                                    ? BrushTheme.amber.opacity(0.45)
                                    : (isSelected ? BrushTheme.lime.opacity(0.45) : Color.clear),
                                lineWidth: 1
                            )
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .bentoCard(cornerRadius: 18, padding: 16)
    }

    private func styleForItem(_ item: JunkItem) -> (icon: LucideIconName, color: Color) {
        let lower = item.name.lowercased()

        if item.category == "System Logs" || lower.contains("log") {
            return (.fileText, BrushTheme.indigo)
        }
        if item.category == "Raw Installers" || lower.contains("installer") || lower.contains("shipit") || lower.contains("updater") {
            return (.arrowDownCircle, BrushTheme.limeDeep)
        }
        if lower.contains("xcode") {
            return (.hammer, BrushTheme.sky)
        }
        if lower.contains("simulator") {
            return (.smartphone, BrushTheme.indigo)
        }
        if lower.contains("homebrew") || lower.contains("cargo") {
            return (.box, Color(red: 0.85, green: 0.45, blue: 0.08))
        }
        if lower.contains("npm") || lower.contains("yarn") || lower.contains("pnpm") || lower.contains("node") || lower.contains("cocoapods") {
            return (.package, BrushTheme.coral)
        }
        if lower.contains("gradle") || lower.contains("maven") {
            return (.layers, Color(red: 0.10, green: 0.62, blue: 0.52))
        }
        if lower.contains("pip") || lower.contains("python") {
            return (.terminal, Color(red: 0.82, green: 0.56, blue: 0.06))
        }
        if lower.contains("google") || lower.contains("chrome") || lower.contains("firefox") || lower.contains("brave") || lower.contains("arc") || lower.contains("playwright") {
            return (.globe, BrushTheme.sky)
        }
        if lower.contains("swiftpm") || lower.contains("typescript") || lower.contains("vscode") || lower.contains("ccache") || lower.contains("dotslash") || lower.contains("claude") || lower.contains("antigravity") || lower.contains("jetbrains") {
            return (.wrench, Color(red: 0.12, green: 0.60, blue: 0.55))
        }
        if lower.contains("steam") || lower.contains("spotify") || lower.contains("discord") {
            return (.gamepad2, BrushTheme.indigo)
        }
        if lower.contains("geoservices") || lower.contains("siri") || lower.contains("animoji") || lower.contains("askpermission") || lower.contains("pfscene") {
            return (.cpu, BrushTheme.coral)
        }
        return (.folder, BrushTheme.sky)
    }
}
