import Foundation

actor LyricsCache {
    private let directory: URL

    init() {
        let base = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first!
        directory = base.appendingPathComponent("SpotiLyric/Lyrics", isDirectory: true)
    }

    func load(for track: TrackIdentity) -> [LyricLine]? {
        let url = directory.appendingPathComponent(track.cacheKey).appendingPathExtension("json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode([LyricLine].self, from: data)
    }

    func save(_ lines: [LyricLine], for track: TrackIdentity) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(lines)
            let url = directory.appendingPathComponent(track.cacheKey).appendingPathExtension("json")
            try data.write(to: url, options: .atomic)
            SpotLogger.info("Lyrics cached: \(track.cacheKey), \(lines.count) lines")
        } catch {
            // A cache failure must never interrupt live lyrics.
            SpotLogger.warning("Failed to save lyrics cache for \(track.cacheKey): \(error.localizedDescription)")
        }
    }
}
