import Foundation

/// The Dictionary section as data (dictionary look design §4, §6): the groups under the parts that say where they
/// apply by `meetingDictionary`, each group's title, count, engines, line and hint, and the replace rules sorted by
/// what is heard.
public struct DictionaryPage: Equatable, Sendable {
    public enum Kind: Equatable, Sendable { case terms, replace, drop }

    /// A heading over the groups that apply in the same places.
    public struct Part: Equatable, Sendable {
        public let title: String
        public let note: String?
        public let groups: [Kind]
    }

    public struct Group: Equatable, Sendable {
        public let title: String
        /// nil for an empty group.
        public let count: String?
        /// Which engines use it.
        public let engines: String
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

    /// The first part has the arrow to Settings → Meetings.
    public let parts: [Part]
    public let terms: Group
    public let replace: Group
    public let drop: Group
    public let rules: [Rule]

    public init(dictionary: DictionaryFile, meetings: Bool) {
        parts = meetings
            ? [Part(title: String(localized: "Dictation and meetings"), note: nil, groups: [.terms, .replace]),
               Part(title: String(localized: "Dictation only"), note: nil, groups: [.drop])]
            : [Part(title: String(localized: "Dictation only"), note: String(localized: "Off for meetings"), groups: [.terms, .replace, .drop])]
        terms = Group(
            title: String(localized: "Terms"), count: Self.count(dictionary.terms.count), engines: String(localized: "Whisper only"),
            line: String(localized: "Before recognition: the engine is told to expect these words, so it spells them right"),
            hint: String(localized: """
                The engine reads the style prompt and the first terms, about \(Int(DictionaryRules.promptTokens)) tokens, so put the important ones first: \
                dimmed ones are past that. Whisper is whisper.cpp and WhisperKit; Apple Speech is given the terms too, \
                but they changed nothing in its tests; Parakeet takes none.
                """))
        let ruleCount = dictionary.replace.count
        replace = Group(
            title: String(localized: "Replace"), count: ruleCount == 0 ? nil : counted(ruleCount, one: "1 rule", other: "\(ruleCount) rules"),
            engines: String(localized: "Any engine"),
            line: String(localized: "After recognition: what was heard is changed to what you want written"),
            hint: meetings
                ? String(localized: "Whole words, any case, the longest phrase first. In meetings, other people's words are changed too. ⌃⌥D on a selected word adds a rule and a term.")
                : String(localized: "Whole words, any case, the longest phrase first. ⌃⌥D on a selected word adds a rule and a term."))
        drop = Group(
            title: String(localized: "Drop"), count: Self.count(dictionary.dropPhrases.count), engines: String(localized: "Any engine"),
            line: String(localized: "After recognition: cut when they end a dictation, as the engine invents them on silence"),
            hint: String(localized: "A last sentence that starts with one of them is cut, in any case, then the one before it is checked the same way."))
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

    public private(set) var row: Row?
    public var heard = "" { didSet { if heard != oldValue { error = nil } } }
    public var written = "" { didSet { if written != oldValue { error = nil } } }
    /// Why the last Save was refused; gone with the next edit of either field.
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

    /// Whether to write the open row, checked on a copy of `dictionary`; false when it is refused (the row keeps its
    /// error) or changes nothing (the row closes). The caller then writes it with `write(to:)` and closes the row.
    public mutating func save(in dictionary: DictionaryFile) -> Bool {
        guard row != nil else { return false }
        var copy = dictionary
        do {
            try write(to: &copy)
        } catch {
            self.error = error.localizedDescription
            return false
        }
        guard copy != dictionary else {
            close()
            return false
        }
        error = nil
        return true
    }

    /// The open row as a rule of `dictionary`: a new one, or the one it was opened on, changed.
    public func write(to dictionary: inout DictionaryFile) throws {
        let replacing: String? = if case .rule(let rule) = row { rule.heard } else { nil }
        try dictionary.setRule(heard: heard, written: written, replacing: replacing)
    }

    /// After a change of the file: an open rule that is gone or changed there closes, as its edit no longer applies.
    public mutating func follow(_ dictionary: DictionaryFile) {
        if case .rule(let rule) = row, dictionary.replace[rule.heard] != rule.written { close() }
    }
}
