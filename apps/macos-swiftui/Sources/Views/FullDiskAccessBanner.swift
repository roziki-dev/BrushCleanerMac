import SwiftUI

public struct FullDiskAccessBanner: View {
    @ObservedObject var state: AppState

    public var body: some View {
        if !state.hasFullDiskAccess {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.shield.fill")
                    .foregroundColor(.orange)
                    .font(.title2)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Full Disk Access Required")
                        .font(.headline)
                    Text("BrushCleaner needs Full Disk Access to scan sandbox containers in ~/Library.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button("Grant Access") {
                    CleanerBridge.shared.openFullDiskAccessSettings()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button("Check Again") {
                    state.checkPermissions()
                }
                .controlSize(.small)
            }
            .padding(12)
            .background(Color.orange.opacity(0.12))
            .cornerRadius(8)
            .padding(.horizontal)
            .padding(.top, 8)
        }
    }
}
