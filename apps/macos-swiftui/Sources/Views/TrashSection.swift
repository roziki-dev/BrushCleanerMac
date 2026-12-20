import SwiftUI

public struct TrashSection: View {
    @ObservedObject var state: AppState

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Section Header
            HStack(alignment: .center, spacing: 14) {
                LucideBadgeView(
                    icon: .trash2,
                    tint: BrushTheme.inkPrimary,
                    background: Color.white,
                    size: 42
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Trash.title(state.lang))
                        .font(BrushFont.bold(20))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(L10n.Trash.subtitle(state.lang))
                        .font(BrushFont.regular(12.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            Spacer()

            VStack(spacing: 18) {
                LucideBadgeView(
                    icon: .trash2,
                    tint: BrushTheme.inkPrimary,
                    background: BrushTheme.cardSurface,
                    size: 62
                )

                VStack(spacing: 8) {
                    Text(L10n.Trash.cardTitle(state.lang))
                        .font(BrushFont.bold(19))
                        .foregroundColor(BrushTheme.inkPrimary)

                    Text(L10n.Trash.cardDescription(state.lang))
                        .font(BrushFont.regular(13))
                        .foregroundColor(BrushTheme.inkSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 440)
                }

                Button {
                    CleanerBridge.shared.openTrashInFinder()
                } label: {
                    HStack(spacing: 8) {
                        LucideIcon(.folder, size: 15, strokeWidth: 2, color: .white)
                        Text(L10n.Trash.openInFinder(state.lang))
                    }
                    .padding(.horizontal, 8)
                }
                .buttonStyle(GradientPillButtonStyle())
                .padding(.top, 4)

                HStack(alignment: .top, spacing: 8) {
                    LucideIcon(.info, size: 14, strokeWidth: 1.9, color: BrushTheme.limeDeep)
                        .padding(.top, 1)
                    Text(L10n.Trash.finderHint(state.lang))
                        .font(BrushFont.regular(11.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: 460, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(BrushTheme.cardSurface)
                )
            }
            .bentoCard(cornerRadius: 20, padding: 30)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)

            Spacer()
        }
    }
}
