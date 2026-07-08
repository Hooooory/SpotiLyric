import Foundation

enum LRCParser {
    private static let timestampRegex = try! NSRegularExpression(
        pattern: #"\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]"#
    )

    static func parse(_ source: String) -> [LyricLine] {
        var result: [LyricLine] = []

        for rawLine in source.components(separatedBy: .newlines) {
            let range = NSRange(rawLine.startIndex..., in: rawLine)
            let matches = timestampRegex.matches(in: rawLine, range: range)
            guard !matches.isEmpty, let lastMatch = matches.last,
                  let textStart = Range(lastMatch.range, in: rawLine)?.upperBound else {
                continue
            }

            let text = String(rawLine[textStart...]).trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { continue }

            for match in matches {
                guard let minuteRange = Range(match.range(at: 1), in: rawLine),
                      let secondRange = Range(match.range(at: 2), in: rawLine),
                      let minutes = Double(rawLine[minuteRange]),
                      let seconds = Double(rawLine[secondRange]) else {
                    continue
                }

                var fraction = 0.0
                if match.range(at: 3).location != NSNotFound,
                   let fractionRange = Range(match.range(at: 3), in: rawLine) {
                    let digits = String(rawLine[fractionRange])
                    fraction = (Double(digits) ?? 0) / pow(10, Double(digits.count))
                }

                result.append(LyricLine(timestamp: minutes * 60 + seconds + fraction, text: text))
            }
        }

        return result.sorted { $0.timestamp < $1.timestamp }
    }
}
