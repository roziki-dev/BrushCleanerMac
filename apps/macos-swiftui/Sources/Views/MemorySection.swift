import SwiftUI
import AppKit

public struct MemorySection: View {
    @ObservedObject var state: AppState

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(spacing: 14) {
                LucideBadgeView(
                    icon: .cpu,
                    tint: BrushTheme.inkPrimary,
                    background: Color.white,
                    size: 42
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Memory.title(state.lang))
                        .font(BrushFont.bold(20))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(L10n.Memory.subtitle(state.lang))
                        .font(BrushFont.regular(12.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                }

                Spacer()

                Button {
                    Task { await state.refreshMemory() }
                } label: {
                    HStack(spacing: 5) {
                        LucideIcon(.refreshCw, size: 12.5, strokeWidth: 2, color: BrushTheme.inkPrimary)
                        Text(L10n.Common.refresh(state.lang))
                    }
                }
                .buttonStyle(GlassButtonStyle())
                .disabled(state.isFreeingMemory)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            // RAM Overview Hero Bento Card
            HStack(spacing: 22) {
                // Circular RAM Gauge
                ZStack {
                    Circle()
                        .stroke(BrushTheme.cardSurface, lineWidth: 11)
                        .frame(width: 112, height: 112)

                    Circle()
                        .trim(from: 0, to: CGFloat(state.memoryStats.usedRatio))
                        .stroke(
                            BrushTheme.smartCareGradient,
                            style: StrokeStyle(lineWidth: 11, lineCap: .round)
                        )
                        .frame(width: 112, height: 112)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.5), value: state.memoryStats.usedRatio)

                    VStack(spacing: 2) {
                        Text("\(state.memoryStats.usedPercentage)%")
                            .font(BrushFont.bold(22))
                            .foregroundColor(BrushTheme.inkPrimary)
                            .monospacedDigit()
                        Text(L10n.Memory.ramUsed(state.lang))
                            .font(BrushFont.medium(10.5))
                            .foregroundColor(BrushTheme.inkMuted)
                    }
                }
                .padding(.leading, 4)

                // Breakdown Stats
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 18) {
                        MemoryStatPill(label: L10n.Memory.available(state.lang), value: state.memoryStats.formattedAvailable, color: BrushTheme.limeDeep)
                        MemoryStatPill(label: L10n.Memory.used(state.lang), value: state.memoryStats.formattedUsed, color: BrushTheme.inkPrimary)
                        MemoryStatPill(label: L10n.Memory.total(state.lang), value: state.memoryStats.formattedTotal, color: BrushTheme.inkSecondary)
                    }

                    HStack(spacing: 10) {
                        MemoryDetailChip(title: L10n.Memory.active(state.lang), value: state.memoryStats.formattedActive)
                        MemoryDetailChip(title: L10n.Memory.wired(state.lang), value: state.memoryStats.formattedWired)
                        MemoryDetailChip(title: L10n.Memory.compressed(state.lang), value: state.memoryStats.formattedCompressed)
                        MemoryDetailChip(title: L10n.Memory.purgeable(state.lang), value: state.memoryStats.formattedInactive)
                    }
                }

                Spacer()

                // Primary 1-Click Free RAM Button
                VStack(alignment: .trailing, spacing: 8) {
                    Button {
                        Task { await state.freeUpMemory(includeSelectedProcesses: !state.selectedProcessPids.isEmpty) }
                    } label: {
                        HStack(spacing: 6) {
                            if state.isFreeingMemory {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                LucideIcon(.zap, size: 14, strokeWidth: 2, color: state.isFreeingMemory ? BrushTheme.inkMuted : .white)
                            }
                            Text(
                                state.selectedProcessPids.isEmpty
                                    ? L10n.Memory.freeUpRam(state.lang)
                                    : L10n.Memory.freeRamAndClose(state.selectedProcessPids.count, state.lang)
                            )
                        }
                    }
                    .buttonStyle(GradientPillButtonStyle())
                    .disabled(state.isFreeingMemory)

                    if let res = state.lastMemoryResult {
                        Text(L10n.Memory.lastRunFreed(res.formattedFreed, state.lang))
                            .font(BrushFont.medium(11))
                            .foregroundColor(BrushTheme.limeDeep)
                    }
                }
            }
            .bentoCard(cornerRadius: 18, padding: 18)
            .padding(.horizontal, 24)

            // Top Memory Consumers Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(L10n.Memory.topProcessesTitle(state.lang))
                        .font(BrushFont.semibold(13.5))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Spacer()
                    if !state.selectedProcessPids.isEmpty {
                        Text(L10n.Memory.selectedAmount(ByteFormatter.format(state.selectedProcessesMemoryBytes), state.lang))
                            .font(BrushFont.semibold(12))
                            .foregroundColor(BrushTheme.limeDeep)
                            .monospacedDigit()
                    } else {
                        Text(L10n.Memory.selectAppsHint(state.lang))
                            .font(BrushFont.regular(11))
                            .foregroundColor(BrushTheme.inkMuted)
                    }
                }

                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(state.topProcesses) { proc in
                            let isSelected = state.selectedProcessPids.contains(proc.pid)
                            HStack(spacing: 11) {
                                Button {
                                    if !proc.isProtected {
                                        state.toggleProcessSelection(proc.pid)
                                    }
                                } label: {
                                    LucideIcon(
                                        proc.isProtected ? .lock : (isSelected ? .checkCircle2 : .circle),
                                        size: proc.isProtected ? 14 : 17,
                                        strokeWidth: isSelected ? 2.1 : 1.7,
                                        color: proc.isProtected
                                            ? BrushTheme.inkMuted
                                            : (isSelected ? BrushTheme.limeDeep : BrushTheme.inkMuted)
                                    )
                                    .frame(width: 20)
                                }
                                .buttonStyle(.plain)
                                .disabled(proc.isProtected)

                                ProcessIconView(bundlePath: proc.bundlePath, isUserApp: proc.isUserApp)
                                    .frame(width: 26, height: 26)

                                VStack(alignment: .leading, spacing: 1.5) {
                                    HStack(spacing: 6) {
                                        Text(proc.name)
                                            .font(BrushFont.semibold(13))
                                            .foregroundColor(BrushTheme.inkPrimary)
                                            .lineLimit(1)
                                        if proc.isProtected {
                                            Text(L10n.Memory.systemTag(state.lang))
                                                .font(BrushFont.semibold(9.5))
                                                .foregroundColor(BrushTheme.inkSecondary)
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2)
                                                .background(Capsule().fill(BrushTheme.cardSurfaceHover))
                                        }
                                    }
                                    Text("PID \(proc.pid) • CPU \(String(format: "%.1f%%", proc.cpuPercent))")
                                        .font(BrushFont.regular(10.5))
                                        .foregroundColor(BrushTheme.inkMuted)
                                        .monospacedDigit()
                                }

                                Spacer()

                                Text(proc.formattedMemory)
                                    .font(BrushFont.bold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                    .monospacedDigit()
                                    .frame(minWidth: 74, alignment: .trailing)

                                if !proc.isProtected {
                                    Button {
                                        Task { await state.quitProcess(proc) }
                                    } label: {
                                        if state.quittingProcessPid == proc.pid {
                                            ProgressView()
                                                .controlSize(.small)
                                        } else {
                                            Text(L10n.Memory.quit(state.lang))
                                        }
                                    }
                                    .buttonStyle(GlassButtonStyle())
                                    .disabled(state.isFreeingMemory)
                                } else {
                                    Text(L10n.Memory.protectedTag(state.lang))
                                        .font(BrushFont.medium(10.5))
                                        .foregroundColor(BrushTheme.inkMuted)
                                        .frame(width: 62, alignment: .center)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(isSelected ? BrushTheme.lime.opacity(0.10) : BrushTheme.cardSurface.opacity(0.55))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(isSelected ? BrushTheme.lime.opacity(0.42) : Color.clear, lineWidth: 1)
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if !proc.isProtected {
                                    state.toggleProcessSelection(proc.pid)
                                }
                            }
                        }
                    }
                }
            }
            .bentoCard(cornerRadius: 18, padding: 16)
            .padding(.horizontal, 24)
            .padding(.bottom, 14)
        }
        .onAppear {
            Task { await state.refreshMemory() }
        }
    }
}

private struct MemoryStatPill: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(BrushFont.regular(11))
                .foregroundColor(BrushTheme.inkMuted)
            Text(value)
                .font(BrushFont.bold(17))
                .foregroundColor(color)
                .monospacedDigit()
        }
    }
}

private struct MemoryDetailChip: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(BrushFont.regular(10))
                .foregroundColor(BrushTheme.inkMuted)
            Text(value)
                .font(BrushFont.semibold(11.5))
                .foregroundColor(BrushTheme.inkPrimary)
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(BrushTheme.cardSurface)
        )
    }
}

private struct ProcessIconView: View {
    let bundlePath: String?
    let isUserApp: Bool

    var body: some View {
        if let path = bundlePath, FileManager.default.fileExists(atPath: path) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                .resizable()
                .scaledToFit()
        } else {
            LucideBadgeView(
                icon: isUserApp ? .appWindow : .settings,
                tint: isUserApp ? BrushTheme.sky : BrushTheme.inkSecondary,
                background: BrushTheme.cardSurface,
                size: 26
            )
        }
    }
}
