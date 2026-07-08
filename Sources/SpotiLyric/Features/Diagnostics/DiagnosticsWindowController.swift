import AppKit
import SwiftUI

@MainActor
final class DiagnosticsWindowController {
    static let shared = DiagnosticsWindowController()

    private var window: NSWindow?

    private init() {}

    func show(model: AppModel) {
        if window == nil {
            let controller = NSHostingController(
                rootView: DiagnosticsView()
                    .environmentObject(model)
            )
            let window = NSWindow(contentViewController: controller)
            window.title = "SpotiLyric 诊断信息"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.setContentSize(NSSize(width: 760, height: 520))
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }

        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
