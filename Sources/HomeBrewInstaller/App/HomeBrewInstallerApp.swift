import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var toolbarObserver: NSObjectProtocol?
    private var toolbarRemovalCount = 0
    private static let maxToolbarRemovals = 100

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        NSApp.windows.first?.makeKeyAndOrderFront(nil)

        // SwiftUI adds the sidebar toggle back to the window toolbar whenever
        // the window updates, and `.toolbar(removing:)` doesn't stop that. Strip
        // it on updates instead of polling on a repeating timer; the cap keeps a
        // pathological re-add from turning into an endless fight.
        toolbarObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didUpdateNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let window = notification.object as? NSWindow else { return }
            self?.removeSidebarToggle(from: window)
        }

        NSApp.windows.forEach { removeSidebarToggle(from: $0) }
    }

    deinit {
        if let toolbarObserver {
            NotificationCenter.default.removeObserver(toolbarObserver)
        }
    }

    private func removeSidebarToggle(from window: NSWindow) {
        guard toolbarRemovalCount < Self.maxToolbarRemovals,
              let toolbar = window.toolbar else { return }

        let indexes = toolbar.items.indices.filter { Self.isSidebarToggle(toolbar.items[$0]) }
        for index in indexes.reversed() {
            toolbar.removeItem(at: index)
            toolbarRemovalCount += 1
        }
    }

    private static func isSidebarToggle(_ item: NSToolbarItem) -> Bool {
        if item.itemIdentifier == .toggleSidebar { return true }
        let raw = item.itemIdentifier.rawValue.lowercased()
        return raw.contains("togglesidebar") || raw.contains("sidebartoggle")
    }
}

@main
struct HomeBrewInstallerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
                .toolbar(removing: .sidebarToggle)
        }
        .windowResizability(.contentSize)
    }
}
