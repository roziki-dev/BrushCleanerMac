import SwiftUI

public struct OrphanedSection: View {
    @ObservedObject var state: AppState

    private var allSelected: Bool {
        !state.orphanedItems.isEmpty && state.selectedOrphanIds.count == state.orphanedItems.count
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(spacing: 14) {
                LucideBadgeView(
                    icon: .folderSearch,
                    tint: BrushTheme.inkPrimary,
                    background: Color.white,
                    size: 42
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Orphaned.title(state.lang))
                        .font(BrushFont.bold(20))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(L10n.Orphaned.subtitle(state.lang))
                        .font(BrushFont.regular(12.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(ByteFormatter.format(state.totalOrphanedBytes))
                        .font(BrushFont.bold(22))
                        .foregroundColor(BrushTheme.inkPrimary)
                        .monospacedDigit()
                    Text(L10n.Orphaned.itemsCount(state.orphanedItems.count, state.lang))
                        .font(BrushFont.regular(11))
                        .foregroundColor(BrushTheme.inkMuted)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            if let res = state.orphanCleanResult {
                let fb = L10n.Orphaned.feedback(for: res, state.lang)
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
                        state.orphanCleanResult = nil
                    } label: {
                        LucideIcon(.x, size: 12, strokeWidth: 2, color: BrushTheme.inkMuted)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder((fb.success ? BrushTheme.lime : BrushTheme.amber).opacity(0.55), lineWidth: 1)
                )
                .padding(.horizontal, 24)
            }

            if state.orphanedItems.isEmpty {
                VStack(spacing: 14) {
                    LucideBadgeView(icon: .check, tint: BrushTheme.limeDeep, background: BrushTheme.lime.opacity(0.16), size: 54)
                    Text(L10n.Orphaned.emptyTitle(state.lang))
                        .font(BrushFont.bold(18))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(L10n.Orphaned.emptySubtitle(state.lang))
                        .font(BrushFont.regular(13))
                        .foregroundColor(BrushTheme.inkSecondary)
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
                                        LucideIcon(
                                            isSelected ? .checkCircle2 : .circle,
                                            size: 18,
                                            strokeWidth: isSelected ? 2.1 : 1.7,
                                            color: isSelected ? BrushTheme.limeDeep : BrushTheme.inkMuted
                                        )

                                        LucideBadgeView(
                                            icon: .folder,
                                            tint: Color(red: 0.84, green: 0.45, blue: 0.08),
                                            background: BrushTheme.amber.opacity(0.16),
                                            size: 30
                                        )

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(orphan.appName)
                                                .font(BrushFont.semibold(13))
                                                .foregroundColor(BrushTheme.inkPrimary)
                                            if let firstItem = orphan.items.first {
                                                Text(firstItem.path)
                                                    .font(BrushFont.mono(10.5, weight: .regular))
                                                    .foregroundColor(BrushTheme.inkMuted)
                                                    .lineLimit(1)
                                                    .truncationMode(.middle)
                                            }
                                        }

                                        Spacer()

                                        SafetyBadgeView(level: orphan.safety, lang: state.lang)

                                        Text(orphan.formattedSize)
                                            .font(BrushFont.semibold(13))
                                            .foregroundColor(BrushTheme.inkPrimary)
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
                                    } else {
                                        Text(L10n.Orphaned.clean(state.lang))
                                    }
                                }
                                .buttonStyle(GlassButtonStyle())
                                .disabled(state.isCleaning)
                            }
                            .bentoCard(cornerRadius: 14, padding: 12)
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
                        .font(BrushFont.medium(12))
                        .foregroundColor(BrushTheme.inkSecondary)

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
                                LucideIcon(
                                    .trash2,
                                    size: 14,
                                    strokeWidth: 2,
                                    color: (!state.selectedOrphanIds.isEmpty && !state.isCleaning) ? .white : BrushTheme.inkMuted
                                )
                            }
                            Text(L10n.Orphaned.cleanSelected(ByteFormatter.format(state.selectedOrphanBytes), state.lang))
                        }
                    }
                    .buttonStyle(GradientPillButtonStyle())
                    .disabled(state.selectedOrphanIds.isEmpty || state.isCleaning)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 14)
            }
        }
    }
}
