import Foundation

enum SpotLogger {
    static let logFileURL: URL = {
        let base = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first!
        return base
            .appendingPathComponent("Logs", isDirectory: true)
            .appendingPathComponent("SpotiLyric", isDirectory: true)
            .appendingPathComponent("spotilyric.log")
    }()

    private static let queue = DispatchQueue(label: "SpotiLyric.SpotLogger")
    private static let dateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    static func info(_ message: String) {
        write(level: "INFO", message)
    }

    static func warning(_ message: String) {
        write(level: "WARN", message)
    }

    static func error(_ message: String) {
        write(level: "ERROR", message)
    }

    static func recentLines(limit: Int = 300) -> String {
        guard let data = try? Data(contentsOf: logFileURL),
              let content = String(data: data, encoding: .utf8) else {
            return "暂无日志。"
        }

        let lines = content.split(separator: "\n", omittingEmptySubsequences: false)
        return lines.suffix(limit).joined(separator: "\n")
    }

    private static func write(level: String, _ message: String) {
        let line = "[\(dateFormatter.string(from: .now))] [\(level)] \(message)\n"
        print(line, terminator: "")

        queue.async {
            do {
                let directory = logFileURL.deletingLastPathComponent()
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

                if !FileManager.default.fileExists(atPath: logFileURL.path) {
                    try Data().write(to: logFileURL)
                }

                let handle = try FileHandle(forWritingTo: logFileURL)
                try handle.seekToEnd()
                try handle.write(contentsOf: Data(line.utf8))
                try handle.close()
                trimIfNeeded()
            } catch {
                print("[SpotiLyric] Failed to write log: \(error.localizedDescription)")
            }
        }
    }

    private static func trimIfNeeded() {
        let maxBytes = 1_000_000
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: logFileURL.path),
              let size = attributes[.size] as? Int,
              size > maxBytes,
              let content = try? String(contentsOf: logFileURL, encoding: .utf8) else {
            return
        }

        let lines = content.split(separator: "\n", omittingEmptySubsequences: false)
        let trimmed = lines.suffix(2_000).joined(separator: "\n")
        try? trimmed.write(to: logFileURL, atomically: true, encoding: .utf8)
    }
}
