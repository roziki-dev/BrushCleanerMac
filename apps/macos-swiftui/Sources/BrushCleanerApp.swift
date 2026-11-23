import SwiftUI
import AppKit

@main
struct BrushCleanerApp: App {
    @StateObject private var appState = AppState.shared
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.openWindow) var openWindow

    var body: some Scene {
        // Main App Window
        WindowGroup(id: "main-window") {
            MainView(state: appState)
                .onAppear {
                    Task {
                        await appState.scanAll()
                    }
                }
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .defaultSize(width: 950, height: 600)

        // Menu Bar Extra (macOS 13+)
        MenuBarExtra {
            MenuBarPopoverView(state: appState) {
                appState.restoreRegularActivationPolicy()
                openWindow(id: "main-window")
            }
        } label: {
            HStack(spacing: 2) {
                Image(systemName: appState.recentUninstalledAlert != nil ? "bell.badge.fill" : "sparkles")
                if let summary = appState.junkSummary, summary.totalCombinedBytes > 1024 * 1024 * 1024 {
                    Text(summary.formattedTotal)
                        .font(.caption2)
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Set window delegate to handle closing
        DispatchQueue.main.async {
            if let window = NSApplication.shared.windows.first(where: { $0.identifier?.rawValue == "main-window" || $0.canBecomeMain }) {
                window.delegate = self
            }
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        // Optimize RAM and switch to accessory mode so app continues in menu bar
        AppState.shared.optimizeMemoryOnWindowClose()
        sender.orderOut(nil)
        return false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            AppState.shared.restoreRegularActivationPolicy()
            if let window = NSApplication.shared.windows.first {
                window.makeKeyAndOrderFront(nil)
            }
        }
        return true
    }
}
