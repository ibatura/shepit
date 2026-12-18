import Foundation

/// Who spoke when in a transcript Teams or Zoom saved of a call (import names design §4), or Meet Caption Saver saved of a
/// Meet call (meet import names design §4). Only each cue's times and speaker are kept: the text is dropped as it is read.
public enum SpeakerTranscript {
    public struct Cue: Equatable, Sendable {
        /// Seconds from the file's start.
        public var start: TimeInterval
        public var end: TimeInterval
        public var speaker: String
    }

    public enum Problem: LocalizedError, Equatable {
        case notATranscript, noSpeakers

        public var errorDescription: String? {
            switch self {
            case .notATranscript: String(localized: "Shepit reads the .vtt that Teams and Zoom save and the .txt that Meet Caption Saver saves; this file is neither.")
            case .noSpeakers: String(localized: "This transcript has no speaker names.")
            }
        }
    }

    /// More than any transcript (a 6-hour `.vtt` is a few MB, a Meet file a few hundred KB).
    static let maxFileBytes = 10_000_000

    /// The cues of the file the author picked. One larger than any transcript is refused without reading past the limit,
    /// and so is one that isn't UTF-8 text.
    public static func cues(contentsOf file: URL) throws -> [Cue] {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: maxFileBytes + 1) ?? Data()
        guard data.count <= maxFileBytes, let text = String(data: data, encoding: .utf8) else { throw Problem.notATranscript }
        return try cues(text)
    }

    /// The cues that name a speaker: Teams' `<v Olena K.>text`, Zoom's `Olena K.: text`, Meet's `[10:02:15] Olena K.: text`.
    public static func cues(_ text: String) throws -> [Cue] {
        let text = text.trimmingPrefix("\u{FEFF}")
        // "\r\n" is one Character, and a newline.
        let lines = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init)
        return try text.hasPrefix("WEBVTT") ? webVTT(lines) : meet(lines)
    }

    /// Teams and Zoom: a timing line, then the cue's text.
    private static func webVTT(_ lines: [String]) throws -> [Cue] {
        var cues: [Cue] = [], timings = 0
        for (index, line) in lines.enumerated() {
            guard let timing = line.firstMatch(of: /^\s*([\d:.]+)\s+-->\s+([\d:.]+)/),
                  let start = seconds(timing.1), let end = seconds(timing.2) else { continue }
            timings += 1
            guard index + 1 < lines.count, let speaker = speaker(lines[index + 1]) else { continue }
            cues.append(Cue(start: start, end: end, speaker: speaker))
        }
        // Zoom's captions file has no names, yet a few of its lines have a colon in the text.
        guard !cues.isEmpty, cues.count * 2 >= timings else { throw Problem.noSpeakers }
        return cues
    }

    /// Meet Caption Saver: the time of day on every line, no end. A cue starts at its time less the first cue's, and lasts
    /// half a second a word, at least half a second, as Shepit's own lines with no seconds do.
    private static func meet(_ lines: [String]) throws -> [Cue] {
        var cues: [Cue] = [], day = 0.0, last: TimeInterval?, origin: TimeInterval?
        for line in lines {
            // The name starts with a non-space, so a long run of spaces can't make the match backtrack over it.
            guard let cue = line.firstMatch(of: /^\s*\[((?:[01]?\d|2[0-3]):[0-5]\d:[0-5]\d)\]\s+(\S.*?): (.*)$/),
                  let clock = seconds(cue.1) else { continue }
            var time = clock + day
            if let last, time < last - 43_200 { day += 86_400; time += 86_400 } // past midnight
            last = time
            origin = origin ?? time
            let start = time - origin!, words = cue.3.split(whereSeparator: \.isWhitespace).count
            cues.append(Cue(start: start, end: start + max(Double(words) / 2, 0.5), speaker: cue.2.trimmingCharacters(in: .whitespaces)))
        }
        guard !cues.isEmpty, cues.count * 2 >= lines.count(where: { !$0.allSatisfy(\.isWhitespace) }) else { throw Problem.notATranscript }
        return cues
    }

    /// `01:02:03.450` or `02:03.450`.
    private static func seconds(_ text: Substring) -> TimeInterval? {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false).map { Double($0) }
        guard (2...3).contains(parts.count), !parts.contains(nil) else { return nil }
        return parts.reduce(0) { $0 * 60 + $1! }
    }

    /// The speaker a cue's first line of text names, trimmed and as written; nil when it names none.
    private static func speaker(_ line: String) -> String? {
        let name = if let voice = line.firstMatch(of: /^<v(?:\.[^\s>]+)*\s+([^>]+)>/) { String(voice.1) } // <v.loud Olena K.> too
            else if let colon = line.range(of: ": ") { String(line[..<colon.lowerBound]) }
            else { "" }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? nil : trimmed
    }
}
