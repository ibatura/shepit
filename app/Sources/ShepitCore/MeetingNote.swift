import Foundation

/// Text of the meeting note (spec §5.4 "Content"): front matter, then a header and one text line per entry. The header is
/// `[label] YYYY-MM-DD HH:MM:SS`, `… · HH:MM:SS` or `[label] HH:MM:SS` (transcript format design §4).
public enum MeetingNote {
    /// The label of the call side until speakers are told apart (spec §5.4). A note's own words are English, whatever
    /// the interface language (interface language design §6).
    public static let callLabel = "Participants"

    /// The call side in a new note and in one written before 0.11, which said "Співрозмовники".
    public static func isCallLabel(_ label: String) -> Bool { label == callLabel || label == "Співрозмовники" }

    /// Each language's name in the `language` line, English like the note's other words; a code not here is written as it is.
    public static let languageNames = ["uk": "Ukrainian", "en": "English", "auto": "Auto-detect"]

    /// Which time an entry's header shows (`meetingLineTime`): the clock, the clock and the time from the start, or the latter.
    public enum LineTime: String, CaseIterable, Sendable { case clock, both, start }

    /// `language`: the code the meeting starts in (`en`), while Language for each meeting is on; written as its name
    /// (meeting languages spec §7).
    public static func frontMatter(start: Date, title: String?, app: String?, language: String? = nil, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: start)
        var lines = ["---", "date: \(date(c))", #"time: "\#(two(c.hour)):\#(two(c.minute))""#]
        // One line: a window title with a line break must not start a front matter line of its own.
        if let title = title.map(oneLine), !title.isEmpty { lines.append("title: \(quoted(title))") }
        if let app, !app.isEmpty { lines.append("app: \(app)") }
        if let language { lines.append("language: \(languageNames[language] ?? language)") }
        lines += ["tags: [transcript]", "---"]
        return lines.joined(separator: "\n") + "\n"
    }

    /// `sinceStart`: the entry's seconds from the meeting's start, for the time from the start.
    public static func entry(label: String, at time: Date, sinceStart: TimeInterval = 0, text: String, lineTime: LineTime = .clock,
                             calendar: Calendar = .current) -> String {
        let seconds = Int(max(0, sinceStart).rounded(.down))
        let fromStart = String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
        let header = switch lineTime {
        case .clock: timestamp(time, calendar: calendar)
        case .both: timestamp(time, calendar: calendar) + " · " + fromStart
        case .start: fromStart
        }
        return "[\(oneLine(label))] \(header)\n\(escapeLeadingMarker(oneLine(text)))\n"
    }

    /// `YYYY-MM-DD HH:MM:SS` in local time, as in entry headers.
    /// Sounds and Whisper's inventions on near-silence: an entry made only of these is left out of the note
    /// (the Teams call of 2026-11-04 had 25 "Mm-hmm." and a few "you").
    static let fillers: Set<String> = ["mm", "mmm", "mm-hmm", "mhm", "hmm", "hm", "uh", "uh-huh", "um", "ah", "oh", "you",
                                       "мгм", "угу", "ем", "еее", "ммм", "хм"]

    public static func isFiller(_ text: String) -> Bool {
        let words = text.lowercased().split { !$0.isLetter && $0 != "-" }.map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "-")) }
            .filter { !$0.isEmpty }
        return !words.isEmpty && words.allSatisfy(fillers.contains)
    }

    public static func timestamp(_ time: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: time)
        return "\(date(c)) \(clock(c))"
    }

    public static func interruptedLine(at time: Date, calendar: Calendar = .current) -> String {
        "⚠ Recording interrupted at \(clock(calendar.dateComponents([.hour, .minute, .second], from: time)))\n"
    }

    public static func stoppedLine(_ stream: MeetingStream, at time: Date, calendar: Calendar = .current) -> String {
        let what = stream == .mine ? "The microphone stopped recording" : "Call audio stopped recording"
        return "⚠ \(what) at \(clock(calendar.dateComponents([.hour, .minute, .second], from: time)))\n"
    }

    /// Why nobody of the call was told apart (known bugs design §4.2): a ⚠ line at the note's end, from which the window
    /// draws its red box. The raw values are the note's words, English as its others.
    public enum Undetected: String, CaseIterable, Error, Sendable {
        case tooShort = "nobody spoke long enough at a time"
        case noModel = "the speaker detection model isn't downloaded"
        case noAudio = "the call's audio couldn't be written"
        case failed = "speaker detection failed"

        private static let start = "⚠ Speakers not detected: "
        public var line: String { Self.start + rawValue + "\n" }

        /// nil for any other line.
        public init?(line: String) {
            guard line.hasPrefix(Self.start) else { return nil }
            self.init(rawValue: String(line.dropFirst(Self.start.count)))
        }

        /// As the window says it.
        public var text: String {
            switch self {
            case .tooShort: String(localized: "Nobody spoke long enough at a time to tell the voices apart.")
            case .noModel: String(localized: "The speaker detection model isn't downloaded.")
            case .noAudio: String(localized: "The call's audio couldn't be written.")
            case .failed: String(localized: "Speaker detection failed.")
            }
        }
    }

    /// The note's line on why nobody was told apart set to `why`, or taken out for nil.
    static func settingUndetected(_ note: String, _ why: Undetected?) -> String {
        note.components(separatedBy: "\n").compactMap { line in
            let cr = line.hasSuffix("\r")
            guard Undetected(line: cr ? String(line.dropLast()) : line) != nil else { return line }
            return why.map { $0.line.dropLast() + (cr ? "\r" : "") }
        }.joined(separator: "\n")
    }

    /// A YAML double-quoted string.
    private static func quoted(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: #"\"#, with: #"\\"#).replacingOccurrences(of: #"""#, with: #"\""#) + "\""
    }

    // MARK: Reading a note (Meetings design §4, §6)

    public struct Entry: Equatable, Sendable {
        /// nil: a ⚠ line of its own (a capture stopped, an interruption).
        public var label: String?
        /// The key the store pairs it by: the header's clock, or its time from the start when it has no clock.
        public var timestamp: String
        /// The lines up to the next header, without Shepit's escapes.
        public var text: String
        /// The line number of its header (or of the ⚠ line), counting lines split on "\n" from 0.
        public var line: Int
        /// The header's time without the date, as the window shows it.
        public var shown: String

        public init(label: String?, timestamp: String, text: String, line: Int, shown: String? = nil) {
            self.label = label
            self.timestamp = timestamp
            self.text = text
            self.line = line
            self.shown = shown ?? String(timestamp.suffix(8))
        }
    }

    public struct Parsed: Equatable, Sendable {
        /// From the front matter's `date` and `time`.
        public var start: Date?
        public var title: String?
        public var app: String?
        /// The languages the meeting used, as its `language` line has them: `English`, or `Ukrainian → English (10:12)`.
        public var language: String?
        public var entries: [Entry]
        /// The line number the body starts at, after the front matter; 0 for a note without one.
        public var body: Int
    }

    public static func parse(_ note: String, calendar: Calendar = .current) -> Parsed {
        let lines = bareLines(note)
        let front = frontMatter(lines), body = front.map { $0.close + 1 } ?? 0
        let fields = Dictionary((front?.fields ?? []).map { ($0.key, $0.value) }, uniquingKeysWith: { _, last in last })
        var entries: [Entry] = []
        for (i, line) in lines.enumerated().dropFirst(body) {
            if let (label, key, _, shown) = Speakers.header(line) {
                entries.append(Entry(label: label, timestamp: key, text: "", line: i, shown: shown))
            } else if line.hasPrefix("⚠"), !MeetingQueue.isFailedText(line) || entries.last.map({ $0.label == nil || !$0.text.isEmpty }) ?? true {
                // A failed chunk right under its header is that entry's text; any other ⚠ line is a line of its own.
                entries.append(Entry(label: nil, timestamp: "", text: line, line: i))
            } else if let last = entries.indices.last, entries[last].label != nil {
                entries[last].text += (entries[last].text.isEmpty ? "" : "\n") + unescape(line)
            }
        }
        for i in entries.indices { entries[i].text = entries[i].text.trimmingCharacters(in: .whitespacesAndNewlines) }
        let start = fields["date"].flatMap { day in fields["time"].flatMap { date(day + " " + $0, calendar: calendar) } }
        return Parsed(start: start, title: fields["title"].map(oneLine).flatMap { $0.isEmpty ? nil : $0 },
                      app: fields["app"].flatMap { $0.isEmpty ? nil : $0 }, language: fields["language"].flatMap { $0.isEmpty ? nil : $0 },
                      entries: entries, body: body)
    }

    /// Where an entry is in the note: its header's timestamp and its order among the headers of that second.
    public struct Place: Hashable, Sendable {
        public var timestamp: String
        public var order: Int

        public init(timestamp: String, order: Int) {
            self.timestamp = timestamp
            self.order = order
        }
    }

    /// The place of each of these header timestamps, in note order.
    public static func places(_ timestamps: [String]) -> [Place] {
        var seen: [String: Int] = [:]
        return timestamps.map { timestamp in
            defer { seen[timestamp, default: 0] += 1 }
            return Place(timestamp: timestamp, order: seen[timestamp, default: 0])
        }
    }

    /// The item at each entry's place (Meetings design §8, meeting spec §5.5): the k-th header with timestamp T is the k-th
    /// item with T. A second whose header count differs from its item count (entries added or deleted by hand) gets nothing,
    /// and neither do ⚠ lines.
    public static func pair<T>(_ entries: [Entry], _ items: [Place: T]) -> [T?] {
        let headers = entries.filter { $0.label != nil }
        let written = Dictionary(grouping: headers, by: \.timestamp).mapValues(\.count)
        let known = Dictionary(grouping: items.keys, by: \.timestamp).mapValues(\.count)
        var places = places(headers.map(\.timestamp)).makeIterator()
        return entries.map { entry in
            guard entry.label != nil, let place = places.next(), written[place.timestamp] == known[place.timestamp] else { return nil }
            return items[place]
        }
    }

    /// `YYYY-MM-DD HH:MM` or `YYYY-MM-DD HH:MM:SS` in the calendar's time zone, as headers and the front matter write it.
    public static func date(_ text: String, calendar: Calendar = .current) -> Date? {
        guard let m = text.wholeMatch(of: /(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2})(?::(\d{2}))?/) else { return nil }
        let c = DateComponents(year: Int(m.1), month: Int(m.2), day: Int(m.3), hour: Int(m.4), minute: Int(m.5), second: m.6.flatMap { Int($0) } ?? 0)
        guard c.isValidDate(in: calendar) else { return nil }
        return calendar.date(from: c)
    }

    /// The time of an entry's key: its clock, or `start` plus its time from the start; nil for neither, or with no start.
    public static func date(key: String, start: Date?, calendar: Calendar = .current) -> Date? {
        if let clock = date(key, calendar: calendar) { return clock }
        guard let start, let m = key.wholeMatch(of: /(\d{2}):(\d{2}):(\d{2})/), let h = Int(m.1), let min = Int(m.2), let s = Int(m.3) else { return nil }
        return start.addingTimeInterval(TimeInterval(h * 3600 + min * 60 + s))
    }

    /// The front matter's `title` line set to `title`: added after `time` when missing, removed for no name.
    /// Nothing else changes; a note without front matter is returned as it is.
    public static func settingTitle(_ note: String, _ title: String?) -> String {
        let name = title.map(oneLine) ?? ""
        return setting(note, "title", name.isEmpty ? nil : quoted(name)) { $0.firstIndex { $0.hasPrefix("time:") }.map { $0 + 1 } }
    }

    /// The front matter's `language` line set to the languages a meeting used, in order, by name, each after the first
    /// with the clock time it started: `Ukrainian → English (10:12)`. Added before `tags` when missing (meeting
    /// languages spec §7). A note without front matter is returned as it is.
    public static func settingLanguage(_ note: String, _ languages: [(code: String, from: Date)], calendar: Calendar = .current) -> String {
        let time = DateFormatter.english("HH:mm", calendar)
        let line = languages.enumerated().map { i, used in
            (languageNames[used.code] ?? used.code) + (i == 0 ? "" : " (\(time.string(from: used.from)))")
        }.joined(separator: " → ")
        return setting(note, "language", line) { $0.firstIndex { $0.hasPrefix("tags:") } }
    }

    /// The front matter's `key` line set to `value`, or removed for nil. A new line goes in where `place` says among the
    /// front matter's lines, else at its end.
    private static func setting(_ note: String, _ key: String, _ value: String?, place: (ArraySlice<String>) -> Int?) -> String {
        var lines = note.components(separatedBy: "\n")
        let bare = bareLines(note)
        guard let (fields, close) = frontMatter(bare) else { return note }
        let line = value.map { "\(key): \($0)" + (lines[0].hasSuffix("\r") ? "\r" : "") }
        if let field = fields.first(where: { $0.key == key }) {
            lines.replaceSubrange(field.lines, with: line.map { [$0] } ?? [])
        } else if let line {
            lines.insert(line, at: place(bare[1..<close]) ?? close)
        }
        return lines.joined(separator: "\n")
    }

    /// The note's lines without the CR of CRLF endings, and without a byte order mark, which some editors put first.
    private static func bareLines(_ note: String) -> [String] {
        note.trimmingPrefix("\u{FEFF}").components(separatedBy: "\n").map { $0.hasSuffix("\r") ? String($0.dropLast()) : $0 }
    }

    /// The front matter's fields, each with its lines (a value other tools wrote on several goes on in indented or empty
    /// ones, and in a list's "- " ones) and its value, and the line that closes it; nil for a note without front matter.
    /// Comments and empty lines after a field are not its own: a change leaves them.
    private static func frontMatter(_ lines: [String]) -> (fields: [(key: String, lines: Range<Int>, value: String)], close: Int)? {
        guard lines.first == "---", let close = lines.dropFirst().firstIndex(of: "---") else { return nil }
        let starts = (1..<close).filter { i in lines[i].contains(":") && lines[i].first.map { !" \t-#".contains($0) } == true }
        let fields = zip(starts, starts.dropFirst() + [close]).map { start, next in
            let end = lines[start..<next].lastIndex { !$0.allSatisfy(\.isWhitespace) && !$0.hasPrefix("#") }! + 1 // `start` at least
            let colon = lines[start].firstIndex(of: ":")!
            let first = lines[start][lines[start].index(after: colon)...].trimmingCharacters(in: .whitespaces)
            return (String(lines[start][..<colon]), start..<end, scalar(first, lines[(start + 1)..<end].map { $0.trimmingCharacters(in: .whitespaces) }))
        }
        return (fields, close)
    }

    /// A YAML scalar's text: plain, "double" or 'single' quoted, perhaps folded over more lines, or a block (`|`, `>-`…). Its
    /// lines are joined by a space: every field Shepit reads is one line.
    private static func scalar(_ first: String, _ more: [String]) -> String {
        if first.wholeMatch(of: /[|>][0-9+\-]*/) != nil { return more.joined(separator: " ").trimmingCharacters(in: .whitespaces) }
        var text = first
        // A backslash at the end of a double-quoted line joins the next one to it with no space.
        for line in more where !line.isEmpty { text = text.hasSuffix("\\") && first.hasPrefix("\"") ? text.dropLast() + line : text + " " + line }
        guard text.count >= 2, let quote = text.first, quote == text.last, quote == "\"" || quote == "'" else { return text }
        let inner = text.dropFirst().dropLast()
        return quote == "'" ? inner.replacingOccurrences(of: "''", with: "'") : unescaped(inner)
    }

    /// A double-quoted scalar's escapes: `\n`, `\t` and `\r`, the characters by number (`\x41`, `\u0404`, `\U0001F600`), and
    /// any other character as itself (`\"`, `\\`).
    private static func unescaped(_ text: Substring) -> String {
        var out = "", rest = text
        while let c = rest.popFirst() {
            guard c == "\\", let escape = rest.popFirst() else { out.append(c); continue }
            let digits = ["x": 2, "u": 4, "U": 8][escape] ?? 0, number = rest.prefix(digits)
            if digits > 0, number.count == digits, let scalar = UInt32(number, radix: 16).flatMap(Unicode.Scalar.init) {
                out.unicodeScalars.append(scalar)
                rest = rest.dropFirst(digits)
            } else {
                out.append(["n": "\n", "t": "\t", "r": "\r"][escape] ?? escape)
            }
        }
        return out
    }

    /// Undoes `escapeLeadingMarker`.
    private static func unescape(_ line: String) -> String {
        if line.hasPrefix("\\"), let next = line.dropFirst().first, "#->+*[|".contains(next) { return String(line.dropFirst()) }
        if let match = line.prefixMatch(of: /(\d+)\\[.)](\s|$)/) { return String(match.1) + line.dropFirst(match.1.count + 1) }
        return line
    }

    static func oneLine(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// A body line must not read as Markdown structure or as an entry header (§10: escaped with a backslash).
    private static func escapeLeadingMarker(_ line: String) -> String {
        if let first = line.first, "#->+*[|".contains(first) { return "\\" + line }
        if let match = line.prefixMatch(of: /(\d+)([.)])(\s|$)/) {
            return match.1 + "\\" + line.dropFirst(match.1.count)
        }
        return line
    }

    private static func two(_ value: Int?) -> String { String(format: "%02d", value ?? 0) }
    private static func date(_ c: DateComponents) -> String { "\(String(format: "%04d", c.year ?? 0))-\(two(c.month))-\(two(c.day))" }
    private static func clock(_ c: DateComponents) -> String { "\(two(c.hour)):\(two(c.minute)):\(two(c.second))" }
}

/// Appends to the meeting note as entries arrive. A note that disappeared mid-call is recreated
/// at the same path with the same front matter (§6).
public final class NoteWriter: @unchecked Sendable {
    public let file: URL
    private let frontMatter: String
    /// The folders `create` made for it, deepest first.
    private var made: [URL] = []

    public init(file: URL, frontMatter: String) {
        self.file = file
        self.frontMatter = frontMatter
    }

    /// The note and a meetings folder it makes are the owner's only (meeting page design §7).
    public func create() throws {
        var folder = file.deletingLastPathComponent()
        while !FileManager.default.fileExists(atPath: folder.path), folder.path != "/" {
            made.append(folder)
            folder.deleteLastPathComponent()
        }
        do {
            try OwnerOnly.folder(file.deletingLastPathComponent())
            try OwnerOnly.create(file, Data(frontMatter.utf8))
        } catch {
            removeFolders()
            throw error
        }
    }

    /// Takes the note away, and the folders made for it that have nothing else in them (known bugs design §4.5).
    public func remove() {
        try? FileManager.default.removeItem(at: file)
        removeFolders()
    }

    private func removeFolders() {
        for folder in made where rmdir(folder.path) != 0 { break } // refuses a folder with anything in it
        made = []
    }

    public func append(_ text: String) throws {
        guard FileManager.default.fileExists(atPath: file.path) else {
            try OwnerOnly.folder(file.deletingLastPathComponent())
            try OwnerOnly.create(file, Data((frontMatter + text).utf8))
            return
        }
        let handle = try FileHandle(forUpdating: file)
        defer { try? handle.close() }
        var data = Data(text.utf8)
        let end = try handle.seekToEnd()
        if end > 0 {
            try handle.seek(toOffset: end - 1)
            if try handle.read(upToCount: 1) != Data("\n".utf8) { data.insert(contentsOf: Data("\n".utf8), at: 0) }
        }
        try handle.write(contentsOf: data)
    }
}
