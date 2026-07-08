import AppKit
import Combine
import SwiftUI

@MainActor
final class MenuBarController: NSObject {
    static let shared = MenuBarController()

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private weak var model: AppModel?
    private var cancellable: AnyCancellable?

    private override init() {
        super.init()

        popover.behavior = .transient
        popover.animates = true
    }

    func configure(model: AppModel) {
        self.model = model

        popover.contentViewController = NSHostingController(
            rootView: MenuBarView()
                .environmentObject(model)
        )

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(togglePopover(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        cancellable = model.objectWillChange.sink { [weak self] _ in
            Task { @MainActor in
                self?.update()
            }
        }

        update()
    }

    func update() {
        guard let model, let button = statusItem.button else { return }

        switch MenuBarDisplayMode(rawValue: model.menuBarDisplayMode) ?? .lyrics {
        case .lyrics:
            statusItem.isVisible = true
            button.toolTip = model.menuBarTooltip

            if !model.shouldDisplayLyricsInMenuBar || model.menuBarTitle.isEmpty {
                statusItem.length = NSStatusItem.squareLength
                button.title = ""
                button.image = NSImage(systemSymbolName: "quote.bubble.fill", accessibilityDescription: "SpotiLyric")
            } else {
                statusItem.length = NSStatusItem.variableLength
                button.image = nil
                button.title = "♪ \(model.menuBarTitle)"
            }

        case .icon:
            statusItem.isVisible = true
            statusItem.length = NSStatusItem.squareLength
            button.title = ""
            button.toolTip = model.menuBarTooltip
            button.image = NSImage(systemSymbolName: "quote.bubble.fill", accessibilityDescription: "SpotiLyric")
        }
    }

    @objc private func togglePopover(_ sender: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
