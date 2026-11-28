import SwiftUI

public struct SettingsSection: View {
    @ObservedObject var state: AppState
    @AppStorage("brushcleaner.showMenuBarWidget") private var showMenuBarWidget: Bool = true

    private var l: ResolvedLanguage { state.lang }

    public var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Header
            HStack(spacing: 14) {
                IconBadgeView(
                    systemName: "gearshape.fill",
                    gradient: BrushTheme.settingsGradient,
                    size: 44
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.Settings.title(l))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(L10n.Settings.subtitle(l))
                        .font(.system(size: 12.5))
                        .foregroundColor(BrushTheme.subtleText)
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)

            ScrollView {
                VStack(spacing: 14) {
                    // 0. Language Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L10n.Settings.languageSection(l))
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))

                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "globe",
                                gradient: BrushTheme.settingsGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Settings.appLanguageTitle(l))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(L10n.Settings.appLanguageSubtitle(l))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BrushTheme.subtleText)
                            }
                            Spacer()
                        }

                        HStack(spacing: 8) {
                            ForEach(AppLanguage.allCases) { option in
                                let isSelected = state.appLanguage == option
                                Button {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        state.appLanguage = option
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 13))
                                            .foregroundStyle(isSelected ? AnyShapeStyle(BrushTheme.settingsGradient) : AnyShapeStyle(Color.white.opacity(0.35)))
                                        Text(option.displayName(in: l))
                                            .font(.system(size: 12, weight: isSelected ? .semibold : .medium, design: .rounded))
                                            .foregroundColor(isSelected ? .white : .white.opacity(0.78))
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .padding(.horizontal, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(isSelected ? Color.white.opacity(0.14) : Color.white.opacity(0.05))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(isSelected ? Color.purple.opacity(0.6) : Color.white.opacity(0.1), lineWidth: 1)
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .glassCard(cornerRadius: 16, padding: 18)

                    // 1. Menu Bar, Startup & Watcher Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L10n.Settings.generalSection(l))
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))

                        // Status Bar Widget Toggle
                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "menubar.rectangle",
                                gradient: BrushTheme.junkGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Settings.statusBarTitle(l))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(L10n.Settings.statusBarSubtitle(l))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BrushTheme.subtleText)
                            }
                            Spacer()
                            Toggle("", isOn: $showMenuBarWidget)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                .tint(Color(red: 0.16, green: 0.72, blue: 0.94))
                                .onChange(of: showMenuBarWidget) { newValue in
                                    StatusBarController.shared.setVisible(newValue)
                                    CleanerBridge.shared.logActivity(
                                        level: "SETTINGS",
                                        message: "Status bar widget \(newValue ? "enabled" : "disabled")"
                                    )
                                }
                        }
                        .padding(.vertical, 4)

                        Divider()
                            .overlay(Color.white.opacity(0.08))

                        // Auto Startup (Launch at Login) Toggle
                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "power.circle.fill",
                                gradient: BrushTheme.memoryGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.Settings.autoStartTitle(l))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(L10n.Settings.autoStartSubtitle(l))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BrushTheme.subtleText)
                                Text(state.launchAtLoginDetail)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundColor(state.launchAtLogin ? Color(red: 0.20, green: 0.85, blue: 0.58) : BrushTheme.mutedText)
                            }
                            Spacer()
                            Toggle(
                                "",
                                isOn: Binding(
                                    get: { state.launchAtLogin },
                                    set: { newValue in
                                        state.updateLaunchAtLogin(newValue)
                                    }
                                )
                            )
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .tint(Color(red: 0.16, green: 0.84, blue: 0.58))
                        }
                        .padding(.vertical, 4)

                        Divider()
                            .overlay(Color.white.opacity(0.08))

                        // Background Trash Watcher Toggle
                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "eye.circle.fill",
                                gradient: BrushTheme.uninstallerGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Settings.trashWatcherTitle(l))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(L10n.Settings.trashWatcherSubtitle(l))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BrushTheme.subtleText)
                            }
                            Spacer()
                            Toggle("", isOn: $state.trashWatcherEnabled)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                .tint(.orange)
                        }
                        .padding(.vertical, 4)
                    }
                    .glassCard(cornerRadius: 16, padding: 18)

                    // 2. Appearance Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L10n.Settings.appearanceSection(l))
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))

                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "snowflake",
                                gradient: BrushTheme.smartCareGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Settings.snowfallTitle(l))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(L10n.Settings.snowfallSubtitle(l))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BrushTheme.subtleText)
                            }
                            Spacer()
                            Toggle("", isOn: $state.snowEffectEnabled)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                .tint(.pink)
                        }
                        .padding(.vertical, 4)
                    }
                    .glassCard(cornerRadius: 16, padding: 18)

                    // 3. System Access & Logs Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L10n.Settings.securitySection(l))
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))

                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: state.hasFullDiskAccess ? "checkmark.shield.fill" : "exclamationmark.shield.fill",
                                gradient: state.hasFullDiskAccess ? BrushTheme.successGradient : BrushTheme.orphanedGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Common.fullDiskAccessGranted(l))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(state.hasFullDiskAccess ? L10n.Settings.fdaGrantedDesc(l) : L10n.Settings.fdaMissingDesc(l))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BrushTheme.subtleText)
                            }
                            Spacer()
                            Button(L10n.Settings.openSettings(l)) {
                                CleanerBridge.shared.openFullDiskAccessSettings()
                            }
                            .buttonStyle(GlassButtonStyle())
                        }
                        .padding(.vertical, 4)

                        Divider()
                            .overlay(Color.white.opacity(0.08))

                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "doc.text.fill",
                                gradient: BrushTheme.settingsGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Common.activityLog(l))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(CleanerBridge.shared.logFileURL.path)
                                    .font(.system(size: 10.5))
                                    .foregroundColor(BrushTheme.mutedText)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Button(L10n.Settings.openLog(l)) {
                                state.openActivityLog()
                            }
                            .buttonStyle(GlassButtonStyle())
                        }
                        .padding(.vertical, 4)
                    }
                    .glassCard(cornerRadius: 16, padding: 18)

                    // 4. About & Version Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L10n.Settings.aboutSection(l))
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))

                        HStack(spacing: 14) {
                            AppBrandIconView(size: 44)
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 8) {
                                    Text("BrushCleanerMac")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                    Text(BrushAppInfo.fullVersion)
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundColor(.white.opacity(0.9))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2.5)
                                        .background(Capsule().fill(Color.white.opacity(0.12)))
                                }
                                Text("\(BrushAppInfo.architecture) • macOS \(BrushAppInfo.macOSVersion)")
                                    .font(.system(size: 11))
                                    .foregroundColor(BrushTheme.mutedText)
                            }
                            Spacer()
                        }
                    }
                    .glassCard(cornerRadius: 16, padding: 18)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
        }
    }
}
