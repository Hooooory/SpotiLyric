import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(model.playback?.track.title ?? "SpotiLyric")
                    .font(.headline)
                    .lineLimit(1)
                Text(model.playback?.track.artist ?? model.statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Divider()

            Text(model.currentLine)
                .font(.system(.body, design: .rounded, weight: .medium))
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            Button(overlayButtonTitle) {
                model.toggleOverlay()
            }
            .keyboardShortcut("l")

            Button("设置…") {
                NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                NSApp.activate(ignoringOtherApps: true)
            }
            .keyboardShortcut(",")

            Button("诊断信息…") {
                DiagnosticsWindowController.shared.show(model: model)
            }
            .keyboardShortcut("d")

            Button("退出 SpotiLyric") {
                SpotLogger.info("App terminating from menu bar")
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(14)
        .frame(width: 290)
    }

    private var overlayButtonTitle: String {
        if !model.shouldDisplayOverlay {
            return "启用悬浮歌词"
        }
        return model.isOverlayVisible ? "隐藏悬浮歌词" : "显示悬浮歌词"
    }
}
