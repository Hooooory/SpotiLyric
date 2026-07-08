import XCTest
@testable import SpotiLyric

final class LRCParserTests: XCTestCase {
    func testParsesAndSortsTimestampedLines() {
        let source = """
        [00:12.50]Second line
        [00:01.2][00:03.250]First line
        [ar:Artist]
        """

        let lines = LRCParser.parse(source)

        XCTAssertEqual(lines.map(\.text), ["First line", "First line", "Second line"])
        XCTAssertEqual(lines.map(\.timestamp), [1.2, 3.25, 12.5])
    }

    func testIgnoresMetadataAndEmptyLines() {
        XCTAssertTrue(LRCParser.parse("[ar:Artist]\n[00:01.00]   ").isEmpty)
    }
}
