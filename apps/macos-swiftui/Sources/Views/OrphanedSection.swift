import SwiftUI

public struct OrphanedSection: View {
    @ObservedObject var state: AppState

    private var allSelected: Bool {
        !state.orphanedItems.isEmpty && state.selectedOrphanIds.count == state.orphanedItems.count
    }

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
                    Text(L10n.Orphaned.itemsCount(state.orphanedItems.count, state.lang))
                        .font(.system(size: 11))
                        .foregroundColor(BrushTheme.mutedText)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)

            if let res = state.orphanCleanResult {
                let fb = L10n.Orphaned.feedback(for: res, state.lang)
                HStack(spacing: 10) {
                    Image(systemName: fb.success ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(fb.success ? Color(red: 0.20, green: 0.85, blue: 0.58) : .orange)
                    Text(fb.message)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        state.orphanCleanResult = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(BrushTheme.mutedText)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill((fb.success ? Color.green : Color.orange).opacity(0.16))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder((fb.success ? Color.green : Color.orange).opacity(0.35), lineWidth: 1)
                )
                .padding(.horizontal, 24)
            }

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
                                    HStack(spacing: 12) {
                                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 17))
                                            .foregroundStyle(isSelected ? AnyShapeStyle(BrushTheme.orphanedGradient) : AnyShapeStyle(Color.white.opacity(0.3)))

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
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    Task { await state.cleanLeftovers(orphan) }
                                } label: {
                                    if state.isCleaning {
                                        ProgressView()
                                            .controlSize(.small)
                                            .tint(.white)
                                    } else {
                                        Text(L10n.Orphaned.clean(state.lang))
                                    }
                                }
                                .buttonStyle(GlassButtonStyle())
                                .disabled(state.isCleaning)
                            }
                            .glassCard(cornerRadius: 12, padding: 12)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
                }

                HStack(spacing: 12) {
                    Button(allSelected ? L10n.Common.deselectAll(state.lang) : L10n.Common.selectAll(state.lang)) {
                        state.toggleSelectAllOrphans()
                    }
                    .buttonStyle(GlassButtonStyle())

                    Text(L10n.Orphaned.selectedOfTotal(selected: state.selectedOrphanIds.count, total: state.orphanedItems.count, state.lang))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(BrushTheme.subtleText)

                    Spacer()

                    Button {
                        Task { await state.cleanSelectedOrphans() }
                    } label: {
                        HStack(spacing: 6) {
                            if state.isCleaning {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                Image(systemName: "trash.fill")
                            }
                            Text(L10n.Orphaned.cleanSelected(ByteFormatter.format(state.selectedOrphanBytes), state.lang))
                        }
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
