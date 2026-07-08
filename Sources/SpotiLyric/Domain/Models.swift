import Foundation

struct TrackIdentity: Codable, Equatable, Sendable {
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval
    let spotifyURL: String?
    let artworkURL: URL?

    var cacheKey: String {
        let raw = "\(artist)|\(title)|\(album)|\(Int(duration.rounded()))"
        return raw
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9\\p{Han}]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }
}

enum PlaybackState: String, Codable, Sendable {
    case playing, paused, stopped
}

struct PlaybackSnapshot: Equatable, Sendable {
    let track: TrackIdentity
    let position: TimeInterval
    let state: PlaybackState
    let capturedAt: Date

    func estimatedPosition(at date: Date = .now) -> TimeInterval {
        guard state == .playing else { return position }
        return min(track.duration, max(0, position + date.timeIntervalSince(capturedAt)))
    }
}

struct LyricLine: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let timestamp: TimeInterval
    let text: String

    init(id: UUID = UUID(), timestamp: TimeInterval, text: String) {
        self.id = id
        self.timestamp = timestamp
        self.text = text
    }
}
