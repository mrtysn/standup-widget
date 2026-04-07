import SwiftUI
import AppKit

@main
struct StandupWidgetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let contentView = StandupView()

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 500),
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .stationary]
        window.isMovableByWindowBackground = true
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden

        let hostingView = NSHostingView(rootView: contentView)
        hostingView.setFrameSize(hostingView.fittingSize)
        window.setContentSize(hostingView.fittingSize)
        window.contentView = hostingView

        // Restore saved position or default to bottom-left
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let savedX = UserDefaults.standard.double(forKey: "standupWindowX")
        let savedY = UserDefaults.standard.double(forKey: "standupWindowY")

        if savedX != 0 || savedY != 0 {
            window.setFrameOrigin(NSPoint(x: savedX, y: savedY))
        } else {
            let x = screen.minX + 20
            let y = screen.minY + 40
            window.setFrameOrigin(NSPoint(x: x, y: y))
        }

        window.orderFront(nil)

        NSApp.setActivationPolicy(.accessory)

        NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.window.orderFront(nil)
        }

        NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            guard let origin = self?.window.frame.origin else { return }
            UserDefaults.standard.set(origin.x, forKey: "standupWindowX")
            UserDefaults.standard.set(origin.y, forKey: "standupWindowY")
        }
    }
}
