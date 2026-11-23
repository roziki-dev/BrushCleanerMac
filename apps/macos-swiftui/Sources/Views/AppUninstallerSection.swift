import SwiftUI
import AppKit

public struct AppUninstallerSection: View {
    @ObservedObject var state: AppState
    @State private var searchText = ""

    private var filteredApps: [AppBundleInfo] {
        if searchText.isEmpty {
            return state.installedApps
        }
        return state.installedApps.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.bundleId.localizedCaseInsensitiveContains(searchText)
        }
    }

    public var body: some View {
        HSplitView {
            // App List
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Filter applications...", text: $searchText)
                        .textFieldStyle(.plain)
                }
                .padding(8)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(6)
                .padding(10)

                List(filteredApps, id: \.id, selection: Binding(
                    get: { state.selectedAppInfo?.id },
                    set: { newId in
                        if let matched = state.installedApps.first(where: { $0.id == newId }) {
                            Task { await state.selectApp(matched) }
                        }
                    }
                )) { app in
                    HStack(spacing: 10) {
                        AppIconView(path: app.appPath)
                            .frame(width: 32, height: 32)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.name)
                                .font(.body)
                                .fontWeight(.medium)
                                .lineLimit(1)
                            Text(app.bundleId.isEmpty ? "No bundle id" : app.bundleId)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        if let v = app.version {
                            Text("v\(v)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.inset)
            }
            .frame(minWidth: 260, maxWidth: 380)

            // Leftover Breakdown & Details
            VStack(alignment: .leading, spacing: 12) {
                if let leftover = state.selectedAppLeftover, let app = state.selectedAppInfo {
                    HStack(spacing: 14) {
                        AppIconView(path: app.appPath)
                            .frame(width: 48, height: 48)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(app.name)
                                .font(.title2)
                                .bold()
                            Text(app.appPath)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()

                        VStack(alignment: .trailing, spacing: 4) {
                            Text(leftover.formattedSize)
                                .font(.title3)
                                .bold()
                                .foregroundColor(.accentColor)
                            Text("\(leftover.items.lenDescription) items found")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor).opacity(0.6))
                    .cornerRadius(8)

                    Text("Leftover & Support Components")
                        .font(.headline)
                        .padding(.top, 4)

                    List(leftover.items) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.category)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text(item.path)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(item.formattedSize)
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                    .listStyle(.inset)

                    HStack {
                        Spacer()
                        Button(role: .destructive) {
                            Task {
                                await state.cleanLeftovers(leftover)
                            }
                        } label: {
                            Label("Move All to Trash", systemImage: "trash.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }
                    .padding(.top, 4)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "shippingbox.and.arrow.backward")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        Text("Select an application from the list to scan and remove all leftovers.")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .padding()
        }
    }
}

struct AppIconView: View {
    let path: String

    var body: some View {
        if FileManager.default.fileExists(atPath: path) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                .resizable()
                .scaledToFit()
        } else {
            Image(systemName: "app.fill")
                .resizable()
                .foregroundColor(.secondary)
        }
    }
}

private extension Array {
    var lenDescription: String {
        "\(count)"
    }
}
