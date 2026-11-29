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
                IconBadgeView(
                    systemName: "square.grid.2x2.fill",
                    gradient: BrushTheme.uninstallerGradient,
                    size: 44
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.Uninstaller.title(state.lang))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(L10n.Uninstaller.subtitle(state.lang))
                        .font(.system(size: 12.5))
                        .foregroundColor(BrushTheme.subtleText)
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        hideSystemApps.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: hideSystemApps ? "eye.slash.fill" : "lock.shield.fill")
                            .font(.system(size: 11))
                        Text(hideSystemApps ? L10n.Uninstaller.systemHidden(state.lang) : L10n.Uninstaller.systemCount(protectedCount, state.lang))
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    }
                }
                .buttonStyle(GlassButtonStyle())
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)

            if let fb = state.uninstallFeedback {
                HStack(spacing: 10) {
                    Image(systemName: fb.success ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(fb.success ? Color(red: 0.20, green: 0.85, blue: 0.58) : .orange)
                    Text(fb.message)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        state.uninstallFeedback = nil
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

            // Split Cards
            HStack(spacing: 14) {
                // Left: Application List Card
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 12.5))
                            .foregroundColor(BrushTheme.mutedText)
                        TextField(L10n.Uninstaller.searchPlaceholder(state.lang), text: $searchText)
                            .textFieldStyle(.plain)
                            .font(.system(size: 13))
                            .foregroundColor(.white)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(BrushTheme.mutedText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                    )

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
                                            HStack(spacing: 5) {
                                                Text(app.name)
                                                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                                                    .foregroundColor(.white)
                                                    .lineLimit(1)
                                            }
                                            Text(app.bundleId.isEmpty ? "Local bundle" : app.bundleId)
                                                .font(.system(size: 10.5))
                                                .foregroundColor(BrushTheme.mutedText)
                                                .lineLimit(1)
                                        }

                                        Spacer(minLength: 4)

                                        if app.isProtected {
                                            HStack(spacing: 3) {
                                                Image(systemName: "lock.fill")
                                                    .font(.system(size: 8.5))
                                                Text("macOS")
                                                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                                            }
                                            .foregroundColor(Color(red: 0.45, green: 0.78, blue: 1.0))
                                            .lineLimit(1)
                                            .fixedSize(horizontal: true, vertical: false)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2.5)
                                            .background(Capsule().fill(Color.blue.opacity(0.18)))
                                            .overlay(Capsule().strokeBorder(Color.blue.opacity(0.35), lineWidth: 0.7))
                                        } else if let v = app.version {
                                            Text("v\(v)")
                                                .font(.system(size: 10))
                                                .foregroundColor(BrushTheme.mutedText)
                                                .lineLimit(1)
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(isSelected ? Color.white.opacity(0.13) : Color.clear)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(isSelected ? Color.white.opacity(0.18) : Color.clear, lineWidth: 1)
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .glassCard(cornerRadius: 16, padding: 12)
                .frame(width: 300)

                // Right: Selected App Leftovers Card
                VStack(alignment: .leading, spacing: 14) {
                    if state.isLoadingAppLeftover, let app = state.selectedAppInfo {
                        VStack(spacing: 14) {
                            AppIconView(path: app.appPath)
                                .frame(width: 52, height: 52)
                            Text(app.name)
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            HStack(spacing: 8) {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                                Text(L10n.Uninstaller.scanningLeftovers(state.lang))
                                    .font(.system(size: 12.5))
                                    .foregroundColor(BrushTheme.subtleText)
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
                                        .font(.system(size: 18, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                    if app.isProtected {
                                        HStack(spacing: 4) {
                                            Image(systemName: "lock.shield.fill")
                                                .font(.system(size: 10))
                                            Text(L10n.Uninstaller.macosProtected(state.lang))
                                                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                        }
                                        .foregroundColor(Color(red: 0.45, green: 0.78, blue: 1.0))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Capsule().fill(Color.blue.opacity(0.18)))
                                        .overlay(Capsule().strokeBorder(Color.blue.opacity(0.38), lineWidth: 0.8))
                                    }
                                }
                                Text(app.appPath)
                                    .font(.system(size: 11))
                                    .foregroundColor(BrushTheme.mutedText)
                                    .lineLimit(1)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(leftover.formattedSize)
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(app.isProtected ? BrushTheme.junkGradient : BrushTheme.uninstallerGradient)
                                    .monospacedDigit()
                                Text(L10n.Uninstaller.componentsCount(leftover.items.count, state.lang))
                                    .font(.system(size: 11))
                                    .foregroundColor(BrushTheme.mutedText)
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.white.opacity(0.05))
                        )

                        if app.isProtected {
                            HStack(spacing: 10) {
                                Image(systemName: "lock.shield.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(Color(red: 0.45, green: 0.78, blue: 1.0))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.Uninstaller.builtInBannerTitle(state.lang))
                                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                        .foregroundColor(.white)
                                    Text(L10n.Uninstaller.builtInBannerSubtitle(state.lang))
                                        .font(.system(size: 11.5))
                                        .foregroundColor(BrushTheme.subtleText)
                                }
                                Spacer()
                            }
                            .padding(11)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(Color.blue.opacity(0.14))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(Color.blue.opacity(0.32), lineWidth: 1)
                            )
                        }

                        Text(L10n.Uninstaller.associatedFiles(state.lang))
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundColor(BrushTheme.subtleText)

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
                                            Image(systemName: app.isProtected ? "lock.fill" : (isSelected ? "checkmark.circle.fill" : "circle"))
                                                .font(.system(size: app.isProtected ? 12 : 16))
                                                .foregroundStyle(
                                                    app.isProtected
                                                        ? AnyShapeStyle(Color.blue.opacity(0.6))
                                                        : (isSelected ? AnyShapeStyle(BrushTheme.uninstallerGradient) : AnyShapeStyle(Color.white.opacity(0.3)))
                                                )
                                                .frame(width: 18)

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(item.category)
                                                    .font(.system(size: 12.5, weight: .semibold))
                                                    .foregroundColor(.white)
                                                Text(item.path)
                                                    .font(.system(size: 10.5))
                                                    .foregroundColor(BrushTheme.mutedText)
                                                    .lineLimit(1)
                                            }

                                            Spacer()

                                            Text(item.formattedSize)
                                                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                                .foregroundColor(.white.opacity(0.9))
                                                .monospacedDigit()
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 8)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(isSelected ? Color.white.opacity(0.06) : Color.clear)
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
                                .font(.system(size: 11))
                                .foregroundColor(BrushTheme.mutedText)
                            Spacer()
                            if app.isProtected {
                                Label(L10n.Uninstaller.protectedSystemApp(state.lang), systemImage: "lock.shield.fill")
                                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                    .foregroundColor(Color(red: 0.45, green: 0.78, blue: 1.0))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 9)
                                    .background(Capsule().fill(Color.blue.opacity(0.15)))
                                    .overlay(Capsule().strokeBorder(Color.blue.opacity(0.35), lineWidth: 1))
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
                                            Image(systemName: "trash.fill")
                                        }
                                        Text(L10n.Uninstaller.uninstallButton(ByteFormatter.format(state.selectedLeftoverBytes), state.lang))
                                    }
                                }
                                .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.uninstallerGradient, glowColor: .red))
                                .disabled(state.selectedLeftoverPaths.isEmpty || state.isCleaning)
                            }
                        }
                    } else {
                        VStack(spacing: 12) {
                            IconBadgeView(
                                systemName: "cursorarrow.click.2",
                                gradient: BrushTheme.uninstallerGradient,
                                size: 48
                            )
                            Text(L10n.Uninstaller.selectAppTitle(state.lang))
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            Text(L10n.Uninstaller.selectAppSubtitle(state.lang))
                                .font(.system(size: 12.5))
                                .foregroundColor(BrushTheme.subtleText)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 300)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .glassCard(cornerRadius: 16, padding: 16)
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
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
            Image(systemName: "app.fill")
                .resizable()
                .foregroundColor(.secondary)
        }
    }
}
