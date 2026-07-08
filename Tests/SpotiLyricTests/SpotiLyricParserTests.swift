import XCTest
@testable import SpotiLyric

final class SpotifyParserTests: XCTestCase {
    func testParsesSpotifyPayload() throws {
        let separator = "\u{1F}"
        let payload = [
            "Song", "Artist", "Album", "spotify:track:123",
            "240000", "12.5", "playing", "https://example.com/cover.jpg"
        ].joined(separator: separator)

        let result = try XCTUnwrap(SpotifyAppleScriptProvider.parse(payload))

        XCTAssertEqual(result.track.title, "Song")
        XCTAssertEqual(result.track.duration, 240)
        XCTAssertEqual(result.position, 12.5)
        XCTAssertEqual(result.state, .playing)
    }
}
