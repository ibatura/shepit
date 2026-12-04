import Foundation

/// The Dictionary section as data (dictionary look design §4, §6): where the dictionary applies, each group's title,
/// count, line and hint by `meetingDictionary`, and the replace rules sorted by what is heard.
public struct DictionaryPage: Equatable, Sendable {
    public struct Group: Equatable, Sendable {
        public let title: String
        /// nil for an empty group.
        public let count: String?
        public let line: String
        public let hint: String
    }

    public struct Rule: Hashable, Sendable {
        public let heard: String
        public let written: String

        public init(heard: String, written: String) {
            self.heard = heard
            self.written = written
        }
    }

    public let place: String
    public let terms: Group
    public let replace: Group
    public let drop: Group
    public let rules: [Rule]

    public init(dictionary: DictionaryFile, meetings: Bool) {
        let reach = meetings ? "dictation and meetings" : "dictation"
        place = meetings ? "Used in dictation and meetings" : "Used in dictation. Off for meetings"
        terms = Group(
            title: "Terms", count: Self.count(dictionary.terms.count),
            line: "Hints before recognition · whisper.cpp and WhisperKit; \(reach)",
            hint: """
                The engine reads the style prompt and the first terms, about \(Int(DictionaryRules.promptTokens)) tokens, so put the important ones first: \
                dimmed ones are past that. whisper.cpp and WhisperKit use them; Apple Speech gets them too, but they \
                changed nothing in its tests; Parakeet takes none.
                """)
        let ruleCount = dictionary.replace.count
        replace = Group(
            title: "Replace", count: ruleCount == 0 ? nil : "\(ruleCount) \(ruleCount == 1 ? "rule" : "rules")",
            line: "Fixes after recognition · any engine; \(reach)\(meetings ? ", other people's words too" : "")",
            hint: "Whole words, any case, the longest phrase first. ⌃⌥D on a selected word adds a rule and a term.")
        drop = Group(
            title: "Drop", count: Self.count(dictionary.dropPhrases.count),
            line: "Yours: dictation only. Built in: dictation and meetings",
            hint: "Phrases the engine invents on silence, removed when they end a result.")
        // localizedStandardCompare never calls two different strings equal, so the order holds on every redraw.
        rules = dictionary.replace.map { Rule(heard: $0.key, written: $0.value) }
            .sorted { $0.heard.localizedStandardCompare($1.heard) == .orderedAscending }
    }

    private static func count(_ n: Int) -> String? { n == 0 ? nil : "\(n)" }
}

/// The replace rule row that is open (dictionary look design §4): one at a time, its two fields, and its own error,
/// so a refused rule doesn't leave the window's shared error behind.
public struct RuleEdit: Equatable, Sendable {
    public enum Row: Equatable, Sendable {
        /// A rule as it was when it was opened.
        case rule(DictionaryPage.Rule)
        case new
    }

    public struct Change: Equatable, Sendable {
        public let heard: String
        public let written: String
        public let replacing: String?
    }

    public private(set) var row: Row?
    public var heard = ""
    public var written = ""
    public private(set) var error: String?

    public init() {}

    /// Opens `rule`, or an empty row for nil; whatever was open is dropped.
    public mutating func open(_ rule: DictionaryPage.Rule?) {
        row = rule.map { .rule($0) } ?? .new
        heard = rule?.heard ?? ""
        written = rule?.written ?? ""
        error = nil
    }

    public mutating func close() {
        row = nil
        error = nil
    }

    /// The change to write, checked on a copy of `dictionary`; nil when it is refused (the row keeps its error) or
    /// changes nothing (the row closes). The caller closes the row once the write is done.
    public mutating func save(in dictionary: DictionaryFile) -> Change? {
        guard let row else { return nil }
        let replacing: String? = if case .rule(let rule) = row { rule.heard } else { nil }
        var copy = dictionary
        do {
            try copy.setRule(heard: heard, written: written, replacing: replacing)
        } catch {
            self.error = error.localizedDescription
            return nil
        }
        guard copy != dictionary else {
            close()
            return nil
        }
        error = nil
        return Change(heard: heard, written: written, replacing: replacing)
    }

    /// After a change of the file: an open rule that is gone or changed there closes, as its edit no longer applies.
    public mutating func follow(_ dictionary: DictionaryFile) {
        if case .rule(let rule) = row, dictionary.replace[rule.heard] != rule.written { close() }
    }
}
