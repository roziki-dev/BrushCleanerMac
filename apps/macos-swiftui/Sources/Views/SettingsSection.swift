import SwiftUI

public struct SettingsSection: View {
    @ObservedObject var state: AppState
    @AppStorage("brushcleaner.showMenuBarWidget") private var showMenuBarWidget: Bool = true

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
                    Text("Settings")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Configure status bar widget visibility, auto startup, background watcher, and permissions.")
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
                        Text("General & Startup")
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
                                Text("Show Status Bar Widget")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text("Display quick cache purge, live RAM monitor, and uninstalled app alerts in the macOS menu bar.")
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
                                Text("Launch at Login (Auto Startup)")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text("Automatically start BrushCleaner when you sign in to macOS.")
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
                                Text("Background Trash Watcher")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text("Automatically detect leftovers in ~/Library whenever you drag an app to Trash via Finder.")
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
                        Text("Appearance")
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))

                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "snowflake",
                                gradient: BrushTheme.smartCareGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Snowfall Ambient Effect")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text("Show gentle falling snow particles in the background.")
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
                        Text("Security & Activity Logs")
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))

                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: state.hasFullDiskAccess ? "checkmark.shield.fill" : "exclamationmark.shield.fill",
                                gradient: state.hasFullDiskAccess ? BrushTheme.successGradient : BrushTheme.orphanedGradient,
                                size: 34
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Full Disk Access")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(state.hasFullDiskAccess ? "Granted — full scanning of ~/Library/Containers enabled." : "Not granted — grant permission in System Settings for complete scans.")
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BrushTheme.subtleText)
                            }
                            Spacer()
                            Button("Open Settings") {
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
                                Text("Activity & Deletion Log")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(CleanerBridge.shared.logFileURL.path)
                                    .font(.system(size: 10.5))
                                    .foregroundColor(BrushTheme.mutedText)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Button("Open Log") {
                                state.openActivityLog()
                            }
                            .buttonStyle(GlassButtonStyle())
                        }
                        .padding(.vertical, 4)
                    }
                    .glassCard(cornerRadius: 16, padding: 18)

                    // 4. About & Version Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text("About BrushCleaner")
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))

                        HStack(spacing: 14) {
                            IconBadgeView(
                                systemName: "paintbrush.pointed.fill",
                                gradient: BrushTheme.smartCareGradient,
                                size: 38
                            )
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
