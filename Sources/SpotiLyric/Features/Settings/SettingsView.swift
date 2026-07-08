import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Form {
            Section("显示") {
                Picker("歌词显示方式", selection: $model.lyricsPresentationMode) {
                    ForEach(LyricsPresentationMode.allCases) { mode in
                        Text(mode.title).tag(mode.rawValue)
                    }
                }

                Picker("菜单栏", selection: $model.menuBarDisplayMode) {
                    ForEach(MenuBarDisplayMode.allCases) { mode in
                        Text(mode.title).tag(mode.rawValue)
                    }
                }
                .disabled(!model.shouldDisplayLyricsInMenuBar)

                if model.shouldDisplayLyricsInMenuBar && MenuBarDisplayMode(rawValue: model.menuBarDisplayMode) == .lyrics {
                    Toggle("限制菜单栏歌词长度", isOn: $model.limitMenuBarLyricsLength)
                    if model.limitMenuBarLyricsLength {
                        HStack {
                            Text("最大字符数")
                            Slider(value: $model.menuBarMaxCharacters, in: 12...80, step: 1)
                            Text("\(Int(model.menuBarMaxCharacters))")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(width: 28)
                        }
                    }
                    Text("默认会尽量显示完整歌词；如果菜单栏太挤，可以打开长度限制。macOS 仍可能因为屏幕空间不足而压缩菜单栏项目。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if model.shouldDisplayOverlay {
                    Picker("悬浮窗位置", selection: $model.overlayPosition) {
                        ForEach(OverlayPosition.allCases) { position in
                            Text(position.title).tag(position.rawValue)
                        }
                    }
                    .onChange(of: model.overlayPosition) { model.refreshLayout() }

                    Toggle("显示玻璃背景", isOn: $model.showBackground)
                    if model.showBackground {
                        HStack {
                            Text("背景深度")
                            Slider(value: $model.backgroundOpacity, in: 0.06...0.45, step: 0.01)
                            Text("\(Int(model.backgroundOpacity * 100))%")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(width: 38)
                        }
                    }
                    Toggle("锁定并穿透鼠标", isOn: $model.ignoreMouse)

                    HStack {
                        Text("最大字号")
                        Slider(value: $model.fontSize, in: 14...36, step: 1)
                        Text("\(Int(model.fontSize))")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 28)
                    }
                    Text("未锁定时可以拖动窗口边缘调整大小；歌词字号会随窗口自动缩放。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("同步") {
                HStack {
                    Text("歌词偏移")
                    Slider(value: $model.lyricsOffset, in: -3...3, step: 0.05)
                    Text(String(format: "%+.2fs", model.lyricsOffset))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: 58)
                }
                Text("正值让歌词更早出现，负值让歌词稍晚出现。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Text("播放信息从本机 Spotify 读取，歌词由 LRCLIB 提供。首次运行时 macOS 会请求控制 Spotify 的权限。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 430)
    }
}
