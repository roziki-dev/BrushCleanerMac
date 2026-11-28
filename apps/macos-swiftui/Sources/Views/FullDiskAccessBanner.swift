import SwiftUI

public struct FullDiskAccessBanner: View {
    @ObservedObject var state: AppState

    public var body: some View {
        if !state.hasFullDiskAccess {
            HStack(spacing: 12) {
                IconBadgeView(
                    systemName: "lock.shield.fill",
                    gradient: BrushTheme.orphanedGradient,
                    size: 32
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Common.fdaBannerTitle(state.lang))
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                    Text(L10n.Common.fdaBannerSubtitle(state.lang))
                        .font(.system(size: 11.5))
                        .foregroundColor(BrushTheme.subtleText)
                }

                Spacer()

                Button(L10n.Common.grantAccess(state.lang)) {
                    CleanerBridge.shared.openFullDiskAccessSettings()
                }
                .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.orphanedGradient, glowColor: .orange))

                Button(L10n.Common.recheck(state.lang)) {
                    state.checkPermissions()
                }
                .buttonStyle(GlassButtonStyle())
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.orange.opacity(0.14))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.orange.opacity(0.35), lineWidth: 1)
            )
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
    }
}
