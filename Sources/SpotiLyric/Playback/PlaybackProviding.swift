import Foundation

protocol PlaybackProviding: Sendable {
    func currentPlayback() async throws -> PlaybackSnapshot?
}

enum PlaybackProviderError: LocalizedError {
    case malformedResponse
    case appleScript(String)

    var errorDescription: String? {
        switch self {
        case .malformedResponse:
            return "无法解析 Spotify 返回的播放信息"
        case .appleScript(let message):
            return "无法读取 Spotify：\(message)"
        }
    }
}
