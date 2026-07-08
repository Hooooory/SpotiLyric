import Foundation

actor LyricsRepository {
    private let client: LRCLIBClient
    private let cache: LyricsCache

    init(client: LRCLIBClient = LRCLIBClient(), cache: LyricsCache = LyricsCache()) {
        self.client = client
        self.cache = cache
    }

    func lyrics(for track: TrackIdentity) async throws -> [LyricLine] {
        if let cached = await cache.load(for: track), !cached.isEmpty {
            SpotLogger.info("Lyrics cache hit: \(track.cacheKey), \(cached.count) lines")
            return cached
        }

        SpotLogger.info("Lyrics cache miss: \(track.cacheKey)")
        let result = try await client.fetch(track: track)
        guard !result.instrumental else {
            SpotLogger.info("Track marked instrumental by LRCLIB: \(track.title) — \(track.artist)")
            return []
        }
        guard let synced = result.syncedLyrics, !synced.isEmpty else {
            SpotLogger.warning("Lyrics found but no synced lyrics: \(track.title) — \(track.artist)")
            throw LyricsError.noSyncedLyrics
        }

        let lines = LRCParser.parse(synced)
        guard !lines.isEmpty else {
            SpotLogger.warning("Synced lyrics were present but parser returned no lines: \(track.title) — \(track.artist)")
            throw LyricsError.noSyncedLyrics
        }
        await cache.save(lines, for: track)
        return lines
    }
}
