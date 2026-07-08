import SwiftUI
import AppKit

struct DiagnosticsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var logText = SpotLogger.recentLines()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("当前状态")
                    .font(.headline)

                Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 6) {
                    diagnosticRow("状态", model.statusText)
                    diagnosticRow("歌曲", model.trackSubtitle ?? "无")
                    diagnosticRow("当前歌词", model.currentLine)
                    diagnosticRow("显示方式", currentPresentation)
                    diagnosticRow("菜单栏", currentMenuBarMode)
                    diagnosticRow("日志文件", SpotLogger.logFileURL.path)
                }
                .font(.system(.caption, design: .rounded))
            }

            Divider()

            HStack {
                Text("最近日志")
                    .font(.headline)
                Spacer()
                Button("刷新") {
                    refresh()
                }
                Button("打开日志文件") {
                    NSWorkspace.shared.open(SpotLogger.logFileURL)
                }
                Button("在 Finder 中显示") {
                    NSWorkspace.shared.activateFileViewerSelecting([SpotLogger.logFileURL])
                }
            }

            ScrollView {
                Text(logText)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
            }
            .background(Color(nsColor: .textBackgroundColor).opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(18)
        .frame(minWidth: 680, minHeight: 440)
        .onAppear(perform: refresh)
    }

    private var currentPresentation: String {
        (LyricsPresentationMode(rawValue: model.lyricsPresentationMode) ?? .menuBar).title
    }

    private var currentMenuBarMode: String {
        (MenuBarDisplayMode(rawValue: model.menuBarDisplayMode) ?? .lyrics).title
    }

    private func diagnosticRow(_ key: String, _ value: String) -> some View {
        GridRow {
            Text(key)
                .foregroundStyle(.secondary)
            Text(value)
                .textSelection(.enabled)
                .lineLimit(2)
        }
    }

    private func refresh() {
        logText = SpotLogger.recentLines()
    }
}
