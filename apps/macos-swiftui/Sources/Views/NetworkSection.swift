import SwiftUI
import AppKit

public struct NetworkSection: View {
    @ObservedObject var state: AppState
    @State private var copiedValue: String? = nil

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Section Header
            HStack(alignment: .center, spacing: 14) {
                LucideBadgeView(
                    icon: .globe,
                    tint: BrushTheme.inkPrimary,
                    background: Color.white,
                    size: 42
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Network.title(state.lang))
                        .font(BrushFont.bold(20))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(L10n.Network.subtitle(state.lang))
                        .font(BrushFont.regular(12.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                }

                Spacer()

                HStack(spacing: 10) {
                    Button {
                        Task { await state.refreshNetworkInfo() }
                    } label: {
                        HStack(spacing: 5) {
                            if state.isLoadingNetworkInfo {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                LucideIcon(.refreshCw, size: 12.5, strokeWidth: 2, color: BrushTheme.inkPrimary)
                            }
                            Text(L10n.Common.refresh(state.lang))
                        }
                    }
                    .buttonStyle(GlassButtonStyle())
                    .disabled(state.isLoadingNetworkInfo || state.isFlushingDNS)

                    Button {
                        Task { await state.flushDNS() }
                    } label: {
                        HStack(spacing: 6) {
                            if state.isFlushingDNS {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                LucideIcon(.zap, size: 14, strokeWidth: 2, color: state.isFlushingDNS ? BrushTheme.inkMuted : .white)
                            }
                            Text(L10n.Network.flushDNSButton(state.lang))
                        }
                    }
                    .buttonStyle(GradientPillButtonStyle())
                    .disabled(state.isFlushingDNS)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            if let fb = state.dnsFlushFeedback {
                HStack(spacing: 10) {
                    LucideIcon(
                        fb.success ? .checkCircle2 : .alertTriangle,
                        size: 15,
                        strokeWidth: 2,
                        color: fb.success ? BrushTheme.limeDeep : Color(red: 0.84, green: 0.45, blue: 0.08)
                    )
                    Text(fb.message)
                        .font(BrushFont.medium(12))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Spacer()
                    Button {
                        state.dnsFlushFeedback = nil
                    } label: {
                        LucideIcon(.x, size: 12, strokeWidth: 2, color: BrushTheme.inkMuted)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder((fb.success ? BrushTheme.lime : BrushTheme.amber).opacity(0.55), lineWidth: 1)
                )
                .padding(.horizontal, 24)
            }

            if let info = state.networkInfo {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        // 4 Key Network Bento Cards
                        HStack(spacing: 12) {
                            NetworkMetricTile(
                                title: L10n.Network.connectionLabel(state.lang),
                                value: info.connectionType,
                                subtitle: info.isConnected
                                    ? "\(L10n.Network.connected(state.lang)) • \(info.interfaceName)"
                                    : L10n.Network.offline(state.lang),
                                icon: info.connectionType.localizedCaseInsensitiveContains("wi-fi") ? .wifi : .globe,
                                accent: info.isConnected ? BrushTheme.limeDeep : Color(red: 0.84, green: 0.45, blue: 0.08)
                            )

                            NetworkMetricTile(
                                title: L10n.Network.localIPLabel(state.lang),
                                value: info.localIP ?? "—",
                                subtitle: info.gatewayIP.map { L10n.Network.gatewayPrefix($0, state.lang) } ?? info.interfaceName,
                                icon: .monitor,
                                accent: BrushTheme.sky,
                                copyableValue: info.localIP,
                                copiedValue: $copiedValue,
                                lang: state.lang
                            )

                            NetworkMetricTile(
                                title: L10n.Network.publicIPLabel(state.lang),
                                value: info.publicIP ?? "—",
                                subtitle: info.ispName ?? (info.isConnected ? "IPv4" : L10n.Network.offline(state.lang)),
                                icon: .globe,
                                accent: BrushTheme.indigo,
                                copyableValue: info.publicIP,
                                copiedValue: $copiedValue,
                                lang: state.lang
                            )

                            NetworkMetricTile(
                                title: L10n.Network.pingLabel(state.lang),
                                value: info.pingMs.map { String(format: "%.1f ms", $0) } ?? "—",
                                subtitle: pingSubtitle(for: info),
                                icon: .activity,
                                accent: pingColor(for: info.pingMs)
                            )
                        }

                        // Compact Active DNS Strip
                        HStack(spacing: 10) {
                            HStack(spacing: 7) {
                                LucideIcon(.server, size: 13.5, strokeWidth: 1.8, color: BrushTheme.inkSecondary)
                                Text(L10n.Network.dnsSectionTitle(state.lang))
                                    .font(BrushFont.semibold(12))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                    .fixedSize()
                            }

                            if info.dnsServers.isEmpty {
                                HStack(spacing: 6) {
                                    LucideIcon(.alertTriangle, size: 13, strokeWidth: 1.8, color: BrushTheme.amber)
                                    Text(L10n.Network.noDnsFound(state.lang))
                                        .font(BrushFont.regular(11.5))
                                        .foregroundColor(BrushTheme.inkSecondary)
                                        .lineLimit(1)
                                }
                            } else {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(Array(info.dnsServers.enumerated()), id: \.offset) { idx, server in
                                            Button {
                                                copyToClipboard(server)
                                            } label: {
                                                HStack(spacing: 6) {
                                                    if idx == 0 {
                                                        Circle()
                                                            .fill(BrushTheme.lime)
                                                            .frame(width: 6, height: 6)
                                                    }
                                                    Text(server)
                                                        .font(BrushFont.mono(11.5, weight: .regular))
                                                        .foregroundColor(BrushTheme.inkPrimary)

                                                    if let provider = NetworkInfo.dnsProviderLabel(for: server) {
                                                        Text(provider)
                                                            .font(BrushFont.regular(10))
                                                            .foregroundColor(BrushTheme.inkMuted)
                                                    }

                                                    LucideIcon(
                                                        copiedValue == server ? .check : .copy,
                                                        size: 10.5,
                                                        strokeWidth: 1.8,
                                                        color: copiedValue == server ? BrushTheme.limeDeep : BrushTheme.inkMuted
                                                    )
                                                }
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 5)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                        .fill(BrushTheme.cardSurface)
                                                )
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                        .strokeBorder(
                                                            copiedValue == server ? BrushTheme.lime.opacity(0.5) : BrushTheme.cardBorder,
                                                            lineWidth: 1
                                                        )
                                                )
                                            }
                                            .buttonStyle(.plain)
                                            .help(copiedValue == server ? L10n.Network.copied(state.lang) : L10n.Network.copy(state.lang))
                                        }
                                    }
                                }
                            }

                            Spacer(minLength: 0)

                            Text("\(info.dnsServers.count) DNS")
                                .font(BrushFont.medium(10.5))
                                .foregroundColor(BrushTheme.inkSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(BrushTheme.cardSurface))
                                .fixedSize()
                        }
                        .bentoCard(cornerRadius: 14, padding: 11)

                        // Speed Test Card with Animated Speedometer & Provider Info
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(alignment: .center) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.Network.speedTestTitle(state.lang))
                                        .font(BrushFont.semibold(14))
                                        .foregroundColor(BrushTheme.inkPrimary)
                                    Text(L10n.Network.speedTestSubtitle(state.lang))
                                        .font(BrushFont.regular(11.5))
                                        .foregroundColor(BrushTheme.inkMuted)
                                }

                                Spacer()

                                Button {
                                    Task { await state.runSpeedTest() }
                                } label: {
                                    HStack(spacing: 6) {
                                        if state.isRunningSpeedTest {
                                            ProgressView()
                                                .controlSize(.small)
                                                .tint(.white)
                                        } else {
                                            LucideIcon(.gauge, size: 14, strokeWidth: 2, color: (state.isRunningSpeedTest || state.isFlushingDNS) ? BrushTheme.inkMuted : .white)
                                        }
                                        Text(
                                            state.isRunningSpeedTest
                                                ? L10n.Network.testingSpeed(state.lang)
                                                : (state.speedTestResult != nil
                                                    ? L10n.Network.testAgain(state.lang)
                                                    : L10n.Network.startSpeedTest(state.lang))
                                        )
                                    }
                                }
                                .buttonStyle(GradientPillButtonStyle())
                                .disabled(state.isRunningSpeedTest || state.isFlushingDNS)
                            }

                            // Provider Info Strip (Your ISP + Test Server Provider)
                            HStack(spacing: 10) {
                                HStack(spacing: 9) {
                                    LucideBadgeView(icon: .wifi, tint: BrushTheme.limeDeep, background: BrushTheme.lime.opacity(0.14), size: 30)
                                    VStack(alignment: .leading, spacing: 1.5) {
                                        Text(L10n.Network.yourProviderLabel(state.lang))
                                            .font(BrushFont.regular(10.5))
                                            .foregroundColor(BrushTheme.inkMuted)
                                        Text(info.ispName ?? L10n.Network.unknownProvider(state.lang))
                                            .font(BrushFont.semibold(12))
                                            .foregroundColor(BrushTheme.inkPrimary)
                                            .lineLimit(1)
                                        if let loc = info.ispLocation, !loc.isEmpty {
                                            Text(loc)
                                                .font(BrushFont.regular(10.5))
                                                .foregroundColor(BrushTheme.inkSecondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(BrushTheme.cardSurface))

                                HStack(spacing: 9) {
                                    LucideBadgeView(icon: .server, tint: BrushTheme.sky, background: BrushTheme.sky.opacity(0.12), size: 30)
                                    VStack(alignment: .leading, spacing: 1.5) {
                                        Text(L10n.Network.testProviderLabel(state.lang))
                                            .font(BrushFont.regular(10.5))
                                            .foregroundColor(BrushTheme.inkMuted)
                                        Text(
                                            state.selectedSpeedTestServer.isAuto
                                                ? L10n.Network.autoNearestServer(state.lang)
                                                : "\(state.selectedSpeedTestServer.name) • \(state.selectedSpeedTestServer.provider)"
                                        )
                                        .font(BrushFont.semibold(12))
                                        .foregroundColor(BrushTheme.inkPrimary)
                                        .lineLimit(1)
                                        Text(
                                            state.selectedSpeedTestServer.isAuto
                                                ? (state.speedTestResult?.testServer ?? "Apple NetworkQuality CDN")
                                                : state.selectedSpeedTestServer.pingHost
                                        )
                                        .font(BrushFont.mono(10, weight: .regular))
                                        .foregroundColor(BrushTheme.inkSecondary)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    }
                                    Spacer(minLength: 6)

                                    Menu {
                                        ForEach(SpeedTestServer.presets) { server in
                                            if server.id == "cloudflare" {
                                                Divider()
                                            }
                                            Button {
                                                state.selectedSpeedTestServer = server
                                                state.speedTestError = nil
                                            } label: {
                                                let title = server.isAuto
                                                    ? "\(L10n.Network.autoNearestServer(state.lang)) — Apple CDN"
                                                    : "\(server.name) — \(server.provider)"
                                                if state.selectedSpeedTestServer == server {
                                                    Label(title, systemImage: "checkmark")
                                                } else {
                                                    Text(title)
                                                }
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 5) {
                                            Text(L10n.Network.changeServerHint(state.lang))
                                                .font(BrushFont.medium(11))
                                                .foregroundColor(BrushTheme.inkPrimary)
                                                .lineLimit(1)
                                            LucideIcon(.chevronUpDown, size: 11.5, strokeWidth: 1.9, color: BrushTheme.inkSecondary)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white))
                                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(BrushTheme.cardBorder, lineWidth: 1))
                                    }
                                    .menuStyle(.borderlessButton)
                                    .fixedSize()
                                    .disabled(state.isRunningSpeedTest)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(BrushTheme.cardSurface))
                            }

                            // Sequential Stage Indicator Strip (1. Ping -> 2. Download -> 3. Upload)
                            HStack(spacing: 8) {
                                SpeedStagePill(
                                    step: "1",
                                    label: L10n.Network.pingLabel(state.lang),
                                    isActive: state.speedTestStage == .ping,
                                    isDone: state.speedTestStage == .download || state.speedTestStage == .upload || state.speedTestStage == .completed,
                                    accent: BrushTheme.indigo
                                )
                                LucideIcon(.chevronRight, size: 12, strokeWidth: 1.8, color: BrushTheme.inkMuted)
                                SpeedStagePill(
                                    step: "2",
                                    label: L10n.Network.downloadLabel(state.lang),
                                    isActive: state.speedTestStage == .download,
                                    isDone: state.speedTestStage == .upload || state.speedTestStage == .completed,
                                    accent: BrushTheme.limeDeep
                                )
                                LucideIcon(.chevronRight, size: 12, strokeWidth: 1.8, color: BrushTheme.inkMuted)
                                SpeedStagePill(
                                    step: "3",
                                    label: L10n.Network.uploadLabel(state.lang),
                                    isActive: state.speedTestStage == .upload,
                                    isDone: state.speedTestStage == .completed,
                                    accent: BrushTheme.sky
                                )
                                Spacer()
                            }

                            // Speedometer + Live/Final Stats Layout
                            HStack(alignment: .center, spacing: 18) {
                                SpeedometerGaugeView(
                                    mbps: displayedGaugeMbps,
                                    phaseText: displayedGaugePhase,
                                    isRunning: state.isRunningSpeedTest,
                                    isUploadStage: state.speedTestStage == .upload
                                )
                                .frame(width: 240, height: 175)

                                VStack(alignment: .leading, spacing: 10) {
                                    if let err = state.speedTestError {
                                        HStack(spacing: 8) {
                                            LucideIcon(.alertTriangle, size: 15, strokeWidth: 2, color: Color(red: 0.84, green: 0.45, blue: 0.08))
                                            Text(err)
                                                .font(BrushFont.regular(12))
                                                .foregroundColor(BrushTheme.inkPrimary)
                                            Spacer()
                                        }
                                        .padding(12)
                                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(BrushTheme.amber.opacity(0.14)))
                                    }

                                    HStack(spacing: 10) {
                                        SpeedStatBox(
                                            title: L10n.Network.downloadLabel(state.lang),
                                            value: downloadDisplayValue,
                                            icon: .arrowDownCircle,
                                            accent: BrushTheme.limeDeep,
                                            isHighlighted: state.speedTestStage == .download
                                        )

                                        SpeedStatBox(
                                            title: L10n.Network.uploadLabel(state.lang),
                                            value: uploadDisplayValue,
                                            icon: .arrowUpCircle,
                                            accent: BrushTheme.sky,
                                            isHighlighted: state.speedTestStage == .upload
                                        )
                                    }

                                    SpeedStatBox(
                                        title: L10n.Network.latencyLabel(state.lang),
                                        value: latencyDisplayValue(info: info),
                                        subtitle: (state.speedTestResult?.responsivenessRPM ?? 0) > 0
                                            ? L10n.Network.responsivenessTag(state.speedTestResult!.responsivenessRPM, state.lang)
                                            : (state.isRunningSpeedTest ? state.speedTestPhase : L10n.Network.speedTestReadyHint(state.lang)),
                                        icon: .clock,
                                        accent: BrushTheme.indigo,
                                        isHighlighted: state.speedTestStage == .ping
                                    )
                                }
                                .frame(maxWidth: .infinity)
                            }

                            // Compact Icon-Centric Activity Recommendations (5-star ratings)
                            if let result = state.speedTestResult, !state.isRunningSpeedTest {
                                Divider()
                                    .overlay(BrushTheme.subtleDivider)
                                    .padding(.vertical, 2)

                                HStack(spacing: 10) {
                                    ActivityRecommendationTile(
                                        icon: .gamepad2,
                                        title: L10n.Network.recGameTitle(state.lang),
                                        tooltip: L10n.Network.recGameDetail(rating: result.gamingRating, state.lang),
                                        rating: result.gamingRating
                                    )

                                    ActivityRecommendationTile(
                                        icon: .globe,
                                        title: L10n.Network.recBrowsingTitle(state.lang),
                                        tooltip: L10n.Network.recBrowsingDetail(rating: result.browsingRating, state.lang),
                                        rating: result.browsingRating
                                    )

                                    ActivityRecommendationTile(
                                        icon: .monitor,
                                        title: L10n.Network.recStreamTitle(state.lang),
                                        tooltip: L10n.Network.recStreamDetail(rating: result.streamingRating, state.lang),
                                        rating: result.streamingRating
                                    )

                                    ActivityRecommendationTile(
                                        icon: .video,
                                        title: L10n.Network.recVideoCallTitle(state.lang),
                                        tooltip: L10n.Network.recVideoCallDetail(rating: result.videoCallRating, state.lang),
                                        rating: result.videoCallRating
                                    )
                                }
                            }
                        }
                        .bentoCard(cornerRadius: 18, padding: 16)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                }
            } else {
                VStack(spacing: 12) {
                    ProgressView()
                    Text(L10n.Network.loadingNetwork(state.lang))
                        .font(BrushFont.regular(13))
                        .foregroundColor(BrushTheme.inkSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            if state.networkInfo == nil {
                await state.refreshNetworkInfo()
            }
        }
    }

    private var displayedGaugeMbps: Double {
        (state.speedTestStage == .download || state.speedTestStage == .upload) ? state.liveSpeedMbps : 0
    }

    private var downloadDisplayValue: String {
        switch state.speedTestStage {
        case .download, .upload:
            return String(format: "%.1f Mbps", state.liveDownloadMbps)
        case .completed:
            return state.speedTestResult?.formattedDownload ?? "—"
        case .ping:
            return "—"
        case .idle:
            return state.speedTestResult?.formattedDownload ?? "—"
        }
    }

    private var uploadDisplayValue: String {
        switch state.speedTestStage {
        case .upload:
            return String(format: "%.1f Mbps", state.liveUploadMbps)
        case .completed:
            return state.speedTestResult?.formattedUpload ?? "—"
        case .ping, .download:
            return "—"
        case .idle:
            return state.speedTestResult?.formattedUpload ?? "—"
        }
    }

    private func latencyDisplayValue(info: NetworkInfo) -> String {
        if let liveLat = state.liveLatencyMs {
            return String(format: "%.1f ms", liveLat)
        }
        if let res = state.speedTestResult {
            return res.formattedLatency
        }
        if state.speedTestStage == .ping {
            return "..."
        }
        return info.pingMs.map { String(format: "%.1f ms", $0) } ?? "—"
    }

    private var displayedGaugePhase: String {
        if state.isRunningSpeedTest {
            return state.speedTestPhase.isEmpty ? L10n.Network.phaseConnecting(state.lang) : state.speedTestPhase
        }
        if state.speedTestResult != nil {
            return L10n.Network.phaseComplete(state.lang)
        }
        return L10n.Network.phaseReady(state.lang)
    }

    private func pingSubtitle(for info: NetworkInfo) -> String {
        guard let ms = info.pingMs else {
            return info.isConnected ? info.pingTarget : L10n.Network.offline(state.lang)
        }
        return "\(L10n.Network.pingQuality(ms, state.lang)) • \(info.pingTarget)"
    }

    private func pingColor(for ms: Double?) -> Color {
        guard let ms else { return BrushTheme.amber }
        if ms < 30 { return BrushTheme.limeDeep }
        if ms < 80 { return BrushTheme.sky }
        if ms < 150 { return Color(red: 0.84, green: 0.45, blue: 0.08) }
        return BrushTheme.coral
    }

    private func copyToClipboard(_ value: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
        copiedValue = value
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if copiedValue == value {
                copiedValue = nil
            }
        }
    }
}

private struct NetworkMetricTile: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: LucideIconName
    let accent: Color
    var copyableValue: String? = nil
    var copiedValue: Binding<String?>? = nil
    var lang: ResolvedLanguage = .en

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                LucideIcon(icon, size: 14, strokeWidth: 1.9, color: accent)
                Text(title)
                    .font(BrushFont.medium(11))
                    .foregroundColor(BrushTheme.inkSecondary)
                    .lineLimit(1)
                Spacer(minLength: 2)
                if let copyVal = copyableValue, !copyVal.isEmpty {
                    let isCopied = copiedValue?.wrappedValue == copyVal
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(copyVal, forType: .string)
                        copiedValue?.wrappedValue = copyVal
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            if copiedValue?.wrappedValue == copyVal {
                                copiedValue?.wrappedValue = nil
                            }
                        }
                    } label: {
                        LucideIcon(
                            isCopied ? .check : .copy,
                            size: 11.5,
                            strokeWidth: 1.9,
                            color: isCopied ? BrushTheme.limeDeep : BrushTheme.inkMuted
                        )
                    }
                    .buttonStyle(.plain)
                    .help(isCopied ? L10n.Network.copied(lang) : L10n.Network.copy(lang))
                }
            }

            Text(value)
                .font(BrushFont.bold(16))
                .foregroundColor(BrushTheme.inkPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(subtitle)
                .font(BrushFont.regular(10.5))
                .foregroundColor(BrushTheme.inkMuted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bentoCard(cornerRadius: 16, padding: 14)
    }
}

private struct ActivityRecommendationTile: View {
    let icon: LucideIconName
    let title: String
    let tooltip: String
    let rating: Int // 1...5

    private var ratingColor: Color {
        if rating >= 4 { return BrushTheme.limeDeep }
        if rating == 3 { return Color(red: 0.84, green: 0.48, blue: 0.08) }
        return BrushTheme.coral
    }

    private var ratingTintBg: Color {
        if rating >= 4 { return BrushTheme.lime.opacity(0.14) }
        if rating == 3 { return BrushTheme.amber.opacity(0.16) }
        return BrushTheme.coral.opacity(0.14)
    }

    var body: some View {
        HStack(spacing: 10) {
            LucideBadgeView(icon: icon, tint: ratingColor, background: ratingTintBg, size: 32)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text(title)
                        .font(BrushFont.medium(11.5))
                        .foregroundColor(BrushTheme.inkPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text("\(rating)/5")
                        .font(BrushFont.semibold(10))
                        .foregroundColor(ratingColor)
                        .monospacedDigit()
                }

                HStack(spacing: 3) {
                    ForEach(1...5, id: \.self) { starIndex in
                        let filled = starIndex <= rating
                        ZStack {
                            if filled {
                                LucideStarFillShape()
                                    .fill(ratingColor)
                                    .frame(width: 11, height: 11)
                            }
                            LucideIcon(
                                .star,
                                size: 11,
                                strokeWidth: 1.5,
                                color: filled ? ratingColor : BrushTheme.inkMuted.opacity(0.42)
                            )
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(BrushTheme.cardSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(BrushTheme.cardBorder, lineWidth: 1)
        )
        .help("\(title): \(tooltip)")
    }
}

private struct LucideStarFillShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24.0
        let sy = rect.height / 24.0
        let pts: [(CGFloat, CGFloat)] = [
            (12, 2.5), (14.9, 8.4), (21.4, 9.3), (16.7, 13.9),
            (17.8, 20.4), (12, 17.3), (6.2, 20.4), (7.3, 13.9),
            (2.6, 9.3), (9.1, 8.4)
        ]
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + pts[0].0 * sx, y: rect.minY + pts[0].1 * sy))
        for pt in pts.dropFirst() {
            p.addLine(to: CGPoint(x: rect.minX + pt.0 * sx, y: rect.minY + pt.1 * sy))
        }
        p.closeSubpath()
        return p
    }
}

private struct SpeedStagePill: View {
    let step: String
    let label: String
    let isActive: Bool
    let isDone: Bool
    let accent: Color

    var body: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(isDone ? BrushTheme.lime : (isActive ? accent : BrushTheme.cardBorder))
                    .frame(width: 17, height: 17)
                if isDone {
                    LucideIcon(.check, size: 10, strokeWidth: 2.2, color: .white)
                } else {
                    Text(step)
                        .font(BrushFont.semibold(9.5))
                        .foregroundColor(isActive ? .white : BrushTheme.inkSecondary)
                }
            }
            Text(label)
                .font(isActive ? BrushFont.semibold(11) : BrushFont.medium(11))
                .foregroundColor(isActive ? BrushTheme.inkPrimary : (isDone ? BrushTheme.limeDeep : BrushTheme.inkMuted))
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(isActive ? accent.opacity(0.12) : (isDone ? BrushTheme.lime.opacity(0.10) : BrushTheme.cardSurface))
        )
        .overlay(
            Capsule()
                .strokeBorder(isActive ? accent.opacity(0.45) : Color.clear, lineWidth: 1)
        )
    }
}

private struct SpeedometerGaugeView: View {
    let mbps: Double
    let phaseText: String
    let isRunning: Bool
    var isUploadStage: Bool = false

    @State private var pulse = false

    private let tickStops: [Double] = [0, 10, 25, 50, 100, 250, 500]
    private let startAngleDeg: Double = 155
    private let sweepAngleDeg: Double = 230

    /// Smooth piecewise non-linear mapping so low and gigabit speeds both animate vividly.
    private var normalizedProgress: Double {
        let clamped = max(0, mbps)
        if clamped <= 0 { return 0 }
        for i in 0..<(tickStops.count - 1) {
            let low = tickStops[i]
            let high = tickStops[i + 1]
            if clamped <= high {
                let segStart = Double(i) / Double(tickStops.count - 1)
                let segWidth = 1.0 / Double(tickStops.count - 1)
                let localFrac = (clamped - low) / (high - low)
                return segStart + localFrac * segWidth
            }
        }
        return 1.0
    }

    private var needleAngleDeg: Double {
        startAngleDeg + normalizedProgress * sweepAngleDeg
    }

    var body: some View {
        ZStack {
            // Track, Ticks & Active Arc
            GeometryReader { geo in
                let center = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.62)
                let radius = min(geo.size.width * 0.43, geo.size.height * 0.56)

                ZStack {
                    // Background Arc Track
                    SpeedArcShape(startAngle: .degrees(startAngleDeg), endAngle: .degrees(startAngleDeg + sweepAngleDeg))
                        .stroke(BrushTheme.cardSurface, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .frame(width: radius * 2, height: radius * 2)
                        .position(center)

                    // Active Animated Gradient Arc (LinearGradient + clamped trim prevents 360° wrap seam & overshoot)
                    SpeedArcShape(
                        startAngle: .degrees(startAngleDeg),
                        endAngle: .degrees(startAngleDeg + sweepAngleDeg)
                    )
                    .trim(from: 0, to: CGFloat(max(0, min(1, normalizedProgress))))
                    .stroke(
                        LinearGradient(
                            colors: isUploadStage
                                ? [Color(red: 0.42, green: 0.80, blue: 0.98), BrushTheme.sky, BrushTheme.indigo]
                                : [BrushTheme.lemon, BrushTheme.limeBright, BrushTheme.lime, BrushTheme.limeDeep],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .opacity(normalizedProgress > 0.002 ? 1 : 0)
                    .frame(width: radius * 2, height: radius * 2)
                    .position(center)
                    .animation(.spring(response: 0.36, dampingFraction: 0.94), value: normalizedProgress)
                    .animation(.easeInOut(duration: 0.2), value: isUploadStage)

                    // Tick Marks & Labels
                    ForEach(Array(tickStops.enumerated()), id: \.offset) { idx, value in
                        let frac = Double(idx) / Double(tickStops.count - 1)
                        let deg = startAngleDeg + frac * sweepAngleDeg
                        let rad = deg * .pi / 180.0
                        let labelRadius = radius - 22

                        Text(value >= 500 ? "500+" : "\(Int(value))")
                            .font(BrushFont.regular(9))
                            .foregroundColor(BrushTheme.inkMuted)
                            .position(
                                x: center.x + cos(rad) * labelRadius,
                                y: center.y + sin(rad) * labelRadius
                            )
                    }

                    // Animated Needle
                    ZStack {
                        Capsule()
                            .fill(BrushTheme.inkPrimary)
                            .frame(width: radius - 26, height: 3.2)
                            .offset(x: (radius - 26) / 2)
                            .rotationEffect(.degrees(needleAngleDeg))
                            .animation(.spring(response: 0.36, dampingFraction: 0.94), value: needleAngleDeg)

                        if isRunning {
                            Circle()
                                .stroke(BrushTheme.lime.opacity(pulse ? 0.0 : 0.65), lineWidth: 2)
                                .frame(width: pulse ? 30 : 14, height: pulse ? 30 : 14)
                                .animation(.easeOut(duration: 1.1).repeatForever(autoreverses: false), value: pulse)
                        }

                        Circle()
                            .fill(BrushTheme.inkPrimary)
                            .frame(width: 12, height: 12)
                        Circle()
                            .fill(BrushTheme.limeBright)
                            .frame(width: 5, height: 5)
                    }
                    .position(center)
                }
            }

            // Bottom Center Speed Readout
            VStack(spacing: 1) {
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(String(format: "%.1f", mbps))
                        .font(BrushFont.bold(22))
                        .foregroundColor(BrushTheme.inkPrimary)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.easeOut(duration: 0.2), value: mbps)
                    Text("Mbps")
                        .font(BrushFont.medium(10.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                }

                Text(phaseText)
                    .font(BrushFont.medium(10.5))
                    .foregroundColor(isRunning ? BrushTheme.limeDeep : BrushTheme.inkMuted)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 2.5)
                    .background(Capsule().fill(isRunning ? BrushTheme.lime.opacity(0.14) : BrushTheme.cardSurface))
            }
            .padding(.bottom, 2)
        }
        .onAppear {
            pulse = isRunning
        }
        .onChange(of: isRunning) { running in
            pulse = running
        }
    }
}

private struct SpeedArcShape: Shape {
    var startAngle: Angle
    var endAngle: Angle

    var animatableData: Double {
        get { endAngle.degrees }
        set { endAngle = .degrees(newValue) }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        path.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        return path
    }
}

private struct SpeedStatBox: View {
    let title: String
    let value: String
    var subtitle: String? = nil
    let icon: LucideIconName
    let accent: Color
    var isHighlighted: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                LucideIcon(icon, size: 14, strokeWidth: 1.9, color: accent)
                Text(title)
                    .font(BrushFont.medium(11.5))
                    .foregroundColor(BrushTheme.inkSecondary)
            }

            Text(value)
                .font(BrushFont.bold(19))
                .foregroundColor(BrushTheme.inkPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            if let subtitle {
                Text(subtitle)
                    .font(BrushFont.semibold(10.5))
                    .foregroundColor(accent)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isHighlighted ? BrushTheme.lime.opacity(0.08) : BrushTheme.cardSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(isHighlighted ? BrushTheme.lime.opacity(0.45) : BrushTheme.cardBorder, lineWidth: 1)
        )
        .contentShape(Rectangle())
    }
}
