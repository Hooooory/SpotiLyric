import AppKit
import SwiftUI

@MainActor
final class OverlayPanelController {
    static let shared = OverlayPanelController()

    private var panel: NSPanel?
    private weak var model: AppModel?
    private var hasActivePlayback = false
    private var resizeStartFrame: NSRect?
    private let frameAutosaveName = "SpotiLyricOverlayV2"

    private init() {}

    func show(model: AppModel) {
        self.model = model
        if panel == nil {
            panel = makePanel(model: model)
            updateLayout()
            if panel?.setFrameUsingName(frameAutosaveName) == false {
                updateLayout()
            }
        }
        updateVisibility()
    }

    func setVisible(_ visible: Bool) {
        updateVisibility()
    }

    func setPlaybackActive(_ active: Bool) {
        hasActivePlayback = active
        updateVisibility()
    }

    func setIgnoresMouse(_ ignoresMouse: Bool) {
        panel?.ignoresMouseEvents = ignoresMouse
    }

    func beginResize() {
        resizeStartFrame = panel?.frame
    }

    func updateResize(translation: CGSize) {
        guard let panel else { return }
        if resizeStartFrame == nil {
            resizeStartFrame = panel.frame
        }
        guard let start = resizeStartFrame else { return }
        let width = min(panel.maxSize.width, max(panel.minSize.width, start.width + translation.width))
        let height = min(panel.maxSize.height, max(panel.minSize.height, start.height + translation.height))
        let frame = NSRect(
            x: start.minX,
            y: start.maxY - height,
            width: width,
            height: height
        )
        panel.setFrame(frame, display: true)
    }

    func endResize() {
        panel?.saveFrame(usingName: frameAutosaveName)
        resizeStartFrame = nil
    }

    func updateLayout() {
        guard let panel, let model, let screen = preferredScreen else { return }
        let mode = OverlayPosition(rawValue: model.overlayPosition) ?? .desktop
        let size = mode == .notch
            ? NSSize(width: 340, height: 64)
            : NSSize(width: 400, height: 84)

        let x = screen.frame.midX - size.width / 2
        let y: CGFloat
        switch mode {
        case .notch:
            y = screen.visibleFrame.maxY - size.height - 8
        case .desktop:
            y = screen.visibleFrame.minY + screen.visibleFrame.height * 0.16
        }
        panel.setFrame(NSRect(origin: NSPoint(x: x, y: y), size: size), display: true, animate: true)
    }

    func updateVisibility() {
        guard let model else { return }
        if model.shouldDisplayOverlay && model.isOverlayVisible && hasActivePlayback {
            panel?.orderFrontRegardless()
        } else {
            panel?.orderOut(nil)
        }
    }

    private var preferredScreen: NSScreen? {
        NSScreen.main ?? NSScreen.screens.first
    }

    private func makePanel(model: AppModel) -> NSPanel {
        let panel = NSPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel, .resizable],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.minSize = NSSize(width: 240, height: 58)
        panel.maxSize = NSSize(width: 1_000, height: 260)
        panel.setFrameAutosaveName(frameAutosaveName)
        panel.contentView = NSHostingView(
            rootView: DesktopLyricsView().environmentObject(model)
        )
        return panel
    }
}
