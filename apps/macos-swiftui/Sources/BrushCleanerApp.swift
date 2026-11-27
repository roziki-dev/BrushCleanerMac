import SwiftUI
import AppKit

@main
struct BrushCleanerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup(id: "main-window") {
            MainView(state: AppState.shared)
                .onAppear {
                    Task {
                        await AppState.shared.scanAll()
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 980, height: 640)
    }
}

/// Native AppKit Status Bar Controller (NSStatusItem + NSPopover)
/// Avoids SwiftUI MenuBarExtra(isInserted:) scene-graph recursion freezes while providing instant On/Off toggling.
@MainActor
public final class StatusBarController: NSObject {
    public static let shared = StatusBarController()

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    private override init() {
        super.init()
    }

    public func setVisible(_ visible: Bool) {
        if visible {
            showStatusItem()
        } else {
            hideStatusItem()
        }
    }

    private func showStatusItem() {
        guard statusItem == nil else { return }

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "BrushCleaner")
            image?.isTemplate = true
            button.image = image
            button.action = #selector(togglePopover(_:))
            button.target = self
        }

        let pop = NSPopover()
        pop.contentSize = NSSize(width: 320, height: 310)
        pop.behavior = .transient
        pop.animates = true
        pop.contentViewController = NSHostingController(
            rootView: MenuBarPopoverView(state: AppState.shared) { [weak self] in
                self?.closePopover()
                AppState.shared.restoreRegularActivationPolicy()
                if let window = NSApplication.shared.windows.first(where: { $0.canBecomeMain }) {
                    window.makeKeyAndOrderFront(nil)
                }
            }
        )

        self.statusItem = item
        self.popover = pop
    }

    private func hideStatusItem() {
        closePopover()
        if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
        popover = nil
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let pop = popover, let button = statusItem?.button else { return }
        if pop.isShown {
            pop.performClose(sender)
        } else {
            pop.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    public func closePopover() {
        popover?.performClose(nil)
    }

    public func setAlertBadge(_ hasAlert: Bool) {
        guard let button = statusItem?.button else { return }
        let symbol = hasAlert ? "bell.badge.fill" : "sparkles"
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "BrushCleaner")
        image?.isTemplate = true
        button.image = image
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Ensure bare SwiftPM executables appear in the Dock and bring the main UI window to the front
        NSApp.setActivationPolicy(.regular)
        applyCustomAppIconIfNeeded()
        NSApp.activate(ignoringOtherApps: true)

        let showWidget = UserDefaults.standard.object(forKey: "brushcleaner.showMenuBarWidget") as? Bool ?? true
        let watcherEnabled = UserDefaults.standard.object(forKey: "brushcleaner.trashWatcherEnabled") as? Bool ?? true
        Task { @MainActor in
            StatusBarController.shared.setVisible(showWidget)
            if watcherEnabled {
                AppState.shared.startTrashWatcher()
            }
        }

        DispatchQueue.main.async {
            if let window = NSApplication.shared.windows.first(where: { $0.identifier?.rawValue == "main-window" || $0.canBecomeMain }) {
                window.delegate = self
                window.isMovableByWindowBackground = true
                window.titlebarAppearsTransparent = true
                window.backgroundColor = NSColor(red: 0.08, green: 0.07, blue: 0.15, alpha: 1.0)
                window.center()
                window.makeKeyAndOrderFront(nil)
            }
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func applyCustomAppIconIfNeeded() {
        // When running as a bare SwiftPM debug binary (outside a .app bundle), load the custom icon for the Dock
        if let bundleIcon = Bundle.main.path(forResource: "AppIcon", ofType: "icns"),
           let img = NSImage(contentsOfFile: bundleIcon) {
            NSApp.applicationIconImage = img
            return
        }
        let fallbackPaths = [
            "assets/AppIcon.icns",
            "assets/AppIcon-1024.png",
            "../../assets/AppIcon.icns",
            "../../assets/AppIcon-1024.png"
        ]
        for rel in fallbackPaths {
            if FileManager.default.fileExists(atPath: rel),
               let img = NSImage(contentsOfFile: rel) {
                NSApp.applicationIconImage = img
                return
            }
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        // Only hide to Menu Bar if the Status Bar Widget is enabled; otherwise allow normal close/quit
        let showWidget = UserDefaults.standard.object(forKey: "brushcleaner.showMenuBarWidget") as? Bool ?? true
        if showWidget {
            AppState.shared.optimizeMemoryOnWindowClose()
            sender.orderOut(nil)
            return false
        }
        return true
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            AppState.shared.restoreRegularActivationPolicy()
            if let window = NSApplication.shared.windows.first(where: { $0.canBecomeMain }) {
                window.makeKeyAndOrderFront(nil)
            }
        }
        return true
    }
}
