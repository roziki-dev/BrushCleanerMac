import SwiftUI
import AppKit

public struct MenuBarPopoverView: View {
    @ObservedObject var state: AppState
    var onOpenFullApp: () -> Void

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Label("BrushCleaner", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                if state.isScanning {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            Divider()

            // 1. Contextual Alert Card (from Trash Watcher)
            if let alert = state.recentUninstalledAlert {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "bell.badge.fill")
                            .foregroundColor(.orange)
                        Text("\(alert.appName) uninstalled")
                            .font(.subheadline)
                            .bold()
                    }
                    Text("Found \(alert.items.count) leftover items totaling \(alert.formattedSize).")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    HStack {
                        Spacer()
                        Button("Clean Now") {
                            Task {
                                await state.cleanLeftovers(alert)
                                state.recentUninstalledAlert = nil
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                }
                .padding(10)
                .background(Color.orange.opacity(0.15))
                .cornerRadius(8)
            }

            // 2. Quick Cache Summary & 1-Click Purge
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Cleanable Cache")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(state.junkSummary?.formattedTotal ?? "Calculating...")
                            .font(.title3)
                            .bold()
                    }
                    Spacer()
                    Button("1-Click Purge") {
                        Task {
                            await state.purgeAllCachesQuick()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
            .padding(10)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)

            // 3. Quick Stats
            HStack {
                Label("\(state.installedApps.count) Apps", systemImage: "app.badge")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Label("\(state.orphanedItems.count) Orphaned", systemImage: "shippingbox")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 4)

            Divider()

            // 4. Footer Buttons
            HStack {
                Button("Open Full App") {
                    onOpenFullApp()
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundColor(.accentColor)

                Spacer()

                Button("Logs") {
                    state.openActivityLog()
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundColor(.secondary)

                Text("•")
                    .font(.caption2)
                    .foregroundColor(.secondary)

                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .frame(width: 320)
    }
}
