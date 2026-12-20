import SwiftUI

public struct SmartCareSection: View {
    @ObservedObject var state: AppState
    @State private var hoveredBarIndex: Int? = nil

    private var devBytes: UInt64 { state.junkSummary?.totalDevBytes ?? 0 }
    private var sysCacheBytes: UInt64 {
        (state.junkSummary?.systemJunk ?? [])
            .filter { $0.category == "System Cache" }
            .reduce(0) { $0 + $1.sizeBytes }
    }
    private var logsAndInstallersBytes: UInt64 {
        (state.junkSummary?.systemJunk ?? [])
            .filter { $0.category != "System Cache" }
            .reduce(0) { $0 + $1.sizeBytes }
    }
    private var orphanBytes: UInt64 { state.totalOrphanedBytes }

    private var macHealthScore: Int {
        let diskFreeScore = max(0.0, min(1.0, 1.0 - state.diskUsedRatio)) * 45.0
        let ramFreeScore = max(0.0, min(1.0, 1.0 - state.memoryStats.usedRatio)) * 35.0
        let junkPenalty = min(20.0, Double(state.totalReclaimableBytes) / (5.0 * 1024 * 1024 * 1024) * 20.0)
        let junkScore = max(0.0, 20.0 - junkPenalty)
        return max(15, min(100, Int((diskFreeScore + ramFreeScore + junkScore).rounded())))
    }

    private struct SmartChartBar {
        let label: String
        let ratio: Double
        let detailText: String
        let color: Color
        let section: NavigationSection
    }

    private var chartBars: [SmartChartBar] {
        let isId = state.lang == .id
        let maxDisk = max(UInt64(1), max(devBytes, max(sysCacheBytes, max(logsAndInstallersBytes, orphanBytes))))
        func diskRatio(_ bytes: UInt64) -> Double {
            bytes == 0 ? 0.0 : Double(bytes) / Double(maxDisk)
        }
        return [
            SmartChartBar(
                label: "Dev",
                ratio: diskRatio(devBytes),
                detailText: ByteFormatter.format(devBytes),
                color: BrushTheme.lime,
                section: .junk
            ),
            SmartChartBar(
                label: "Cache",
                ratio: diskRatio(sysCacheBytes),
                detailText: ByteFormatter.format(sysCacheBytes),
                color: BrushTheme.limeBright,
                section: .junk
            ),
            SmartChartBar(
                label: isId ? "Log/Pkg" : "Logs",
                ratio: diskRatio(logsAndInstallersBytes),
                detailText: ByteFormatter.format(logsAndInstallersBytes),
                color: BrushTheme.lemon,
                section: .junk
            ),
            SmartChartBar(
                label: isId ? "Sisa" : "Orphan",
                ratio: diskRatio(orphanBytes),
                detailText: ByteFormatter.format(orphanBytes),
                color: BrushTheme.amber,
                section: .orphaned
            ),
            SmartChartBar(
                label: "RAM",
                ratio: state.memoryStats.usedRatio,
                detailText: "\(state.memoryStats.usedPercentage)% (\(state.memoryStats.formattedUsed) / \(state.memoryStats.formattedTotal))",
                color: BrushTheme.sky,
                section: .memory
            )
        ]
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // ROW 1: Hero Reclaimable Overview Chart + Right Summary Stack
                HStack(alignment: .top, spacing: 14) {
                    heroOverviewCard
                        .frame(maxWidth: .infinity)

                    summaryStackCard
                        .frame(width: 240)
                }

                // ROW 2: Disk Storage Bar (ACRU Monthly Spending Limit) + Quick Tips Mosaic Card
                HStack(alignment: .top, spacing: 14) {
                    storageLimitCard
                        .frame(maxWidth: .infinity)

                    quickTipsCard
                        .frame(maxWidth: .infinity)
                }

                // ROW 3: 3-Column Bottom Bento (Breakdown + Semicircle Health Gauge + Quick Actions)
                HStack(alignment: .top, spacing: 14) {
                    breakdownAnalysisCard
                        .frame(maxWidth: .infinity)

                    healthGaugeCard
                        .frame(maxWidth: .infinity)

                    quickActionsCard
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Card 1: Hero Reclaimable Overview & Interactive Column Chart
    private var heroOverviewCard: some View {
        let activeIdx = hoveredBarIndex ?? (chartBars.enumerated().max(by: { $0.element.ratio < $1.element.ratio })?.offset ?? 0)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    if let res = state.lastCleanResult, res.successCount > 0 {
                        Text(res.formattedFreed)
                            .font(BrushFont.bold(30))
                            .foregroundColor(BrushTheme.inkPrimary)
                            .monospacedDigit()
                        Text(L10n.SmartCare.cleanedSubtitle(count: res.successCount, state.lang))
                            .font(BrushFont.regular(11.5))
                            .foregroundColor(BrushTheme.limeDeep)
                            .lineLimit(1)
                    } else {
                        Text(ByteFormatter.format(state.safeSmartCareBytes))
                            .font(BrushFont.bold(30))
                            .foregroundColor(BrushTheme.inkPrimary)
                            .monospacedDigit()
                        Text(L10n.SmartCare.readyToClean(state.lang) + " • " + L10n.SmartCare.title(state.lang))
                            .font(BrushFont.regular(12))
                            .foregroundColor(BrushTheme.inkSecondary)
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        Task { await state.scanAll() }
                    } label: {
                        HStack(spacing: 5) {
                            LucideIcon(.refreshCw, size: 12.5, strokeWidth: 2, color: BrushTheme.inkPrimary)
                            Text(state.hasCompletedInitialScan ? L10n.SmartCare.scanAgain(state.lang) : L10n.SmartCare.scanMac(state.lang))
                        }
                    }
                    .buttonStyle(GlassButtonStyle())
                    .disabled(state.isScanning || state.isCleaning)

                    Button {
                        Task { await state.cleanAllSmartCare() }
                    } label: {
                        HStack(spacing: 6) {
                            LucideIcon(.sparkles, size: 13.5, strokeWidth: 2, color: (state.safeSmartCareBytes > 0 && !state.isCleaning) ? .white : BrushTheme.inkMuted)
                            Text(L10n.SmartCare.cleanAmount(ByteFormatter.format(state.safeSmartCareBytes), state.lang))
                        }
                    }
                    .buttonStyle(GradientPillButtonStyle())
                    .disabled(state.safeSmartCareBytes == 0 || state.isScanning || state.isCleaning)
                }
            }

            // Legend Row
            HStack(spacing: 12) {
                ChartLegendDot(color: BrushTheme.lime, label: "Dev Junk")
                ChartLegendDot(color: BrushTheme.limeBright, label: "Cache")
                ChartLegendDot(color: BrushTheme.lemon, label: state.lang == .id ? "Log & Pkg" : "Logs")
                ChartLegendDot(color: BrushTheme.amber, label: state.lang == .id ? "File Sisa" : "Orphaned")
                ChartLegendDot(color: BrushTheme.sky, label: "RAM")
                Spacer()
                if chartBars.indices.contains(activeIdx) {
                    let focused = chartBars[activeIdx]
                    Text("\(focused.label): \(focused.detailText)")
                        .font(BrushFont.semibold(11.5))
                        .foregroundColor(BrushTheme.inkPrimary)
                        .monospacedDigit()
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(BrushTheme.cardSurface))
                }
            }

            // Column Bar Chart (every category bar colored directly)
            HStack(alignment: .bottom, spacing: 14) {
                ForEach(Array(chartBars.enumerated()), id: \.offset) { idx, bar in
                    let ratio = max(0.10, min(1.0, bar.ratio))
                    let isHighlighted = idx == activeIdx
                    VStack(spacing: 8) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(BrushTheme.cardSurface)
                                .frame(height: 112)

                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(bar.color.opacity(isHighlighted ? 1.0 : 0.82))

                                Canvas { context, size in
                                    let step: CGFloat = 8
                                    var y: CGFloat = -size.width
                                    while y < size.height + size.width {
                                        var p = Path()
                                        p.move(to: CGPoint(x: 0, y: y))
                                        p.addLine(to: CGPoint(x: size.width, y: y + size.width * 0.45))
                                        context.stroke(
                                            p,
                                            with: .color(Color.white.opacity(isHighlighted ? 0.26 : 0.14)),
                                            lineWidth: 1.8
                                        )
                                        y += step
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .frame(height: max(14, CGFloat(ratio) * 112))
                            .animation(.easeOut(duration: 0.35), value: bar.ratio)
                            .animation(.easeInOut(duration: 0.16), value: isHighlighted)
                        }

                        Text(bar.label)
                            .font(isHighlighted ? BrushFont.semibold(11) : BrushFont.medium(11))
                            .foregroundColor(isHighlighted ? BrushTheme.inkPrimary : BrushTheme.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onHover { inside in
                        hoveredBarIndex = inside ? idx : nil
                    }
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            state.selectedSection = bar.section
                        }
                    }
                }
            }
            .padding(.top, 2)
        }
        .bentoCard(cornerRadius: 18, padding: 18)
    }

    // MARK: - Card 2: Right Summary Stack (3 Clean Stacked KPIs)
    private var summaryStackCard: some View {
        let junkCount = (state.junkSummary?.systemJunk.count ?? 0) + (state.junkSummary?.developerJunk.count ?? 0)
        return VStack(alignment: .leading, spacing: 0) {
            SummaryStackRow(
                title: L10n.Nav.title(for: .junk, state.lang),
                value: state.junkSummary?.formattedTotal ?? "0 B",
                trendText: L10n.SmartCare.itemsFound(junkCount, state.lang),
                trendColor: BrushTheme.limeDeep
            ) {
                state.selectedSection = .junk
            }

            Divider().overlay(BrushTheme.subtleDivider).padding(.vertical, 12)

            SummaryStackRow(
                title: L10n.Nav.title(for: .orphaned, state.lang),
                value: ByteFormatter.format(state.totalOrphanedBytes),
                trendText: L10n.SmartCare.leftoverFolders(state.orphanedItems.count, state.lang),
                trendColor: Color(red: 0.85, green: 0.45, blue: 0.08)
            ) {
                state.selectedSection = .orphaned
            }

            Divider().overlay(BrushTheme.subtleDivider).padding(.vertical, 12)

            SummaryStackRow(
                title: L10n.Memory.available(state.lang) + " RAM",
                value: state.memoryStats.formattedAvailable,
                trendText: "\(state.memoryStats.usedPercentage)% \(L10n.Memory.used(state.lang))",
                trendColor: BrushTheme.limeDeep
            ) {
                state.selectedSection = .memory
            }
        }
        .bentoCard(cornerRadius: 18, padding: 18)
    }

    // MARK: - Card 3: Disk Storage Bar (ACRU Monthly Spending Limit style)
    private var storageLimitCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.lang == .id ? "Penggunaan Penyimpanan" : "Macintosh HD storage")
                        .font(BrushFont.semibold(14))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(state.lang == .id ? "Kapasitas disk aktif" : "Active volume capacity")
                        .font(BrushFont.regular(11.5))
                        .foregroundColor(BrushTheme.inkMuted)
                }
                Spacer()
                Button {
                    state.selectedSection = .junk
                } label: {
                    LucideIcon(.arrowUpRight, size: 15, strokeWidth: 1.8, color: BrushTheme.inkSecondary)
                }
                .buttonStyle(.plain)
            }

            HatchedProgressBar(progress: state.diskUsedRatio, tint: BrushTheme.lime, height: 22)

            HStack {
                Text(ByteFormatter.format(state.diskUsedBytes))
                    .font(BrushFont.semibold(12))
                    .foregroundColor(BrushTheme.inkPrimary)
                    .monospacedDigit()
                Text(state.lang == .id ? "terpakai" : "used")
                    .font(BrushFont.regular(11.5))
                    .foregroundColor(BrushTheme.inkMuted)
                Spacer()
                Text(ByteFormatter.format(state.diskTotalBytes))
                    .font(BrushFont.medium(12))
                    .foregroundColor(BrushTheme.inkSecondary)
                    .monospacedDigit()
            }
        }
        .bentoCard(cornerRadius: 18, padding: 18)
    }

    // MARK: - Card 4: Quick Tips & Safe Cleanup Card (ACRU Tips Mosaic style)
    private var quickTipsCard: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text(state.lang == .id ? "Optimalkan Mac dengan aman" : "Optimize your Mac safely")
                    .font(BrushFont.semibold(14))
                    .foregroundColor(BrushTheme.inkPrimary)

                Text(L10n.SmartCare.defaultSubtitle(state.lang))
                    .font(BrushFont.regular(11.5))
                    .foregroundColor(BrushTheme.inkSecondary)
                    .lineLimit(2)

                Spacer(minLength: 2)

                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        state.selectedSection = .network
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(state.lang == .id ? "Cek DNS & Speed Test" : "Check DNS & Speed Test")
                            .font(BrushFont.semibold(12))
                            .foregroundColor(BrushTheme.inkPrimary)
                        LucideIcon(.chevronRight, size: 13, strokeWidth: 2, color: BrushTheme.inkPrimary)
                    }
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 4)

            // Decorative 3x3 Lime/Yellow/Amber Mosaic (signature ACRU visual)
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Color.clear.frame(width: 18, height: 18)
                    Color.clear.frame(width: 18, height: 18)
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(BrushTheme.limeBright).frame(width: 18, height: 18)
                }
                HStack(spacing: 4) {
                    Color.clear.frame(width: 18, height: 18)
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(BrushTheme.lemon).frame(width: 18, height: 18)
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(BrushTheme.lime).frame(width: 18, height: 18)
                }
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(BrushTheme.amber.opacity(0.85)).frame(width: 18, height: 18)
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(BrushTheme.limeBright).frame(width: 18, height: 18)
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(BrushTheme.limeDeep.opacity(0.85)).frame(width: 18, height: 18)
                }
            }
        }
        .frame(minHeight: 96)
        .bentoCard(cornerRadius: 18, padding: 18)
    }

    // MARK: - Card 5: Junk Breakdown Analysis (ACRU Cost Analysis style)
    private var breakdownAnalysisCard: some View {
        let total = max(UInt64(1), state.totalReclaimableBytes)
        let rows: [(name: String, bytes: UInt64, color: Color)] = [
            (state.lang == .id ? "Cache Developer" : "Developer Junk", devBytes, BrushTheme.limeDeep),
            (state.lang == .id ? "Cache Sistem" : "System Caches", sysCacheBytes, BrushTheme.lime),
            (state.lang == .id ? "Log & Installer" : "Logs & Installers", logsAndInstallersBytes, BrushTheme.lemon),
            (state.lang == .id ? "File Sisa Aplikasi" : "Orphaned Leftovers", orphanBytes, BrushTheme.amber)
        ]

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.lang == .id ? "Analisis Sampah" : "Junk analysis")
                        .font(BrushFont.semibold(14))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(state.lang == .id ? "Rincian ruang bisa dibersihkan" : "Reclaimable overview")
                        .font(BrushFont.regular(11))
                        .foregroundColor(BrushTheme.inkMuted)
                }
                Spacer()
            }

            Text(ByteFormatter.format(state.totalReclaimableBytes))
                .font(BrushFont.bold(22))
                .foregroundColor(BrushTheme.inkPrimary)
                .monospacedDigit()

            // Multi-segment pill bar (proportional widths via GeometryReader)
            GeometryReader { geo in
                let totalSpacing: CGFloat = CGFloat(max(0, rows.count - 1)) * 3
                let usableW = max(20, geo.size.width - totalSpacing)
                HStack(spacing: 3) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        let frac = state.totalReclaimableBytes > 0
                            ? max(0.06, Double(row.bytes) / Double(total))
                            : 0.25
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(row.bytes > 0 ? row.color : BrushTheme.cardSurface)
                            .frame(width: max(8, usableW * CGFloat(frac)))
                    }
                }
            }
            .frame(height: 16)

            VStack(spacing: 7) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    let pct = state.totalReclaimableBytes > 0 ? Int((Double(row.bytes) / Double(total) * 100.0).rounded()) : 0
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(row.color)
                            .frame(width: 9, height: 9)
                        Text(row.name)
                            .font(BrushFont.regular(11.5))
                            .foregroundColor(BrushTheme.inkSecondary)
                            .lineLimit(1)
                        Spacer()
                        Text("\(pct)%")
                            .font(BrushFont.semibold(11.5))
                            .foregroundColor(BrushTheme.inkPrimary)
                            .monospacedDigit()
                    }
                }
            }
        }
        .bentoCard(cornerRadius: 18, padding: 18)
    }

    // MARK: - Card 6: Semicircle Mac Health Gauge (ACRU Financial Health style)
    private var healthGaugeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.lang == .id ? "Kesehatan Mac" : "Mac health")
                        .font(BrushFont.semibold(14))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(state.lang == .id ? "Status saat ini" : "Current status")
                        .font(BrushFont.regular(11))
                        .foregroundColor(BrushTheme.inkMuted)
                }
                Spacer()
                Text(state.lang == .id ? "Live" : "Live")
                    .font(BrushFont.medium(10.5))
                    .foregroundColor(BrushTheme.inkSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(BrushTheme.cardSurface))
            }

            Text(ByteFormatter.format(state.diskAvailableBytes))
                .font(BrushFont.bold(22))
                .foregroundColor(BrushTheme.inkPrimary)
                .monospacedDigit()

            SemicircleHealthGauge(
                score: macHealthScore,
                subtitle: state.lang == .id ? "Skor performa Mac" : "System health score"
            )
            .frame(height: 112)

            Text(state.lang == .id
                 ? "Dihitung dari ruang disk kosong, ketersediaan RAM, dan sampah sistem."
                 : "Based on free storage, live RAM pressure, and cleanable caches.")
                .font(BrushFont.regular(10.5))
                .foregroundColor(BrushTheme.inkMuted)
                .lineLimit(2)
        }
        .bentoCard(cornerRadius: 18, padding: 18)
    }

    // MARK: - Card 7: Quick Actions / Modules (ACRU Goal Tracker style)
    private var quickActionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(state.lang == .id ? "Aksi Cepat" : "Quick actions")
                    .font(BrushFont.semibold(14))
                    .foregroundColor(BrushTheme.inkPrimary)
                Spacer()
                Text("\(state.installedApps.count) \(state.lang == .id ? "Apps" : "Apps")")
                    .font(BrushFont.medium(10.5))
                    .foregroundColor(BrushTheme.inkSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(BrushTheme.cardSurface))
            }

            VStack(spacing: 10) {
                QuickModuleRow(
                    icon: .sparkles,
                    title: L10n.Nav.title(for: .junk, state.lang),
                    subtitle: state.junkSummary?.formattedTotal ?? "0 B",
                    progress: min(1.0, Double(state.junkSummary?.totalCombinedBytes ?? 0) / Double(2 * 1024 * 1024 * 1024)),
                    tint: BrushTheme.lime
                ) {
                    state.selectedSection = .junk
                }

                QuickModuleRow(
                    icon: .cpu,
                    title: L10n.Nav.title(for: .memory, state.lang),
                    subtitle: "\(state.memoryStats.usedPercentage)% \(L10n.Memory.used(state.lang))",
                    progress: state.memoryStats.usedRatio,
                    tint: BrushTheme.limeBright
                ) {
                    state.selectedSection = .memory
                }

                QuickModuleRow(
                    icon: .package,
                    title: L10n.Nav.title(for: .uninstaller, state.lang),
                    subtitle: "\(state.installedApps.count) \(L10n.SmartCare.installedBundles(state.lang))",
                    progress: 0.65,
                    tint: BrushTheme.amber
                ) {
                    state.selectedSection = .uninstaller
                }

                QuickModuleRow(
                    icon: .globe,
                    title: L10n.Nav.title(for: .network, state.lang),
                    subtitle: state.networkInfo?.pingMs.map { String(format: "Ping %.0f ms", $0) } ?? "DNS & Speed Test",
                    progress: 0.8,
                    tint: BrushTheme.sky
                ) {
                    state.selectedSection = .network
                }
            }
        }
        .bentoCard(cornerRadius: 18, padding: 18)
    }
}

private struct ChartLegendDot: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(color)
                .frame(width: 9, height: 9)
            Text(label)
                .font(BrushFont.regular(11))
                .foregroundColor(BrushTheme.inkSecondary)
        }
    }
}

private struct SummaryStackRow: View {
    let title: String
    let value: String
    let trendText: String
    let trendColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(BrushFont.regular(12))
                        .foregroundColor(BrushTheme.inkSecondary)
                    Spacer()
                    LucideIcon(.chevronRight, size: 13, strokeWidth: 1.8, color: BrushTheme.inkMuted)
                }
                Text(value)
                    .font(BrushFont.bold(20))
                    .foregroundColor(BrushTheme.inkPrimary)
                    .monospacedDigit()
                Text(trendText)
                    .font(BrushFont.medium(11))
                    .foregroundColor(trendColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct QuickModuleRow: View {
    let icon: LucideIconName
    let title: String
    let subtitle: String
    let progress: Double
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                LucideBadgeView(icon: icon, tint: BrushTheme.inkPrimary, background: BrushTheme.cardSurface, size: 32)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(title)
                            .font(BrushFont.semibold(12))
                            .foregroundColor(BrushTheme.inkPrimary)
                            .lineLimit(1)
                        Spacer()
                        Text(subtitle)
                            .font(BrushFont.medium(10.5))
                            .foregroundColor(BrushTheme.inkSecondary)
                            .monospacedDigit()
                            .lineLimit(1)
                    }
                    HatchedProgressBar(progress: max(0.12, progress), tint: tint, height: 7)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
