import SwiftUI

public struct SettingsSection: View {
    @ObservedObject var state: AppState
    @AppStorage("brushcleaner.showMenuBarWidget") private var showMenuBarWidget: Bool = true

    private var l: ResolvedLanguage { state.lang }

    private var cliStatusDescription: String {
        if state.cliStatus.isHomebrewManaged, let path = state.cliStatus.installedPath {
            return L10n.Settings.cliInstalledHomebrew(path, l)
        }
        if state.cliStatus.isInstalled, let path = state.cliStatus.installedPath {
            return L10n.Settings.cliInstalledAt(path, l)
        }
        return L10n.Settings.cliNotInstalled(l)
    }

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

                        Divider()
                            .overlay(Color.white.opacity(0.08))

                        // Compact Language Dropdown Row
                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "globe",
                                gradient: BrushTheme.settingsGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Settings.languageSection(l))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(L10n.Settings.appLanguageSubtitle(l))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BrushTheme.subtleText)
                            }
                            Spacer()

                            Menu {
                                ForEach(AppLanguage.allCases) { option in
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.15)) {
                                            state.appLanguage = option
                                        }
                                    } label: {
                                        if state.appLanguage == option {
                                            Label(option.displayName(in: l), systemImage: "checkmark")
                                        } else {
                                            Text(option.displayName(in: l))
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Text(state.appLanguage.displayName(in: l))
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundColor(.white.opacity(0.92))
                                        .lineLimit(1)
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundColor(BrushTheme.subtleText)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(Color.white.opacity(0.08)))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                            }
                            .menuStyle(.borderlessButton)
                            .fixedSize()
                        }
                        .padding(.vertical, 4)
                    }
                    .glassCard(cornerRadius: 16, padding: 18)

                    // 3. Command Line Tool (Optional) Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L10n.Settings.cliSection(l))
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))

                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "terminal.fill",
                                gradient: BrushTheme.junkGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.Settings.cliTitle(l))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(L10n.Settings.cliSubtitle(l))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BrushTheme.subtleText)
                                Text(cliStatusDescription)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundColor(state.cliStatus.isInstalled ? Color(red: 0.20, green: 0.85, blue: 0.58) : BrushTheme.mutedText)
                            }
                            Spacer()

                            if state.isUpdatingCli {
                                ProgressView()
                                    .controlSize(.small)
                            } else if state.cliStatus.isHomebrewManaged {
                                Text(L10n.Settings.homebrewBadge(l))
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundColor(Color(red: 0.20, green: 0.85, blue: 0.58))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Color.green.opacity(0.16)))
                            } else if state.cliStatus.isInstalled {
                                Button(L10n.Settings.uninstallCliButton(l)) {
                                    state.uninstallCliTool()
                                }
                                .buttonStyle(GlassButtonStyle())
                            } else {
                                Button(L10n.Settings.installCliButton(l)) {
                                    state.installCliTool()
                                }
                                .buttonStyle(GradientPillButtonStyle(gradient: BrushTheme.junkGradient, glowColor: .cyan))
                                .disabled(state.cliStatus.bundledSourcePath == nil)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .glassCard(cornerRadius: 16, padding: 18)

                    // 4. System Access & Logs Card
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
