import SwiftUI

public struct JunkCleanerSection: View {
    @ObservedObject var state: AppState

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Junk & Developer Cache Cleaner")
                        .font(.title2)
                        .bold()
                    Text("Safely reclaim gigabytes of storage from build caches, simulators, logs and bottles.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()

                if let summary = state.junkSummary {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(summary.formattedTotal)
                            .font(.title3)
                            .bold()
                            .foregroundColor(.accentColor)
                        Text("Reclaimable storage")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top)

            if let summary = state.junkSummary {
                List {
                    Section("Developer Junk & Build Caches (\(ByteFormatter.format(summary.totalDevBytes)))") {
                        ForEach(summary.developerJunk) { item in
                            JunkRow(item: item)
                        }
                    }

                    Section("System Caches & Logs (\(ByteFormatter.format(summary.totalSystemBytes)))") {
                        ForEach(summary.systemJunk) { item in
                            JunkRow(item: item)
                        }
                    }
                }
                .listStyle(.inset)

                HStack {
                    if let result = state.lastCleanResult {
                        Text("Freed \(result.formattedFreed) (\(result.successCount) items moved to Trash)")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                    Spacer()

                    Button {
                        Task {
                            await state.cleanJunk(safeOnly: true)
                        }
                    } label: {
                        Label("Clean All Safe Junk", systemImage: "sparkles")
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Scanning cache files...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

struct JunkRow: View {
    let item: JunkItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconForCategory(item.name))
                .font(.title3)
                .foregroundColor(.accentColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.body)
                    .fontWeight(.medium)
                Text(item.description)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(item.formattedSize)
                .font(.subheadline)
                .monospacedDigit()
        }
        .padding(.vertical, 3)
    }

    private func iconForCategory(_ name: String) -> String {
        if name.contains("Xcode") { return "hammer.fill" }
        if name.contains("Simulator") { return "iphone" }
        if name.contains("Homebrew") { return "mug.fill" }
        if name.contains("Cargo") { return "shippingbox.fill" }
        if name.contains("npm") { return "cube.box.fill" }
        if name.contains("Gradle") { return "gearshape.2.fill" }
        if name.contains("Log") { return "doc.text.fill" }
        return "archivebox.fill"
    }
}
