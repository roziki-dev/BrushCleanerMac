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
                    Text("System & Developer Junk")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Reclaim gigabytes from Xcode DerivedData, iOS Simulators, Homebrew, Cargo, npm & logs.")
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
                        Text("Total found")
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
                        Text("Everything looks spotless!")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("No cleanable developer or system caches were detected right now.")
                            .font(.system(size: 13))
                            .foregroundColor(BrushTheme.subtleText)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 16) {
                            if !summary.developerJunk.isEmpty {
                                JunkGroupCard(
                                    title: "Developer Caches & Build Artifacts",
                                    totalBytes: summary.totalDevBytes,
                                    items: summary.developerJunk,
                                    state: state
                                )
                            }

                            if !summary.systemJunk.isEmpty {
                                JunkGroupCard(
                                    title: "System Logs & User Caches",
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
                HStack(spacing: 12) {
                    if let result = state.lastCleanResult {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(Color(red: 0.20, green: 0.85, blue: 0.58))
                            Text("Freed \(result.formattedFreed) (\(result.successCount) items moved to Trash)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.9))
                        }
                    } else {
                        Text("\(state.selectedJunkPaths.count) item(s) selected")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(BrushTheme.subtleText)
                    }

                    Spacer()

                    Button {
                        Task { await state.cleanSelectedJunk() }
                    } label: {
                        Label(
                            state.selectedJunkBytes > 0
                                ? "Clean \(ByteFormatter.format(state.selectedJunkBytes))"
                                : "Clean Selected",
                            systemImage: "sparkles"
                        )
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
                    Text("Analyzing caches & build directories...")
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
                Button {
                    state.toggleJunkSelection(item.path)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 17))
                            .foregroundStyle(isSelected ? AnyShapeStyle(BrushTheme.junkGradient) : AnyShapeStyle(Color.white.opacity(0.3)))

                        Image(systemName: iconForCategory(item.name))
                            .font(.system(size: 15))
                            .foregroundColor(.cyan)
                            .frame(width: 24)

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

                        SafetyBadgeView(level: item.safety)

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

    private func iconForCategory(_ name: String) -> String {
        if name.contains("Xcode") { return "hammer.fill" }
        if name.contains("Simulator") { return "iphone" }
        if name.contains("Homebrew") { return "mug.fill" }
        if name.contains("Cargo") { return "shippingbox.fill" }
        if name.contains("npm") { return "cube.box.fill" }
        if name.contains("Gradle") { return "gearshape.2.fill" }
        if name.contains("Log") { return "doc.text.fill" }
        return "archivebox.fill"
    }
}
