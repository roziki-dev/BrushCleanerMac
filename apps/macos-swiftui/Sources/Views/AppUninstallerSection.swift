import SwiftUI
import AppKit

public struct AppUninstallerSection: View {
    @ObservedObject var state: AppState
    @State private var searchText = ""
    @State private var hideSystemApps = false
    @State private var showUninstallConfirmation = false

    private var filteredApps: [AppBundleInfo] {
        state.installedApps.filter { app in
            if hideSystemApps && app.isProtected { return false }
            if searchText.isEmpty { return true }
            return app.name.localizedCaseInsensitiveContains(searchText)
                || app.bundleId.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var protectedCount: Int {
        state.installedApps.filter { $0.isProtected }.count
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(spacing: 14) {
                LucideBadgeView(
                    icon: .package,
                    tint: BrushTheme.inkPrimary,
                    background: Color.white,
                    size: 42
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Uninstaller.title(state.lang))
                        .font(BrushFont.bold(20))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(L10n.Uninstaller.subtitle(state.lang))
                        .font(BrushFont.regular(12.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        hideSystemApps.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        LucideIcon(hideSystemApps ? .eye : .shieldCheck, size: 13, strokeWidth: 1.9, color: BrushTheme.inkPrimary)
                        Text(hideSystemApps ? L10n.Uninstaller.systemHidden(state.lang) : L10n.Uninstaller.systemCount(protectedCount, state.lang))
                            .font(BrushFont.semibold(11.5))
                    }
                }
                .buttonStyle(GlassButtonStyle())
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            if let fb = state.uninstallFeedback {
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
                        state.uninstallFeedback = nil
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

            // Split Bento Cards
            HStack(spacing: 14) {
                // Left: Application List Card
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        LucideIcon(.search, size: 14, strokeWidth: 1.8, color: BrushTheme.inkMuted)
                        TextField(L10n.Uninstaller.searchPlaceholder(state.lang), text: $searchText)
                            .textFieldStyle(.plain)
                            .font(BrushFont.regular(12.5))
                            .foregroundColor(BrushTheme.inkPrimary)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                LucideIcon(.x, size: 12, strokeWidth: 2, color: BrushTheme.inkMuted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(BrushTheme.cardSurface))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(BrushTheme.cardBorder, lineWidth: 1))

                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(filteredApps) { app in
                                let isSelected = state.selectedAppInfo?.id == app.id
                                Button {
                                    state.selectApp(app)
                                } label: {
                                    HStack(spacing: 10) {
                                        AppIconView(path: app.appPath)
                                            .frame(width: 30, height: 30)

                                        VStack(alignment: .leading, spacing: 1.5) {
                                            Text(app.name)
                                                .font(isSelected ? BrushFont.semibold(13) : BrushFont.medium(13))
                                                .foregroundColor(BrushTheme.inkPrimary)
                                                .lineLimit(1)
                                            Text(app.bundleId.isEmpty ? "Local bundle" : app.bundleId)
                                                .font(BrushFont.regular(10.5))
                                                .foregroundColor(BrushTheme.inkMuted)
                                                .lineLimit(1)
                                        }

                                        Spacer(minLength: 4)

                                        if app.isProtected {
                                            HStack(spacing: 3) {
                                                LucideIcon(.lock, size: 9.5, strokeWidth: 2, color: BrushTheme.sky)
                                                Text("macOS")
                                                    .font(BrushFont.semibold(9.5))
                                            }
                                            .foregroundColor(BrushTheme.sky)
                                            .fixedSize(horizontal: true, vertical: false)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 3)
                                            .background(Capsule().fill(BrushTheme.sky.opacity(0.12)))
                                        } else if let v = app.version {
                                            Text("v\(v)")
                                                .font(BrushFont.regular(10))
                                                .foregroundColor(BrushTheme.inkMuted)
                                                .lineLimit(1)
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(isSelected ? BrushTheme.cardSurface : Color.clear)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(isSelected ? BrushTheme.cardBorder : Color.clear, lineWidth: 1)
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .bentoCard(cornerRadius: 18, padding: 12)
                .frame(width: 300)

                // Right: Selected App Leftovers Card
                VStack(alignment: .leading, spacing: 14) {
                    if state.isLoadingAppLeftover, let app = state.selectedAppInfo {
                        VStack(spacing: 14) {
                            AppIconView(path: app.appPath)
                                .frame(width: 52, height: 52)
                            Text(app.name)
                                .font(BrushFont.bold(17))
                                .foregroundColor(BrushTheme.inkPrimary)
                            HStack(spacing: 8) {
                                ProgressView()
                                    .controlSize(.small)
                                Text(L10n.Uninstaller.scanningLeftovers(state.lang))
                                    .font(BrushFont.regular(12.5))
                                    .foregroundColor(BrushTheme.inkSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if let leftover = state.selectedAppLeftover, let app = state.selectedAppInfo {
                        HStack(spacing: 14) {
                            AppIconView(path: app.appPath)
                                .frame(width: 48, height: 48)

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 8) {
                                    Text(app.name)
                                        .font(BrushFont.bold(18))
                                        .foregroundColor(BrushTheme.inkPrimary)
                                    if app.isProtected {
                                        HStack(spacing: 4) {
                                            LucideIcon(.shieldCheck, size: 11, strokeWidth: 2, color: BrushTheme.sky)
                                            Text(L10n.Uninstaller.macosProtected(state.lang))
                                                .font(BrushFont.semibold(10.5))
                                        }
                                        .foregroundColor(BrushTheme.sky)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3.5)
                                        .background(Capsule().fill(BrushTheme.sky.opacity(0.12)))
                                    }
                                }
                                Text(app.appPath)
                                    .font(BrushFont.mono(10.5, weight: .regular))
                                    .foregroundColor(BrushTheme.inkMuted)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(leftover.formattedSize)
                                    .font(BrushFont.bold(18))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                    .monospacedDigit()
                                Text(L10n.Uninstaller.componentsCount(leftover.items.count, state.lang))
                                    .font(BrushFont.regular(11))
                                    .foregroundColor(BrushTheme.inkMuted)
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(BrushTheme.cardSurface))

                        if app.isProtected {
                            HStack(spacing: 10) {
                                LucideIcon(.shieldCheck, size: 18, strokeWidth: 1.9, color: BrushTheme.sky)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.Uninstaller.builtInBannerTitle(state.lang))
                                        .font(BrushFont.semibold(12.5))
                                        .foregroundColor(BrushTheme.inkPrimary)
                                    Text(L10n.Uninstaller.builtInBannerSubtitle(state.lang))
                                        .font(BrushFont.regular(11.5))
                                        .foregroundColor(BrushTheme.inkSecondary)
                                }
                                Spacer()
                            }
                            .padding(11)
                            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(BrushTheme.sky.opacity(0.10)))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(BrushTheme.sky.opacity(0.28), lineWidth: 1))
                        }

                        Text(L10n.Uninstaller.associatedFiles(state.lang))
                            .font(BrushFont.semibold(12.5))
                            .foregroundColor(BrushTheme.inkSecondary)

                        ScrollView {
                            LazyVStack(spacing: 6) {
                                ForEach(leftover.items) { item in
                                    let isSelected = !app.isProtected && state.selectedLeftoverPaths.contains(item.path)
                                    Button {
                                        if !app.isProtected {
                                            state.toggleLeftoverSelection(item.path)
                                        }
                                    } label: {
                                        HStack(spacing: 10) {
                                            LucideIcon(
                                                app.isProtected ? .lock : (isSelected ? .checkCircle2 : .circle),
                                                size: app.isProtected ? 13 : 17,
                                                strokeWidth: isSelected ? 2.1 : 1.7,
                                                color: app.isProtected
                                                    ? BrushTheme.sky
                                                    : (isSelected ? BrushTheme.limeDeep : BrushTheme.inkMuted)
                                            )
                                            .frame(width: 18)

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(item.category)
                                                    .font(BrushFont.semibold(12.5))
                                                    .foregroundColor(BrushTheme.inkPrimary)
                                                Text(item.path)
                                                    .font(BrushFont.mono(10.5, weight: .regular))
                                                    .foregroundColor(BrushTheme.inkMuted)
                                                    .lineLimit(1)
                                                    .truncationMode(.middle)
                                            }

                                            Spacer()

                                            Text(item.formattedSize)
                                                .font(BrushFont.semibold(12.5))
                                                .foregroundColor(BrushTheme.inkPrimary)
                                                .monospacedDigit()
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 8)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(isSelected ? BrushTheme.lime.opacity(0.10) : BrushTheme.cardSurface.opacity(0.55))
                                        )
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(app.isProtected)
                                }
                            }
                        }

                        HStack {
                            Text(app.isProtected ? L10n.Uninstaller.removalDisabledNote(state.lang) : L10n.Uninstaller.safeTrashNote(state.lang))
                                .font(BrushFont.regular(11))
                                .foregroundColor(BrushTheme.inkMuted)
                            Spacer()
                            if app.isProtected {
                                HStack(spacing: 6) {
                                    LucideIcon(.shieldCheck, size: 13, strokeWidth: 2, color: BrushTheme.sky)
                                    Text(L10n.Uninstaller.protectedSystemApp(state.lang))
                                        .font(BrushFont.semibold(12))
                                }
                                .foregroundColor(BrushTheme.sky)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(BrushTheme.sky.opacity(0.12)))
                            } else {
                                Button {
                                    showUninstallConfirmation = true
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
                                                color: (!state.selectedLeftoverPaths.isEmpty && !state.isCleaning) ? .white : BrushTheme.inkMuted
                                            )
                                        }
                                        Text(L10n.Uninstaller.uninstallButton(ByteFormatter.format(state.selectedLeftoverBytes), state.lang))
                                    }
                                }
                                .buttonStyle(GradientPillButtonStyle())
                                .disabled(state.selectedLeftoverPaths.isEmpty || state.isCleaning)
                            }
                        }
                    } else {
                        VStack(spacing: 12) {
                            LucideBadgeView(
                                icon: .package,
                                tint: BrushTheme.inkPrimary,
                                background: BrushTheme.cardSurface,
                                size: 48
                            )
                            Text(L10n.Uninstaller.selectAppTitle(state.lang))
                                .font(BrushFont.bold(16))
                                .foregroundColor(BrushTheme.inkPrimary)
                            Text(L10n.Uninstaller.selectAppSubtitle(state.lang))
                                .font(BrushFont.regular(12.5))
                                .foregroundColor(BrushTheme.inkSecondary)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 300)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .bentoCard(cornerRadius: 18, padding: 16)
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 14)
        }
        .alert(
            L10n.Uninstaller.confirmTitle(state.selectedAppInfo?.name ?? "Application", state.lang),
            isPresented: $showUninstallConfirmation
        ) {
            Button(L10n.Common.cancel(state.lang), role: .cancel) {}
            Button(L10n.Uninstaller.moveToTrash(state.lang), role: .destructive) {
                Task { await state.cleanSelectedLeftovers() }
            }
        } message: {
            Text(L10n.Uninstaller.confirmMessage(count: state.selectedLeftoverPaths.count, size: ByteFormatter.format(state.selectedLeftoverBytes), state.lang))
        }
    }
}

private final class AppIconCache {
    static let shared = AppIconCache()
    private let cache = NSCache<NSString, NSImage>()

    private init() {
        cache.countLimit = 250
    }

    func icon(forPath path: String) -> NSImage? {
        let key = path as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        let img = NSWorkspace.shared.icon(forFile: path)
        img.size = NSSize(width: 48, height: 48)
        cache.setObject(img, forKey: key)
        return img
    }
}

struct AppIconView: View {
    let path: String

    var body: some View {
        if let nsImage = AppIconCache.shared.icon(forPath: path) {
            Image(nsImage: nsImage)
                .resizable()
                .interpolation(.medium)
                .scaledToFit()
        } else {
            LucideBadgeView(icon: .appWindow, tint: BrushTheme.inkSecondary, background: BrushTheme.cardSurface, size: 30)
        }
    }
}
