import SwiftUI
import AppKit

public struct MemorySection: View {
    @ObservedObject var state: AppState

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack(spacing: 14) {
                IconBadgeView(
                    systemName: "memorychip.fill",
                    gradient: BrushTheme.memoryGradient,
                    size: 44
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.Memory.title(state.lang))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(L10n.Memory.subtitle(state.lang))
                        .font(.system(size: 12.5))
                        .foregroundColor(BrushTheme.subtleText)
                }

                Spacer()

                Button {
                    Task { await state.refreshMemory() }
                } label: {
                    Label(L10n.Common.refresh(state.lang), systemImage: "arrow.clockwise")
                }
                .buttonStyle(GlassButtonStyle())
                .disabled(state.isFreeingMemory)
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)

            // RAM Overview Hero Card
            HStack(spacing: 22) {
                // Circular RAM Gauge
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 11)
                        .frame(width: 116, height: 116)

                    Circle()
                        .trim(from: 0, to: CGFloat(state.memoryStats.usedRatio))
                        .stroke(
                            BrushTheme.memoryGradient,
                            style: StrokeStyle(lineWidth: 11, lineCap: .round)
                        )
                        .frame(width: 116, height: 116)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.5), value: state.memoryStats.usedRatio)

                    VStack(spacing: 2) {
                        Text("\(state.memoryStats.usedPercentage)%")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .monospacedDigit()
                        Text(L10n.Memory.ramUsed(state.lang))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(BrushTheme.mutedText)
                    }
                }
                .padding(.leading, 4)

                // Breakdown Stats
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 16) {
                        MemoryStatPill(label: L10n.Memory.available(state.lang), value: state.memoryStats.formattedAvailable, color: Color(red: 0.20, green: 0.85, blue: 0.58))
                        MemoryStatPill(label: L10n.Memory.used(state.lang), value: state.memoryStats.formattedUsed, color: .cyan)
                        MemoryStatPill(label: L10n.Memory.total(state.lang), value: state.memoryStats.formattedTotal, color: .white.opacity(0.85))
                    }

                    HStack(spacing: 14) {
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
                                Image(systemName: "bolt.fill")
                            }
                            Text(
                                state.selectedProcessPids.isEmpty
                                    ? L10n.Memory.freeUpRam(state.lang)
                                    : L10n.Memory.freeRamAndClose(state.selectedProcessPids.count, state.lang)
                            )
                        }
                    }
                    .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.memoryGradient, glowColor: .green))
                    .disabled(state.isFreeingMemory)

                    if let res = state.lastMemoryResult {
                        Text(L10n.Memory.lastRunFreed(res.formattedFreed, state.lang))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Color(red: 0.20, green: 0.85, blue: 0.58))
                    }
                }
            }
            .glassCard(cornerRadius: 16, padding: 18)
            .padding(.horizontal, 24)

            // Top Memory Consumers Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(L10n.Memory.topProcessesTitle(state.lang))
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.92))
                    Spacer()
                    if !state.selectedProcessPids.isEmpty {
                        Text(L10n.Memory.selectedAmount(ByteFormatter.format(state.selectedProcessesMemoryBytes), state.lang))
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(BrushTheme.memoryGradient)
                            .monospacedDigit()
                    } else {
                        Text(L10n.Memory.selectAppsHint(state.lang))
                            .font(.system(size: 11))
                            .foregroundColor(BrushTheme.mutedText)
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
                                    Image(systemName: proc.isProtected ? "lock.fill" : (isSelected ? "checkmark.circle.fill" : "circle"))
                                        .font(.system(size: proc.isProtected ? 12 : 16))
                                        .foregroundStyle(
                                            proc.isProtected
                                                ? AnyShapeStyle(Color.white.opacity(0.25))
                                                : (isSelected ? AnyShapeStyle(BrushTheme.memoryGradient) : AnyShapeStyle(Color.white.opacity(0.32)))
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
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(.white)
                                            .lineLimit(1)
                                        if proc.isProtected {
                                            Text(L10n.Memory.systemTag(state.lang))
                                                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                                                .foregroundColor(BrushTheme.mutedText)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 1.5)
                                                .background(Capsule().fill(Color.white.opacity(0.07)))
                                        }
                                    }
                                    Text("PID \(proc.pid) • CPU \(String(format: "%.1f%%", proc.cpuPercent))")
                                        .font(.system(size: 10.5))
                                        .foregroundColor(BrushTheme.mutedText)
                                        .monospacedDigit()
                                }

                                Spacer()

                                Text(proc.formattedMemory)
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(.white.opacity(0.92))
                                    .monospacedDigit()
                                    .frame(minWidth: 74, alignment: .trailing)

                                if !proc.isProtected {
                                    Button {
                                        Task { await state.quitProcess(proc) }
                                    } label: {
                                        if state.quittingProcessPid == proc.pid {
                                            ProgressView()
                                                .controlSize(.small)
                                                .tint(.white)
                                        } else {
                                            Text(L10n.Memory.quit(state.lang))
                                        }
                                    }
                                    .buttonStyle(GlassButtonStyle())
                                    .disabled(state.isFreeingMemory)
                                } else {
                                    Text(L10n.Memory.protectedTag(state.lang))
                                        .font(.system(size: 10.5))
                                        .foregroundColor(BrushTheme.mutedText)
                                        .frame(width: 58, alignment: .center)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isSelected ? Color.white.opacity(0.07) : Color.clear)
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
            .glassCard(cornerRadius: 16, padding: 14)
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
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
                .font(.system(size: 11))
                .foregroundColor(BrushTheme.mutedText)
            Text(value)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .monospacedDigit()
        }
    }
}

private struct MemoryDetailChip: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: 10))
                .foregroundColor(BrushTheme.mutedText)
            Text(value)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.86))
                .monospacedDigit()
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.05))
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
            Image(systemName: isUserApp ? "app.fill" : "gearshape.fill")
                .font(.system(size: 15))
                .foregroundColor(isUserApp ? .cyan : BrushTheme.mutedText)
        }
    }
}
