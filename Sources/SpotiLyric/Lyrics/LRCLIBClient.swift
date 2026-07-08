import Foundation

struct LyricsResult: Codable, Sendable {
    let syncedLyrics: String?
    let plainLyrics: String?
    let instrumental: Bool
}

struct LRCLIBSearchResult: Codable, Sendable {
    let id: Int?
    let trackName: String
    let artistName: String
    let albumName: String?
    let duration: Double?
    let syncedLyrics: String?
    let plainLyrics: String?
    let instrumental: Bool

    var lyricsResult: LyricsResult {
        LyricsResult(
            syncedLyrics: syncedLyrics,
            plainLyrics: plainLyrics,
            instrumental: instrumental
        )
    }
}

enum LyricsError: LocalizedError {
    case invalidURL
    case notFound
    case noSyncedLyrics
    case server(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "歌词请求地址无效"
        case .notFound: return "暂时没有找到这首歌的歌词"
        case .noSyncedLyrics: return "找到了歌词，但它没有时间轴"
        case .server(let code): return "歌词服务返回错误（\(code)）"
        }
    }
}

struct LRCLIBClient: Sendable {
    var session: URLSession = .shared

    func fetch(track: TrackIdentity) async throws -> LyricsResult {
        let cleanTitle = Self.cleanTitle(track.title)
        do {
            return try await fetchExact(track: track, cleanTitle: cleanTitle)
        } catch LyricsError.notFound {
            SpotLogger.info("LRCLIB exact lookup missed; trying fuzzy search for '\(cleanTitle)' — \(track.artist)")
            return try await search(track: track, cleanTitle: cleanTitle)
        }
    }

    private func fetchExact(track: TrackIdentity, cleanTitle: String) async throws -> LyricsResult {
        let queryItems = [
            URLQueryItem(name: "track_name", value: cleanTitle),
            URLQueryItem(name: "artist_name", value: track.artist),
            URLQueryItem(name: "album_name", value: track.album),
            URLQueryItem(name: "duration", value: String(Int(track.duration.rounded())))
        ]
        let data = try await request(path: "/api/get", queryItems: queryItems, label: "exact")
        let result = try JSONDecoder().decode(LyricsResult.self, from: data)
        SpotLogger.info("LRCLIB exact decoded: instrumental=\(result.instrumental), hasSynced=\(!(result.syncedLyrics ?? "").isEmpty), hasPlain=\(!(result.plainLyrics ?? "").isEmpty)")
        return result
    }

    private func search(track: TrackIdentity, cleanTitle: String) async throws -> LyricsResult {
        let queryItems = [
            URLQueryItem(name: "track_name", value: cleanTitle),
            URLQueryItem(name: "artist_name", value: track.artist)
        ]
        let data = try await request(path: "/api/search", queryItems: queryItems, label: "search")
        let results = try JSONDecoder().decode([LRCLIBSearchResult].self, from: data)
        SpotLogger.info("LRCLIB search decoded: \(results.count) candidate(s)")

        guard let best = bestMatch(for: track, cleanTitle: cleanTitle, candidates: results) else {
            SpotLogger.warning("LRCLIB search found no usable candidate for '\(cleanTitle)' — \(track.artist)")
            throw LyricsError.notFound
        }

        SpotLogger.info("LRCLIB search selected: id=\(best.id.map(String.init) ?? "unknown"), title='\(best.trackName)', artist='\(best.artistName)', album='\(best.albumName ?? "")', duration=\(Int((best.duration ?? 0).rounded()))s, hasSynced=\(!(best.syncedLyrics ?? "").isEmpty), hasPlain=\(!(best.plainLyrics ?? "").isEmpty)")
        return best.lyricsResult
    }

    private func request(path: String, queryItems: [URLQueryItem], label: String) async throws -> Data {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "lrclib.net"
        components.path = path
        components.queryItems = queryItems
        guard let url = components.url else { throw LyricsError.invalidURL }
        let query = queryItems
            .map { "\($0.name)='\($0.value ?? "")'" }
            .joined(separator: ", ")
        SpotLogger.info("LRCLIB \(label) request: \(query)")

        var request = URLRequest(url: url)
        request.setValue("SpotiLyric/0.1 (open-source macOS lyrics client)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 12

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw LyricsError.server(0) }
        SpotLogger.info("LRCLIB \(label) response: HTTP \(http.statusCode), \(data.count) bytes")
        if http.statusCode == 404 {
            throw LyricsError.notFound
        }
        guard (200..<300).contains(http.statusCode) else {
            throw LyricsError.server(http.statusCode)
        }
        return data
    }

    private func bestMatch(
        for track: TrackIdentity,
        cleanTitle: String,
        candidates: [LRCLIBSearchResult]
    ) -> LRCLIBSearchResult? {
        candidates
            .map { candidate in
                (candidate, score(candidate, track: track, cleanTitle: cleanTitle))
            }
            .filter { $0.1 > 0 }
            .max { $0.1 < $1.1 }?
            .0
    }

    private func score(
        _ candidate: LRCLIBSearchResult,
        track: TrackIdentity,
        cleanTitle: String
    ) -> Int {
        var score = 0
        let candidateTitle = Self.normalized(candidate.trackName)
        let targetTitle = Self.normalized(cleanTitle)
        let candidateArtist = Self.normalized(candidate.artistName)
        let targetArtist = Self.normalized(track.artist)
        let candidateAlbum = Self.normalized(candidate.albumName ?? "")
        let targetAlbum = Self.normalized(track.album)

        if candidateTitle == targetTitle {
            score += 60
        } else if candidateTitle.contains(targetTitle) || targetTitle.contains(candidateTitle) {
            score += 35
        }

        if candidateArtist == targetArtist {
            score += 35
        } else if candidateArtist.contains(targetArtist) || targetArtist.contains(candidateArtist) {
            score += 18
        }

        if !targetAlbum.isEmpty && candidateAlbum == targetAlbum {
            score += 12
        }

        if let duration = candidate.duration {
            let difference = abs(duration - track.duration)
            if difference <= 2 {
                score += 20
            } else if difference <= 5 {
                score += 12
            } else if difference <= 10 {
                score += 5
            }
        }

        if !(candidate.syncedLyrics ?? "").isEmpty {
            score += 25
        } else if !(candidate.plainLyrics ?? "").isEmpty {
            score += 5
        }

        return score >= 55 ? score : 0
    }

    static func cleanTitle(_ title: String) -> String {
        title
            .replacingOccurrences(
                of: #"\s*[\(\[](?:remaster(?:ed)?|deluxe|live|mono|stereo)[^\)\]]*[\)\]]"#,
                with: "",
                options: [.regularExpression, .caseInsensitive]
            )
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func normalized(_ value: String) -> String {
        value
            .folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: .current)
            .lowercased()
            .replacingOccurrences(of: #"[^\p{L}\p{N}\p{Han}\p{Hiragana}\p{Katakana}]+"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
