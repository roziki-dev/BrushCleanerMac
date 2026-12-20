import SwiftUI
import AppKit

@main
struct BrushCleanerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.openWindow) private var openWindow

    init() {
        BrushFonts.registerAll()
    }

    var body: some Scene {
        WindowGroup(id: "main-window") {
            MainView(state: AppState.shared)
                .background(
                    MainWindowBinder { window in
                        appDelegate.configureMainWindow(window)
                    }
                )
                .onAppear {
                    let openAction = openWindow
                    WindowOpenBridge.shared.reopenSceneWindow = {
                        openAction(id: "main-window")
                    }
                    Task {
                        await AppState.shared.scanAll()
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1120, height: 720)
    }
}

@MainActor
private final class WindowOpenBridge {
    static let shared = WindowOpenBridge()
    var reopenSceneWindow: (() -> Void)?
}

/// Reliably captures the underlying NSWindow of the SwiftUI WindowGroup as soon as it is mounted.
private struct MainWindowBinder: NSViewRepresentable {
    let onWindowAttached: (NSWindow) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { [weak view] in
            if let window = view?.window {
                onWindowAttached(window)
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { [weak nsView] in
            if let window = nsView?.window {
                onWindowAttached(window)
            }
        }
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
            button.image = makeStatusBarIcon(hasAlert: false)
            button.action = #selector(togglePopover(_:))
            button.target = self
        }

        let pop = NSPopover()
        pop.contentSize = NSSize(width: 320, height: 310)
        pop.behavior = .transient
        pop.animates = true
        pop.contentViewController = NSHostingController(
            rootView: MenuBarPopoverView(state: AppState.shared) { [weak self] in
                self?.openFullApplication()
            }
        )

        self.statusItem = item
        self.popover = pop
    }

    public func openFullApplication() {
        closePopover()
        AppDelegate.shared?.presentMainWindow()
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
        button.image = makeStatusBarIcon(hasAlert: hasAlert)
    }

    private func makeStatusBarIcon(hasAlert: Bool) -> NSImage? {
        let baseIcon: NSImage? = {
            if let named = NSImage(named: "StatusBarIcon") {
                return named
            }
            if let resPath = Bundle.main.path(forResource: "StatusBarIcon@2x", ofType: "png"),
               let img = NSImage(contentsOfFile: resPath) {
                return img
            }
            let devFallbacks = [
                "assets/StatusBarIcon@2x.png",
                "../../assets/StatusBarIcon@2x.png"
            ]
            for rel in devFallbacks {
                if FileManager.default.fileExists(atPath: rel),
                   let img = NSImage(contentsOfFile: rel) {
                    return img
                }
            }
            return NSImage(systemSymbolName: "paintbrush.pointed.fill", accessibilityDescription: "BrushCleaner")
        }()

        guard let source = baseIcon else { return nil }
        let targetSize = NSSize(width: 18, height: 18)

        let rendered = NSImage(size: targetSize, flipped: false) { rect in
            source.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
            if hasAlert {
                // Clear cut-out ring + solid template dot in top-right corner
                let dotRect = NSRect(x: 12.0, y: 12.0, width: 5.0, height: 5.0)
                let cutRect = dotRect.insetBy(dx: -1.0, dy: -1.0)
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current?.compositingOperation = .copy
                NSColor.clear.set()
                NSBezierPath(ovalIn: cutRect).fill()
                NSGraphicsContext.restoreGraphicsState()
                NSColor.black.set()
                NSBezierPath(ovalIn: dotRect).fill()
            }
            return true
        }
        rendered.isTemplate = true
        return rendered
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    static weak var shared: AppDelegate?
    private var mainWindow: NSWindow?

    override init() {
        super.init()
        AppDelegate.shared = self
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        BrushFonts.registerAll()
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

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let window = self.findCandidateMainWindow() {
                self.configureMainWindow(window)
                window.center()
                window.makeKeyAndOrderFront(nil)
            }
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func configureMainWindow(_ window: NSWindow) {
        guard mainWindow !== window else { return }
        mainWindow = window
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.isMovableByWindowBackground = true
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(red: 0.957, green: 0.961, blue: 0.969, alpha: 1.0)
    }

    private func findCandidateMainWindow() -> NSWindow? {
        if let mainWindow = mainWindow {
            return mainWindow
        }
        return NSApplication.shared.windows.first { win in
            !(win is NSPanel)
                && !win.className.contains("StatusBar")
                && !win.className.contains("Popover")
        }
    }

    @MainActor
    func presentMainWindow() {
        AppState.shared.restoreRegularActivationPolicy()
        applyCustomAppIconIfNeeded()

        // Allow one runloop tick after switching activationPolicy(.regular) so macOS promotes the window cleanly
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let window = self.findCandidateMainWindow() {
                if window.isMiniaturized {
                    window.deminiaturize(nil)
                }
                window.orderFrontRegardless()
                window.makeKeyAndOrderFront(nil)
            } else {
                WindowOpenBridge.shared.reopenSceneWindow?()
            }
            NSRunningApplication.current.activate(options: [.activateAllWindows])
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func applyCustomAppIconIfNeeded() {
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
            configureMainWindow(sender)
            AppState.shared.optimizeMemoryOnWindowClose()
            sender.orderOut(nil)
            return false
        }
        return true
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            Task { @MainActor in
                self.presentMainWindow()
            }
        }
        return true
    }
}
