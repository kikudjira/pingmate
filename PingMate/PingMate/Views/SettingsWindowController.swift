import AppKit
import SwiftUI

@MainActor
class SettingsWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let settingsStorage: SettingsStorage
    private let pingService: PingService

    init(settingsStorage: SettingsStorage, pingService: PingService) {
        self.settingsStorage = settingsStorage
        self.pingService = pingService
        super.init()
    }

    func showWindow() {
        // The Login Items pane may have been used since the form was last open.
        settingsStorage.syncLoginItemState()

        if let window = window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let contentView = SettingsWindowView(
            storage: settingsStorage,
            pingService: pingService
        )

        // Fixed starting size instead of a one-shot `fittingSize` measurement: that height was
        // computed once at creation, so inline validation messages appearing later pushed the
        // bottom of the form out of the window.
        let screenHeight = NSScreen.main?.visibleFrame.height ?? 800
        let height = min(Tokens.Size.settingsWindowMin.height, screenHeight - 100)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: Tokens.Size.settingsWindowWidth, height: height),
            // Same chrome as the history window — `.fullSizeContentView` here made the two
            // windows render their backgrounds differently side by side.
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )

        window.title = "Settings"
        window.contentView = NSHostingView(rootView: contentView)
        // contentMinSize, not minSize: the latter measures the whole window, so the titlebar
        // ate ~28pt of the form and clipped the pinned footer at the minimum size.
        window.contentMinSize = Tokens.Size.settingsWindowMin
        window.titlebarAppearsTransparent = true
        window.center()
        window.setFrameAutosaveName("SettingsWindow")
        // The autosave restores position and size; keep the position but open at the form's
        // height, so a size saved by an older, taller layout does not leave a gap under it.
        let top = window.frame.maxY
        window.setContentSize(NSSize(width: window.contentLayoutRect.width, height: height))
        window.setFrameTopLeftPoint(NSPoint(x: window.frame.minX, y: top))
        window.isReleasedWhenClosed = false

        window.delegate = self
        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        Log.ui.info("Settings window opened")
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
