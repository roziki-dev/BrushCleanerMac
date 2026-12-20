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
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(spacing: 14) {
                LucideBadgeView(
                    icon: .settings,
                    tint: BrushTheme.inkPrimary,
                    background: Color.white,
                    size: 42
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Settings.title(l))
                        .font(BrushFont.bold(20))
                        .foregroundColor(BrushTheme.inkPrimary)
                    Text(L10n.Settings.subtitle(l))
                        .font(BrushFont.regular(12.5))
                        .foregroundColor(BrushTheme.inkSecondary)
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            ScrollView {
                VStack(spacing: 14) {
                    // 1. General & Startup Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L10n.Settings.generalSection(l))
                            .font(BrushFont.semibold(13.5))
                            .foregroundColor(BrushTheme.inkPrimary)

                        HStack(spacing: 14) {
                            LucideBadgeView(icon: .appWindow, tint: BrushTheme.inkPrimary, background: BrushTheme.cardSurface, size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Settings.statusBarTitle(l))
                                    .font(BrushFont.semibold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                Text(L10n.Settings.statusBarSubtitle(l))
                                    .font(BrushFont.regular(11.5))
                                    .foregroundColor(BrushTheme.inkSecondary)
                            }
                            Spacer()
                            Toggle("", isOn: $showMenuBarWidget)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                .tint(BrushTheme.lime)
                                .onChange(of: showMenuBarWidget) { newValue in
                                    StatusBarController.shared.setVisible(newValue)
                                    CleanerBridge.shared.logActivity(
                                        level: "SETTINGS",
                                        message: "Status bar widget \(newValue ? "enabled" : "disabled")"
                                    )
                                }
                        }
                        .padding(.vertical, 2)

                        Divider().overlay(BrushTheme.subtleDivider)

                        HStack(spacing: 14) {
                            LucideBadgeView(icon: .power, tint: BrushTheme.limeDeep, background: BrushTheme.lime.opacity(0.14), size: 36)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.Settings.autoStartTitle(l))
                                    .font(BrushFont.semibold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                Text(L10n.Settings.autoStartSubtitle(l))
                                    .font(BrushFont.regular(11.5))
                                    .foregroundColor(BrushTheme.inkSecondary)
                                Text(state.launchAtLoginDetail)
                                    .font(BrushFont.medium(10.5))
                                    .foregroundColor(state.launchAtLogin ? BrushTheme.limeDeep : BrushTheme.inkMuted)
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
                            .tint(BrushTheme.lime)
                        }
                        .padding(.vertical, 2)

                        Divider().overlay(BrushTheme.subtleDivider)

                        HStack(spacing: 14) {
                            LucideBadgeView(icon: .eye, tint: Color(red: 0.84, green: 0.45, blue: 0.08), background: BrushTheme.amber.opacity(0.16), size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Settings.trashWatcherTitle(l))
                                    .font(BrushFont.semibold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                Text(L10n.Settings.trashWatcherSubtitle(l))
                                    .font(BrushFont.regular(11.5))
                                    .foregroundColor(BrushTheme.inkSecondary)
                            }
                            Spacer()
                            Toggle("", isOn: $state.trashWatcherEnabled)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                .tint(BrushTheme.lime)
                        }
                        .padding(.vertical, 2)
                    }
                    .bentoCard(cornerRadius: 18, padding: 18)

                    // 2. Appearance & Language Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L10n.Settings.appearanceSection(l))
                            .font(BrushFont.semibold(13.5))
                            .foregroundColor(BrushTheme.inkPrimary)

                        HStack(spacing: 14) {
                            LucideBadgeView(icon: .snowflake, tint: BrushTheme.sky, background: BrushTheme.sky.opacity(0.12), size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Settings.snowfallTitle(l))
                                    .font(BrushFont.semibold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                Text(L10n.Settings.snowfallSubtitle(l))
                                    .font(BrushFont.regular(11.5))
                                    .foregroundColor(BrushTheme.inkSecondary)
                            }
                            Spacer()
                            Toggle("", isOn: $state.snowEffectEnabled)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                .tint(BrushTheme.lime)
                        }
                        .padding(.vertical, 2)

                        Divider().overlay(BrushTheme.subtleDivider)

                        HStack(spacing: 14) {
                            LucideBadgeView(icon: .globe, tint: BrushTheme.indigo, background: BrushTheme.indigo.opacity(0.12), size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Settings.languageSection(l))
                                    .font(BrushFont.semibold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                Text(L10n.Settings.appLanguageSubtitle(l))
                                    .font(BrushFont.regular(11.5))
                                    .foregroundColor(BrushTheme.inkSecondary)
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
                                        .font(BrushFont.medium(12))
                                        .foregroundColor(BrushTheme.inkPrimary)
                                        .lineLimit(1)
                                    LucideIcon(.chevronUpDown, size: 12, strokeWidth: 2, color: BrushTheme.inkSecondary)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(BrushTheme.cardSurface))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(BrushTheme.cardBorder, lineWidth: 1))
                            }
                            .menuStyle(.borderlessButton)
                            .fixedSize()
                        }
                        .padding(.vertical, 2)
                    }
                    .bentoCard(cornerRadius: 18, padding: 18)

                    // 3. Command Line Tool Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L10n.Settings.cliSection(l))
                            .font(BrushFont.semibold(13.5))
                            .foregroundColor(BrushTheme.inkPrimary)

                        HStack(spacing: 14) {
                            LucideBadgeView(icon: .terminal, tint: BrushTheme.inkPrimary, background: BrushTheme.cardSurface, size: 36)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.Settings.cliTitle(l))
                                    .font(BrushFont.semibold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                Text(L10n.Settings.cliSubtitle(l))
                                    .font(BrushFont.regular(11.5))
                                    .foregroundColor(BrushTheme.inkSecondary)
                                Text(cliStatusDescription)
                                    .font(BrushFont.medium(10.5))
                                    .foregroundColor(state.cliStatus.isInstalled ? BrushTheme.limeDeep : BrushTheme.inkMuted)
                            }
                            Spacer()

                            if state.isUpdatingCli {
                                ProgressView()
                                    .controlSize(.small)
                            } else if state.cliStatus.isHomebrewManaged {
                                Text(L10n.Settings.homebrewBadge(l))
                                    .font(BrushFont.semibold(11))
                                    .foregroundColor(BrushTheme.limeDeep)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(BrushTheme.lime.opacity(0.16)))
                            } else if state.cliStatus.isInstalled {
                                Button(L10n.Settings.uninstallCliButton(l)) {
                                    state.uninstallCliTool()
                                }
                                .buttonStyle(GlassButtonStyle())
                            } else {
                                Button(L10n.Settings.installCliButton(l)) {
                                    state.installCliTool()
                                }
                                .buttonStyle(GradientPillButtonStyle())
                                .disabled(state.cliStatus.bundledSourcePath == nil)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .bentoCard(cornerRadius: 18, padding: 18)

                    // 4. Security & Activity Logs Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L10n.Settings.securitySection(l))
                            .font(BrushFont.semibold(13.5))
                            .foregroundColor(BrushTheme.inkPrimary)

                        HStack(spacing: 14) {
                            LucideBadgeView(
                                icon: state.hasFullDiskAccess ? .shieldCheck : .shieldAlert,
                                tint: state.hasFullDiskAccess ? BrushTheme.limeDeep : Color(red: 0.84, green: 0.45, blue: 0.08),
                                background: state.hasFullDiskAccess ? BrushTheme.lime.opacity(0.16) : BrushTheme.amber.opacity(0.18),
                                size: 36
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Common.fullDiskAccessGranted(l))
                                    .font(BrushFont.semibold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                Text(state.hasFullDiskAccess ? L10n.Settings.fdaGrantedDesc(l) : L10n.Settings.fdaMissingDesc(l))
                                    .font(BrushFont.regular(11.5))
                                    .foregroundColor(BrushTheme.inkSecondary)
                            }
                            Spacer()
                            Button(L10n.Settings.openSettings(l)) {
                                CleanerBridge.shared.openFullDiskAccessSettings()
                            }
                            .buttonStyle(GlassButtonStyle())
                        }
                        .padding(.vertical, 2)

                        Divider().overlay(BrushTheme.subtleDivider)

                        HStack(spacing: 14) {
                            LucideBadgeView(icon: .fileText, tint: BrushTheme.inkPrimary, background: BrushTheme.cardSurface, size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.Common.activityLog(l))
                                    .font(BrushFont.semibold(13))
                                    .foregroundColor(BrushTheme.inkPrimary)
                                Text(CleanerBridge.shared.logFileURL.path)
                                    .font(BrushFont.mono(10.5, weight: .regular))
                                    .foregroundColor(BrushTheme.inkMuted)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                            Spacer()
                            Button(L10n.Settings.openLog(l)) {
                                state.openActivityLog()
                            }
                            .buttonStyle(GlassButtonStyle())
                        }
                        .padding(.vertical, 2)
                    }
                    .bentoCard(cornerRadius: 18, padding: 18)

                    // 5. About Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L10n.Settings.aboutSection(l))
                            .font(BrushFont.semibold(13.5))
                            .foregroundColor(BrushTheme.inkPrimary)

                        HStack(spacing: 14) {
                            AppBrandIconView(size: 42)
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 8) {
                                    Text("BrushCleanerMac")
                                        .font(BrushFont.bold(14))
                                        .foregroundColor(BrushTheme.inkPrimary)
                                    Text(BrushAppInfo.fullVersion)
                                        .font(BrushFont.semibold(10.5))
                                        .foregroundColor(BrushTheme.inkPrimary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Capsule().fill(BrushTheme.cardSurface))
                                }
                                Text("\(BrushAppInfo.architecture) • macOS \(BrushAppInfo.macOSVersion)")
                                    .font(BrushFont.regular(11))
                                    .foregroundColor(BrushTheme.inkMuted)
                            }
                            Spacer()
                        }
                    }
                    .bentoCard(cornerRadius: 18, padding: 18)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
        }
    }
}
