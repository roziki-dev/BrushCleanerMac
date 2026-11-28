import SwiftUI

public struct OrphanedSection: View {
    @ObservedObject var state: AppState

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack(spacing: 14) {
                IconBadgeView(
                    systemName: "shippingbox.fill",
                    gradient: BrushTheme.orphanedGradient,
                    size: 44
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.Orphaned.title(state.lang))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(L10n.Orphaned.subtitle(state.lang))
                        .font(.system(size: 12.5))
                        .foregroundColor(BrushTheme.subtleText)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(ByteFormatter.format(state.totalOrphanedBytes))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(BrushTheme.orphanedGradient)
                        .monospacedDigit()
                    Text("\(state.orphanedItems.count) item(s)")
                        .font(.system(size: 11))
                        .foregroundColor(BrushTheme.mutedText)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)

            if state.orphanedItems.isEmpty {
                VStack(spacing: 14) {
                    IconBadgeView(systemName: "checkmark", gradient: BrushTheme.successGradient, size: 54)
                    Text(L10n.Orphaned.emptyTitle(state.lang))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(L10n.Orphaned.emptySubtitle(state.lang))
                        .font(.system(size: 13))
                        .foregroundColor(BrushTheme.subtleText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(state.orphanedItems) { orphan in
                            let isSelected = state.selectedOrphanIds.contains(orphan.id)
                            HStack(spacing: 12) {
                                Button {
                                    state.toggleOrphanSelection(orphan.id)
                                } label: {
                                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 17))
                                        .foregroundStyle(isSelected ? AnyShapeStyle(BrushTheme.orphanedGradient) : AnyShapeStyle(Color.white.opacity(0.3)))
                                }
                                .buttonStyle(.plain)

                                Image(systemName: "folder.badge.questionmark")
                                    .font(.system(size: 18))
                                    .foregroundColor(.orange)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(orphan.appName)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.white)
                                    if let firstItem = orphan.items.first {
                                        Text(firstItem.path)
                                            .font(.system(size: 10.5))
                                            .foregroundColor(BrushTheme.mutedText)
                                            .lineLimit(1)
                                    }
                                }

                                Spacer()

                                SafetyBadgeView(level: orphan.safety, lang: state.lang)

                                Text(orphan.formattedSize)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white.opacity(0.9))
                                    .monospacedDigit()
                                    .frame(minWidth: 70, alignment: .trailing)

                                Button(L10n.Orphaned.clean(state.lang)) {
                                    Task { await state.cleanLeftovers(orphan) }
                                }
                                .buttonStyle(GlassButtonStyle())
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                state.toggleOrphanSelection(orphan.id)
                            }
                            .glassCard(cornerRadius: 12, padding: 12)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
                }

                HStack {
                    Text(L10n.Orphaned.selectedOfTotal(selected: state.selectedOrphanIds.count, total: state.orphanedItems.count, state.lang))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(BrushTheme.subtleText)

                    Spacer()

                    Button {
                        Task { await state.cleanSelectedOrphans() }
                    } label: {
                        Label(
                            L10n.Orphaned.cleanSelected(ByteFormatter.format(state.selectedOrphanBytes), state.lang),
                            systemImage: "trash.fill"
                        )
                    }
                    .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.orphanedGradient, glowColor: .orange))
                    .disabled(state.selectedOrphanIds.isEmpty || state.isCleaning)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
        }
    }
}
