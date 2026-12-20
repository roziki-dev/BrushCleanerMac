import SwiftUI

public struct FullDiskAccessBanner: View {
    @ObservedObject var state: AppState

    public var body: some View {
        if !state.hasFullDiskAccess {
            HStack(spacing: 12) {
                LucideBadgeView(
                    icon: .shieldAlert,
                    tint: Color(red: 0.84, green: 0.45, blue: 0.08),
                    background: BrushTheme.amber.opacity(0.18),
                    size: 34
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Common.fdaBannerTitle(state.lang))
                        .font(BrushFont.semibold(12.5))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(L10n.Common.fdaBannerSubtitle(state.lang))
                        .font(BrushFont.regular(11.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                }

                Spacer()

                Button(L10n.Common.grantAccess(state.lang)) {
                    CleanerBridge.shared.openFullDiskAccessSettings()
                }
                .buttonStyle(GradientPillButtonStyle())

                Button(L10n.Common.recheck(state.lang)) {
                    state.checkPermissions()
                }
                .buttonStyle(GlassButtonStyle())
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.03), radius: 6, y: 2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(BrushTheme.amber.opacity(0.55), lineWidth: 1)
            )
            .padding(.horizontal, 24)
            .padding(.top, 8)
        }
    }
}
