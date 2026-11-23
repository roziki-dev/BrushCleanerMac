import SwiftUI

public struct SidebarView: View {
    @ObservedObject var state: AppState

    public var body: some View {
        List(NavigationSection.allCases, selection: $state.selectedSection) { section in
            NavigationLink(value: section) {
                Label(section.rawValue, systemImage: section.iconName)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("BrushCleaner")
        .toolbar {
            ToolbarItem {
                Button {
                    Task { await state.scanAll() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(state.isScanning)
            }
        }
    }
}
