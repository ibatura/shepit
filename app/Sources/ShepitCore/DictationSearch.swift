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

    /// A dictation with the text, and how many times the text is in it.
    public struct Found: Equatable, Sendable {
        public var entry: DictationStore.Entry
        public var finds: Int

        public init(entry: DictationStore.Entry, finds: Int) {
            self.entry = entry
            self.finds = finds
        }
    }

    /// What a search found: its text, the dictations newest first, and the find "3 of 24" points at, kept in step as
    /// dictations come and go.
    public struct Results: Equatable, Sendable {
        public let query: String
        public private(set) var found: [Found]
        /// Nil only when nothing was found.
        public private(set) var current: Step?

        /// The newest find is the current one.
        public init(query: String, found: [Found]) {
            self.query = query
            self.found = found
            current = DictationSearch.step(0, in: found.map(\.finds))
        }

        /// Every find, "24" in "3 of 24".
        public var total: Int {
            found.reduce(0) { $0 + $1.finds }
        }

        /// The dictation the current find is in.
        public var currentID: Int? {
            current.map { found[$0.entry].entry.id }
        }

        /// The next find (1) or the previous (-1); after the last comes the first, before the first the last.
        public mutating func step(by offset: Int) {
            guard let current else { return }
            self.current = DictationSearch.step(current.index + offset, in: found.map(\.finds))
        }

        /// A new dictation goes on top when it has the text; the current find stays on its word.
        public mutating func added(_ entry: DictationStore.Entry) {
            let finds = DictationSearch.ranges(of: query, in: entry.text).count
            guard finds > 0 else { return }
            found.insert(Found(entry: entry, finds: finds), at: 0)
            current = DictationSearch.step(current.map { $0.index + finds } ?? 0, in: found.map(\.finds))
        }

        /// A deleted dictation leaves; the current find stays on its word, or the next one takes its place (the
        /// previous one when it was the last).
        public mutating func deleted(_ id: Int) {
            guard let at = found.firstIndex(where: { $0.entry.id == id }) else { return }
            let before = found[..<at].reduce(0) { $0 + $1.finds }, finds = found[at].finds
            found.remove(at: at)
            let total = total
            current = current.flatMap {
                DictationSearch.step($0.index >= before + finds ? $0.index - finds : min($0.index, before, total - 1),
                                     in: found.map(\.finds))
            }
        }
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
