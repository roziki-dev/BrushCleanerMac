import SwiftUI

public struct OrphanedSection: View {
    @ObservedObject var state: AppState

    private var totalOrphanedBytes: UInt64 {
        state.orphanedItems.reduce(0) { $0 + $1.totalBytes }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Orphaned Leftover Files")
                        .font(.title2)
                        .bold()
                    Text("Residues left behind by applications that were previously deleted from your Mac.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(ByteFormatter.format(totalOrphanedBytes))
                        .font(.title3)
                        .bold()
                        .foregroundColor(.accentColor)
                    Text("\(state.orphanedItems.count) orphaned residues")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)
            .padding(.top)

            if state.orphanedItems.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 48))
                        .foregroundColor(.green)
                    Text("No orphaned leftovers found!")
                        .font(.headline)
                    Text("Your ~/Library directory is clean of obsolete app residues.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(state.orphanedItems) { orphan in
                    HStack(spacing: 12) {
                        Image(systemName: "folder.badge.questionmark")
                            .font(.title2)
                            .foregroundColor(.orange)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(orphan.appName)
                                .font(.body)
                                .fontWeight(.medium)
                            if let firstItem = orphan.items.first {
                                Text(firstItem.path)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                        }

                        Spacer()

                        Text(orphan.formattedSize)
                            .font(.subheadline)
                            .monospacedDigit()

                        Button("Clean") {
                            Task {
                                await state.cleanLeftovers(orphan)
                            }
                        }
                        .controlSize(.small)
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.inset)

                HStack {
                    Spacer()
                    Button(role: .destructive) {
                        Task {
                            for item in state.orphanedItems {
                                await state.cleanLeftovers(item)
                            }
                        }
                    } label: {
                        Label("Clean All Orphaned Files", systemImage: "trash.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                }
                .padding()
            }
        }
    }
}
