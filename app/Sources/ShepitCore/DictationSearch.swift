import Foundation

/// Search in the Dictations section (Dictations look design §5): the typed text found as one phrase, as a find bar does,
/// regardless of case, with the three apostrophes Ukrainian is typed with (’ ʼ ') taken as one. Letters with marks stay
/// letters of their own: "й" isn't "и", "ї" isn't "і".
public enum DictationSearch {
    /// A find among all of a search's finds: its number, the found dictation it is in and which of that one's finds.
    public struct Step: Equatable, Sendable {
        public var index: Int
        public var entry: Int
        public var find: Int
    }

    /// Where `query` is found in `text`, in order; none for an empty or all-space query.
    public static func ranges(of query: String, in text: String) -> [Range<String.Index>] {
        guard !query.allSatisfy(\.isWhitespace) else { return [] }
        // On UTF-16, where ’ ʼ and ' are one unit each, so the mapped text's ranges are the original's.
        let query = apostrophes(query), mapped = NSString(string: apostrophes(text))
        var ranges: [Range<String.Index>] = []
        var from = 0
        while from < mapped.length {
            let found = mapped.range(of: query, options: .caseInsensitive, range: NSRange(location: from, length: mapped.length - from))
            guard found.location != NSNotFound else { break }
            if let range = Range(found, in: text) { ranges.append(range) }
            from = found.location + max(found.length, 1)
        }
        return ranges
    }

    /// The find `index` among the found dictations, `finds` each one's number of finds, newest first. After the last
    /// comes the first and before the first the last, so the arrows step with `index ± 1`. Nil when nothing was found.
    public static func step(_ index: Int, in finds: [Int]) -> Step? {
        let total = finds.reduce(0, +)
        guard total > 0 else { return nil }
        let index = (index % total + total) % total
        var rest = index
        for (entry, count) in finds.enumerated() {
            if rest < count { return Step(index: index, entry: entry, find: rest) }
            rest -= count
        }
        return nil
    }

    private static func apostrophes(_ text: String) -> String {
        String(decoding: text.utf16.map { $0 == 0x2019 || $0 == 0x02BC ? 0x27 : $0 }, as: UTF16.self)
    }
}
