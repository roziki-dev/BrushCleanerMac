import SwiftUI

public struct MainView: View {
    @ObservedObject var state: AppState

    public var body: some View {
        NavigationSplitView {
            SidebarView(state: state)
                .frame(minWidth: 200)
        } detail: {
            VStack(spacing: 0) {
                FullDiskAccessBanner(state: state)

                switch state.selectedSection {
                case .uninstaller:
                    AppUninstallerSection(state: state)
                case .orphaned:
                    OrphanedSection(state: state)
                case .junk:
                    JunkCleanerSection(state: state)
                }

                Divider()

                // Bottom Status Bar
                HStack {
                    if state.isScanning {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Text(state.statusMessage)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()

                    Button {
                        state.openActivityLog()
                    } label: {
                        Label("Logs", systemImage: "doc.text")
                            .font(.caption2)
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.secondary)

                    Divider()
                        .frame(height: 12)

                    Text("Full Disk Access: \(state.hasFullDiskAccess ? "Granted" : "Missing")")
                        .font(.caption2)
                        .foregroundColor(state.hasFullDiskAccess ? .green : .orange)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color(NSColor.windowBackgroundColor))
            }
        }
        .frame(minWidth: 850, minHeight: 550)
        .background(.ultraThinMaterial)
    }
}
