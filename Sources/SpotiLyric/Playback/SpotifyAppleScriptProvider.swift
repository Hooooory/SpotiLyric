import AppKit
import Foundation

struct SpotifyAppleScriptProvider: PlaybackProviding {
    private static let separator = "\u{1F}"

    func currentPlayback() async throws -> PlaybackSnapshot? {
        try await Task.detached(priority: .utility) {
            var error: NSDictionary?
            guard let script = NSAppleScript(source: Self.script) else {
                throw PlaybackProviderError.appleScript("AppleScript 初始化失败")
            }
            let result = script.executeAndReturnError(&error)

            if let error {
                let message = error[NSAppleScript.errorMessage] as? String ?? error.description
                throw PlaybackProviderError.appleScript(message)
            }

            guard let payload = result.stringValue else { return nil }
            return try Self.parse(payload)
        }.value
    }

    static func parse(_ payload: String) throws -> PlaybackSnapshot? {
        if payload == "NOT_RUNNING" || payload == "NO_TRACK" {
            return nil
        }

        let values = payload.components(separatedBy: separator)
        guard values.count == 8,
              let durationMS = Double(values[4]),
              let position = Double(values[5]) else {
            throw PlaybackProviderError.malformedResponse
        }

        let state = PlaybackState(rawValue: values[6]) ?? .stopped
        let artworkURL = values[7].isEmpty ? nil : URL(string: values[7])
        let spotifyURL = values[3].isEmpty ? nil : values[3]

        return PlaybackSnapshot(
            track: TrackIdentity(
                title: values[0],
                artist: values[1],
                album: values[2],
                duration: durationMS / 1_000,
                spotifyURL: spotifyURL,
                artworkURL: artworkURL
            ),
            position: position,
            state: state,
            capturedAt: .now
        )
    }

    private static let script = """
    if application "Spotify" is running then
        tell application "Spotify"
            if player state is stopped then return "NO_TRACK"
            set currentItem to current track
            set itemName to name of currentItem
            set itemArtist to artist of currentItem
            set itemAlbum to album of currentItem
            set itemDuration to duration of currentItem
            set itemPosition to player position
            set itemState to player state as string
            try
                set itemSpotifyURL to spotify url of currentItem
            on error
                set itemSpotifyURL to ""
            end try
            try
                set itemArtworkURL to artwork url of currentItem
            on error
                set itemArtworkURL to ""
            end try
        end tell
    else
        return "NOT_RUNNING"
    end if

    set oldDelimiters to AppleScript's text item delimiters
    set AppleScript's text item delimiters to ASCII character 31
    set payload to {itemName, itemArtist, itemAlbum, itemSpotifyURL, itemDuration, itemPosition, itemState, itemArtworkURL} as text
    set AppleScript's text item delimiters to oldDelimiters
    return payload
    """
}
