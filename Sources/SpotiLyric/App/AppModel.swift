import AppKit
import Combine
import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var playback: PlaybackSnapshot?
    @Published private(set) var lyrics: [LyricLine] = []
    @Published private(set) var activeIndex: Int?
    @Published private(set) var statusText = "等待 Spotify 播放音乐"
    @Published private(set) var isLoadingLyrics = false

    @Published var isOverlayVisible = true {
        didSet {
            SpotLogger.info("Overlay visibility changed: \(isOverlayVisible)")
            OverlayPanelController.shared.setVisible(isOverlayVisible)
        }
    }

    @AppStorage("lyricsOffset") var lyricsOffset = 0.0
    @AppStorage("lyricsPresentationMode") var lyricsPresentationMode = LyricsPresentationMode.menuBar.rawValue {
        didSet {
            SpotLogger.info("Lyrics presentation mode changed: \(lyricsPresentationMode)")
            applyPresentationMode()
        }
    }
    @AppStorage("overlayPosition") var overlayPosition = OverlayPosition.desktop.rawValue
    @AppStorage("fontSizeV3") var fontSize = 20.0
    @AppStorage("showBackground") var showBackground = true
    @AppStorage("backgroundOpacity") var backgroundOpacity = 0.18
    @AppStorage("menuBarDisplayMode") var menuBarDisplayMode = MenuBarDisplayMode.lyrics.rawValue {
        didSet {
            SpotLogger.info("Menu bar display mode changed: \(menuBarDisplayMode)")
            MenuBarController.shared.update()
        }
    }
    @AppStorage("limitMenuBarLyricsLength") var limitMenuBarLyricsLength = false {
        didSet { MenuBarController.shared.update() }
    }
    @AppStorage("menuBarMaxCharacters") var menuBarMaxCharacters = 34.0 {
        didSet { MenuBarController.shared.update() }
    }
    @AppStorage("ignoreMouse") var ignoreMouse = false {
        didSet { OverlayPanelController.shared.setIgnoresMouse(ignoreMouse) }
    }

    private let provider: any PlaybackProviding
    private let repository: LyricsRepository
    private var monitoringTask: Task<Void, Never>?
    private var lastProviderFetch = Date.distantPast
    private var loadedTrackKey: String?
    private var didLogNoPlayback = false
    private var lastPlaybackErrorMessage: String?

    init(
        provider: any PlaybackProviding = SpotifyAppleScriptProvider(),
        repository: LyricsRepository = LyricsRepository()
    ) {
        self.provider = provider
        self.repository = repository
    }

    var currentLine: String {
        guard let activeIndex, lyrics.indices.contains(activeIndex) else {
            if isLoadingLyrics { return "正在寻找歌词…" }
            return statusText
        }
        return lyrics[activeIndex].text
    }

    var nextLine: String? {
        guard let activeIndex else { return nil }
        let next = activeIndex + 1
        return lyrics.indices.contains(next) ? lyrics[next].text : nil
    }

    var trackSubtitle: String? {
        guard let track = playback?.track else { return nil }
        return "\(track.title) · \(track.artist)"
    }

    var shouldDisplayOverlay: Bool {
        let mode = LyricsPresentationMode(rawValue: lyricsPresentationMode) ?? .menuBar
        return mode.showsOverlay
    }

    var shouldDisplayLyricsInMenuBar: Bool {
        let mode = LyricsPresentationMode(rawValue: lyricsPresentationMode) ?? .menuBar
        return mode.showsMenuBarLyrics
    }

    var menuBarTitle: String {
        guard
            shouldDisplayLyricsInMenuBar,
            MenuBarDisplayMode(rawValue: menuBarDisplayMode) == .lyrics,
            let activeIndex,
            lyrics.indices.contains(activeIndex)
        else {
            return ""
        }

        return formattedForMenuBar(lyrics[activeIndex].text)
    }

    var menuBarTooltip: String {
        if let trackSubtitle {
            return "\(currentLine)\n\(trackSubtitle)"
        }
        return currentLine
    }

    func start() {
        guard monitoringTask == nil else { return }
        SpotLogger.info("Monitoring started")
        OverlayPanelController.shared.show(model: self)
        OverlayPanelController.shared.setPlaybackActive(false)
        OverlayPanelController.shared.setIgnoresMouse(ignoreMouse)

        monitoringTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.tick()
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    func stop() {
        SpotLogger.info("Monitoring stopped")
        monitoringTask?.cancel()
        monitoringTask = nil
    }

    func toggleOverlay() {
        if shouldDisplayOverlay {
            isOverlayVisible.toggle()
        } else {
            lyricsPresentationMode = LyricsPresentationMode.both.rawValue
            isOverlayVisible = true
        }
    }

    func closeOverlay() {
        isOverlayVisible = false
    }

    func refreshLayout() {
        OverlayPanelController.shared.updateLayout()
    }

    func applyPresentationMode() {
        OverlayPanelController.shared.updateVisibility()
        MenuBarController.shared.update()
    }

    private func tick() async {
        if Date().timeIntervalSince(lastProviderFetch) >= 1 {
            lastProviderFetch = .now
            await refreshPlayback()
        }
        updateActiveLine()
    }

    private func refreshPlayback() async {
        do {
            let snapshot = try await provider.currentPlayback()
            playback = snapshot
            MenuBarController.shared.update()

            guard let snapshot else {
                if !didLogNoPlayback {
                    SpotLogger.info("Spotify has no active track or is not running")
                    didLogNoPlayback = true
                }
                statusText = "打开 Spotify 并播放一首歌"
                lyrics = []
                activeIndex = nil
                loadedTrackKey = nil
                OverlayPanelController.shared.setPlaybackActive(false)
                MenuBarController.shared.update()
                return
            }

            didLogNoPlayback = false
            lastPlaybackErrorMessage = nil
            OverlayPanelController.shared.setPlaybackActive(true)
            statusText = snapshot.state == .paused ? "已暂停" : "正在播放"
            let key = snapshot.track.cacheKey
            guard key != loadedTrackKey else { return }

            SpotLogger.info("Track changed: \(snapshot.track.title) — \(snapshot.track.artist) [album=\(snapshot.track.album), duration=\(Int(snapshot.track.duration.rounded()))s, state=\(snapshot.state.rawValue)]")
            loadedTrackKey = key
            lyrics = []
            activeIndex = nil
            isLoadingLyrics = true

            do {
                lyrics = try await repository.lyrics(for: snapshot.track)
                statusText = lyrics.isEmpty ? "纯音乐" : "正在播放"
                SpotLogger.info("Lyrics loaded for '\(snapshot.track.title)': \(lyrics.count) synced lines")
            } catch {
                statusText = error.localizedDescription
                SpotLogger.error("Lyrics failed for '\(snapshot.track.title)' — \(snapshot.track.artist): \(error.localizedDescription)")
            }
            isLoadingLyrics = false
            MenuBarController.shared.update()
        } catch {
            playback = nil
            lyrics = []
            activeIndex = nil
            loadedTrackKey = nil
            OverlayPanelController.shared.setPlaybackActive(false)
            statusText = error.localizedDescription
            if lastPlaybackErrorMessage != error.localizedDescription {
                SpotLogger.error("Spotify playback read failed: \(error.localizedDescription)")
                lastPlaybackErrorMessage = error.localizedDescription
            }
            MenuBarController.shared.update()
        }
    }

    private func updateActiveLine() {
        guard let playback, !lyrics.isEmpty else {
            if activeIndex != nil {
                activeIndex = nil
                MenuBarController.shared.update()
            }
            return
        }

        let position = playback.estimatedPosition() + lyricsOffset
        var low = 0
        var high = lyrics.count
        while low < high {
            let middle = (low + high) / 2
            if lyrics[middle].timestamp <= position {
                low = middle + 1
            } else {
                high = middle
            }
        }
        let newIndex = low > 0 ? low - 1 : nil
        if activeIndex != newIndex {
            activeIndex = newIndex
            MenuBarController.shared.update()
        }
    }

    private func formattedForMenuBar(_ text: String) -> String {
        let normalized = text
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard limitMenuBarLyricsLength else { return normalized }

        let limit = max(8, Int(menuBarMaxCharacters))
        guard normalized.count > limit else { return normalized }

        let endIndex = normalized.index(normalized.startIndex, offsetBy: limit)
        return String(normalized[..<endIndex]).trimmingCharacters(in: .whitespaces) + "…"
    }
}

enum OverlayPosition: String, CaseIterable, Identifiable {
    case desktop
    case notch

    var id: String { rawValue }
    var title: String { self == .desktop ? "桌面歌词" : "顶部迷你歌词" }
}

enum LyricsPresentationMode: String, CaseIterable, Identifiable {
    case menuBar
    case overlay
    case both

    var id: String { rawValue }

    var title: String {
        switch self {
        case .menuBar: "仅菜单栏歌词"
        case .overlay: "仅悬浮窗歌词"
        case .both: "菜单栏 + 悬浮窗"
        }
    }

    var showsMenuBarLyrics: Bool {
        self == .menuBar || self == .both
    }

    var showsOverlay: Bool {
        self == .overlay || self == .both
    }
}

enum MenuBarDisplayMode: String, CaseIterable, Identifiable {
    case icon
    case lyrics

    var id: String { rawValue }

    var title: String {
        switch self {
        case .icon: "仅显示图标"
        case .lyrics: "显示当前歌词"
        }
    }
}
