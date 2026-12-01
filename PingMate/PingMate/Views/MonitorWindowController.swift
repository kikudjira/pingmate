import AppKit
import SwiftUI

@MainActor
class MonitorWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let pingService: PingService
    private let settingsStorage: SettingsStorage
    private let onOpenSettings: () -> Void

    init(pingService: PingService, settingsStorage: SettingsStorage, onOpenSettings: @escaping () -> Void) {
        self.pingService = pingService
        self.settingsStorage = settingsStorage
        self.onOpenSettings = onOpenSettings
        super.init()
    }

    func showWindow() {
        if let window = window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let contentView = MonitorWindowView(
            pingService: pingService,
            settingsStorage: settingsStorage,
            onOpenSettings: onOpenSettings
        )

        let window = NSWindow(
            contentRect: NSRect(
                x: 0, y: 0,
                width: Tokens.Size.monitorWindow.width,
                height: Tokens.Size.monitorWindow.height
            ),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )

        // Named after what the window shows, not after the app.
        window.title = "History"
        window.contentView = NSHostingView(rootView: contentView)
        window.center()
        window.setFrameAutosaveName("MonitorWindow")
        window.isReleasedWhenClosed = false
        window.contentMinSize = Tokens.Size.monitorWindowMin

        // Transparent titlebar with content underneath
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .visible

        window.delegate = self
        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        Log.ui.info("Monitor window opened")
    }

    func closeWindow() {
        window?.close()
    }

    // A closed window is let go, not kept for the next open: its hosting view stays subscribed
    // to the ping service while it lives, so a window closed hours ago still rebuilt its whole
    // view on every ping. The next open builds a new one; the frame autosave keeps its size and
    // position.
    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow, closing === window else { return }
        closing.contentView = nil
        window = nil
    }

    var isWindowVisible: Bool {
        window?.isVisible ?? false
    }
}
