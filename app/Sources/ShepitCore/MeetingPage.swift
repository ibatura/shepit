import Foundation

/// What the Meetings section shows (Meetings design §5–8), built from the store and the note as it is now.
public enum MeetingPage {
    public typealias Line = MeetingStore.Line
    public typealias Person = MeetingStore.Person

    /// The stored line each note entry is (`MeetingNote.pair`).
    static func pair(_ entries: [MeetingNote.Entry], _ lines: [Line]) -> [Line?] {
        MeetingNote.pair(entries, Dictionary(uniqueKeysWithValues: lines.map { ($0.place, $0) }))
    }

    // MARK: One meeting (§6)

    public struct PersonRow: Equatable, Sendable {
        public var key: String
        /// The name given, or the label.
        public var name: String
        /// What the name field shows: the name given, or your label for "you"; nil while it shows only the label.
        public var given: String?
        public var initials: String
        public var isYou: Bool
        /// Share of the meeting's words, 0...1.
        public var share: Double
        /// The people this one can be merged into.
        public var mergeTargets: [String]
        /// Named by a saved voice (voices design §5).
        public var recognised: Bool
    }

    public struct Row: Equatable, Sendable {
        /// nil for a ⚠ line of its own.
        public var name: String?
        /// "10:00:19"; empty for a ⚠ line.
        public var time: String
        public var text: String
        /// nil: not paired with the store, so it can't be given.
        public var place: MeetingNote.Place?
        /// The stored person it belongs to now.
        public var person: String?

        public init(name: String?, time: String, text: String, place: MeetingNote.Place?, person: String?) {
            self.name = name
            self.time = time
            self.text = text
            self.place = place
            self.person = person
        }
    }

    public struct Page: Equatable, Sendable {
        public var people: [PersonRow]
        public var rows: [Row]
        public var canReset: Bool
        /// The rows read together as one person's paragraph (transcript format design §5), every row in one range.
        public var paragraphs: [Range<Int>]
        /// Why nobody of the call was told apart, while a line is still under the call's label (known bugs design §4.2).
        public var undetected: MeetingNote.Undetected?
    }

    /// `start`: the meeting's, for lines keyed by their time from the start.
    public static func page(people: [Person], lines: [Line], you: String?, entries: [MeetingNote.Entry], start: Date? = nil) -> Page {
        let names = shownNames(people)
        // Its own box, not a line of the transcript: taken out before anything counts the entries.
        func undetected(_ entry: MeetingNote.Entry) -> MeetingNote.Undetected? { entry.label == nil ? .init(line: entry.text) : nil }
        let why = entries.lazy.compactMap(undetected).first, entries = entries.filter { undetected($0) == nil }
        let paired = pair(entries, lines)
        var words: [String: Int] = [:]
        for (entry, line) in zip(entries, paired) where !MeetingQueue.isFailedText(entry.text) {
            if let line { words[line.current, default: 0] += entry.text.split(whereSeparator: \.isWhitespace).count }
        }
        // Every stored line counts once (meeting page design §8): one no entry pairs with (its time edited or its entry
        // deleted in Obsidian) by the words the store kept.
        let pairedPlaces = Set(paired.compactMap { $0?.place })
        for line in lines where !pairedPlaces.contains(line.place) { words[line.current, default: 0] += line.words ?? 0 }
        let total = max(1, words.values.reduce(0, +))
        var order: [String] = []
        for line in lines where !order.contains(line.current) { order.append(line.current) }
        let rows = order.map { key in
            PersonRow(key: key, name: names[key] ?? key, given: people.first { $0.key == key }?.name ?? (key == you ? key : nil),
                      initials: initials(names[key] ?? key), isYou: key == you, share: Double(words[key] ?? 0) / Double(total),
                      mergeTargets: key == you ? [] : order.filter { $0 != key },
                      recognised: people.first { $0.key == key }?.recognised ?? false)
        }
        let transcript = zip(entries, paired).map { entry, line in
            Row(name: line.map { names[$0.current] ?? $0.current } ?? entry.label, time: entry.shown,
                text: entry.text, place: line?.place, person: line?.current)
        }
        return Page(people: rows, rows: transcript, canReset: lines.contains { $0.original != $0.current },
                    paragraphs: paragraphs(entries, paired, start: start),
                    undetected: lines.contains { MeetingNote.isCallLabel($0.current) } ? why : nil)
    }

    /// Recognise voices again's alert (meeting page design §6.2): who it named, or the first reason nobody was.
    public static func recognised(_ result: MeetingStore.Recognition) -> (title: String, message: String) {
        guard result.named.isEmpty else {
            let count = result.named.count
            return (counted(count, one: "Recognised 1 person", other: "Recognised \(count) people"),
                    result.named.map { $0.isYou ? String(localized: "\($0.key) is you.") : String(localized: "\($0.key) is \($0.name).") }
                        .joined(separator: " "))
        }
        let why = switch result.why ?? .noSureMatch {
        case .everyoneNamed: String(localized: "Everyone here has a name.")
        case .noVoices: String(localized: "No voices are kept for the people without a name. Remember voices was off during this meeting, or their voices were forgotten 30 days after it.")
        case .tooFewSamples: String(localized: "Each voice needs \(Voices.enough) samples: the people without a name have fewer.")
        case .noSureMatch: String(localized: "No saved voice is a sure match for theirs.")
        }
        return (String(localized: "Nobody recognised"), why)
    }

    /// Under why nobody was told apart, while the call's audio is kept (known bugs design §4.2).
    public static func keptUntil(_ date: Date, calendar: Calendar = .current) -> String {
        String(localized: "The call's audio, with everything else this Mac played, is kept until \(DateFormatter.shown("d MMM, HH:mm", calendar).string(from: date)), on this Mac only.")
    }

    // MARK: Paragraphs (transcript format design §5)

    static let paragraphPause = 3.0, paragraphLength = 60.0

    /// The entries in runs: a line joins the one before it when both are one person's, at most `paragraphPause` apart, and
    /// the run lasts at most `paragraphLength`. ⚠ lines, unpaired, empty, unrecognised and multi-line entries, and lines
    /// still under the live label, stand alone.
    static func paragraphs(_ entries: [MeetingNote.Entry], _ paired: [Line?], start: Date?) -> [Range<Int>] {
        var ranges: [Range<Int>] = []
        var run: (person: String, from: Date, end: Date)?
        for (i, (entry, line)) in zip(entries, paired).enumerated() {
            var this: (person: String, from: Date, end: Date)?
            if let line, !MeetingNote.isCallLabel(line.current), !entry.text.isEmpty, !MeetingQueue.isFailedText(entry.text),
               !entry.text.contains("\n"), let span = line.span(start: start) {
                this = (line.current, span.start, span.start.addingTimeInterval(span.length))
            }
            // A line that starts before the run (an edited note) widens it from the front.
            if let this, let open = run, open.person == this.person, this.from.timeIntervalSince(open.end) <= paragraphPause,
               max(open.end, this.end).timeIntervalSince(min(open.from, this.from)) <= paragraphLength {
                ranges[ranges.count - 1] = ranges[ranges.count - 1].lowerBound..<(i + 1)
                run = (open.person, min(open.from, this.from), max(open.end, this.end))
            } else {
                ranges.append(i..<(i + 1))
                run = this
            }
        }
        return ranges
    }

    // MARK: Keeping the place (meeting page design §4.2)

    // A run is what the window draws as one: a line, or with Join lines a paragraph. Tops are on screen, 0 at its top;
    // `tops` are the old tops of the runs that were drawn, by their first line's place.

    /// A line, and where on screen the top of its run is to be once the page is read again.
    public struct Anchor: Equatable, Sendable {
        public var place: MeetingNote.Place
        public var top: Double

        public init(place: MeetingNote.Place, top: Double) {
            self.place = place
            self.top = top
        }
    }

    /// A change from People keeps the first run whose top is on screen, but only while the transcript fills the top of
    /// the screen (a run starts above it). nil while People or the meeting's name is on screen: the page then stays as it is.
    public static func topAnchor(_ runs: [(place: MeetingNote.Place?, top: Double)]) -> Anchor? {
        guard runs.contains(where: { $0.top < 0 }) else { return nil }
        return runs.compactMap { run in run.place.map { Anchor(place: $0, top: run.top) } }.filter { $0.top >= 0 }.min { $0.top < $1.top }
    }

    /// Delete line: the next line shown takes the deleted line's `top`, with its place as it will be once the deleted
    /// one is gone (a later line of the same second moves up an order); after the last, the line before keeps its own
    /// top, when it was drawn. `runs`: as shown.
    public static func anchor(deleting index: Int, top: Double, rows: [Row], runs: [Range<Int>],
                              tops: [MeetingNote.Place: Double]) -> Anchor? {
        guard let deleted = rows[index].place, let at = runs.firstIndex(where: { $0.contains(index) }) else { return nil }
        if var next = runs[(at + 1)...].lazy.compactMap({ rows[$0.lowerBound].place }).first {
            if next.timestamp == deleted.timestamp && next.order > deleted.order { next.order -= 1 }
            return Anchor(place: next, top: top)
        }
        guard let before = runs[..<at].reversed().lazy.compactMap({ rows[$0.lowerBound].place }).first,
              let old = tops[before] else { return nil }
        return Anchor(place: before, top: old)
    }

    /// After a change: the run of `runs` (as shown) that holds the anchor's line, and the top it goes to. A paragraph
    /// the line joined keeps its first line's old top, so the paragraph above doesn't move. When that first line was off
    /// the screen, the next run drawn keeps its old top instead, so the line, now near the paragraph's end, stays about
    /// where it was. Otherwise the run starts at the anchor's top. nil when no run shown holds the line.
    public static func kept(_ anchor: Anchor, rows: [Row], runs: [Range<Int>],
                            tops: [MeetingNote.Place: Double]) -> (run: Range<Int>, top: Double)? {
        guard let at = runs.firstIndex(where: { $0.contains { rows[$0].place == anchor.place } }) else { return nil }
        let run = runs[at]
        if let first = rows[run.lowerBound].place, first != anchor.place {
            if let old = tops[first] { return (run, old) }
            for next in runs[(at + 1)...] {
                if let first = rows[next.lowerBound].place, let old = tops[first] { return (next, old) }
            }
        }
        return (run, anchor.top)
    }

    /// Copy: the note without its front matter, each paragraph's texts after its first line's, joined by a space, under its
    /// first header. Everything else stays as it is; with no `lines` nothing is joined.
    public static func copied(_ note: String, lines: [Line], start: Date? = nil) -> String {
        let parsed = MeetingNote.parse(note), entries = parsed.entries
        var raw = note.components(separatedBy: "\n")
        let ends = entries.dropFirst().map(\.line) + [raw.count]
        /// The one line of a joinable entry's text.
        func textLine(_ k: Int) -> Int? {
            (entries[k].line + 1..<ends[k]).first { !raw[$0].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }
        var dropped = IndexSet()
        for run in paragraphs(entries, pair(entries, lines), start: start) where run.count > 1 {
            guard let target = textLine(run.lowerBound) else { continue }
            for k in run.dropFirst() {
                guard let line = textLine(k) else { continue }
                dropped.insert(entries[k].line)
                dropped.insert(line)
                let cr = raw[target].hasSuffix("\r")
                raw[target] = (cr ? String(raw[target].dropLast()) : raw[target]) + " " + entries[k].text + (cr ? "\r" : "")
            }
        }
        return raw.indices.filter { $0 >= parsed.body && !dropped.contains($0) }.map { raw[$0] }.joined(separator: "\n")
    }

    // MARK: Changes (§8)

    /// The note with the headers of the lines whose shown name differs between `before` and `after` set to the new name.
    /// Only those headers change; a line that is not paired with the note is left alone.
    public static func relabelled(_ note: String, before: (people: [Person], lines: [Line]), after: (people: [Person], lines: [Line])) -> String {
        let old = shownNames(before.people), new = shownNames(after.people)
        let was = Dictionary(uniqueKeysWithValues: before.lines.map { ($0.place, old[$0.current] ?? $0.current) })
        let entries = MeetingNote.parse(note).entries
        var labels: [Int: String] = [:]
        for (entry, line) in zip(entries, pair(entries, after.lines)) {
            guard let line else { continue }
            let name = new[line.current] ?? line.current
            if was[line.place] != name { labels[entry.line] = name }
        }
        return labels.isEmpty ? note : Speakers.setLabels(note, labels)
    }

    /// The note without the entries paired with `places`, each from its header up to the next entry or the first empty line
    /// (text added in Obsidian after a blank line stays), and the places taken out. An entry that isn't paired with the
    /// store stays, and so does the rest of the note.
    public static func removing(_ places: Set<MeetingNote.Place>, from note: String, lines: [Line]) -> (note: String, removed: Set<MeetingNote.Place>) {
        let text = note.components(separatedBy: "\n")
        let entries = MeetingNote.parse(note).entries
        var drop = IndexSet(), removed = Set<MeetingNote.Place>()
        for (i, (entry, line)) in zip(entries, pair(entries, lines)).enumerated() {
            guard let place = line?.place, places.contains(place) else { continue }
            let next = i + 1 < entries.count ? entries[i + 1].line : text.count
            let end = text[(entry.line + 1)..<next].firstIndex { $0.trimmingCharacters(in: .whitespaces).isEmpty } ?? next
            drop.insert(integersIn: entry.line..<end)
            removed.insert(place)
        }
        return (text.indices.filter { !drop.contains($0) }.map { text[$0] }.joined(separator: "\n"), removed)
    }

    /// Another person of the meeting (with lines) that already shows `name`, ignoring case, accents and script; nil when none.
    public static func clash(people: [Person], lines: [Line], person: String, name: String) -> String? {
        guard let name = self.name(name).map(Names.fold) else { return nil }
        let names = shownNames(people)
        return Set(lines.map(\.current)).sorted().first { $0 != person && Names.fold(names[$0] ?? $0) == name }
    }

    /// The names that contain what was typed, ignoring case, accents and script ("Іван" finds "Ivan Batura"); all for nothing typed.
    public static func matching(_ names: [String], typed: String) -> [String] {
        let typed = Names.fold(typed.trimmingCharacters(in: .whitespaces))
        return typed.isEmpty ? names : names.filter { Names.fold($0).contains(typed) }
    }

    /// A typed name as it is stored: one line, trimmed; nil when empty.
    public static func name(_ typed: String) -> String? {
        let name = MeetingNote.oneLine(typed)
        return name.isEmpty ? nil : name
    }

    private static func shownNames(_ people: [Person]) -> [String: String] {
        Dictionary(people.map { ($0.key, $0.name ?? $0.key) }, uniquingKeysWith: { first, _ in first })
    }

    /// "P2" for Person 2, else the first letters of the first two words.
    static func initials(_ name: String) -> String {
        if let match = name.wholeMatch(of: /Person (\d+)/) { return "P\(match.1)" }
        return String(name.split(whereSeparator: \.isWhitespace).prefix(2).compactMap(\.first)).uppercased()
    }

    // MARK: The list (§5)

    public struct ListRow: Equatable, Sendable {
        /// nil for the transcript being recorded.
        public var id: Int?
        public var title: String
        public var detail: String

        public init(id: Int?, title: String, detail: String) {
            self.id = id
            self.title = title
            self.detail = detail
        }
    }

    public struct ListGroup: Equatable, Sendable {
        /// How the group's title is shown (Dictations look design §7): none for the running transcript, Today in the
        /// accent colour, the other recent groups as headlines, months small and grey.
        public enum Kind: Equatable, Sendable {
            case running, today, recent, month
        }

        public var title: String
        public var kind: Kind
        public var rows: [ListRow]
    }

    /// `meetings` newest first, as the store gives them; `missing`: ids whose note is not found. The running transcript,
    /// then Today, Yesterday, This week, Last week and the months; a Monday has no This week, as Today is all of it.
    public static func list(_ meetings: [MeetingStore.Meeting], missing: Set<Int>, running: LiveMeeting?, now: Date,
                            calendar: Calendar = .current) -> [ListGroup] {
        var groups: [ListGroup] = []
        if let running, let detail = detail(running) {
            groups.append(ListGroup(title: "", kind: .running,
                                    rows: [ListRow(id: nil, title: title(running.title, running.app?.rawValue), detail: detail)]))
        }
        let (today, yesterday) = calendar.todayAndYesterday(now)
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let lastWeek = calendar.date(byAdding: .day, value: -7, to: thisWeek) ?? thisWeek
        let time = DateFormatter.shown("HH:mm", calendar), weekday = DateFormatter.shown("EEE HH:mm", calendar)
        let day = DateFormatter.shown("d MMM, HH:mm", calendar), month = DateFormatter.shown("LLLL yyyy", calendar)
        for meeting in meetings {
            let start = meeting.start
            let (group, kind): (String, ListGroup.Kind) = start >= today ? (String(localized: "Today"), .today)
                : start >= yesterday ? (String(localized: "Yesterday"), .recent)
                : start >= thisWeek ? (String(localized: "This week"), .recent)
                : start >= lastWeek ? (String(localized: "Last week"), .recent)
                : (month.title(from: start), .month)
            let when = (start >= yesterday ? time : kind == .recent ? weekday : day).string(from: start)
            let parts = missing.contains(meeting.id) ? [when, String(localized: "note not found")] : [when, minutes(meeting.duration), meeting.app.map(CallApp.title(of:))].compactMap { $0 }
            let row = ListRow(id: meeting.id, title: title(meeting.title, meeting.app), detail: parts.joined(separator: " · "))
            if groups.last?.title == group {
                groups[groups.count - 1].rows.append(row)
            } else {
                groups.append(ListGroup(title: group, kind: kind, rows: [row]))
            }
        }
        return groups
    }

    /// The app, "10 Nov 2026, 10:00" and the duration, as the top of a meeting shows them.
    public static func facts(_ meeting: MeetingStore.Meeting, calendar: Calendar = .current) -> [String] {
        [meeting.app.map(CallApp.title(of:)), DateFormatter.shown("d MMM yyyy, HH:mm", calendar).string(from: meeting.start), minutes(meeting.duration)].compactMap { $0 }
    }

    /// A meeting's languages as the strip under its facts shows them (meeting languages spec §7, round 6).
    public struct LanguageStrip: Equatable, Sendable {
        public struct Stretch: Equatable, Sendable {
            public var title: String
            /// `uk`, `en` or `auto`, for its colour; nil for a name Shepit doesn't know.
            public var code: String?
            /// Its part of the strip's width, 0 to 1.
            public var share: Double
            /// Clock times, "09:17"; empty for a line without times (from before round 6).
            public var from: String
            public var to: String

            public init(title: String, code: String?, share: Double, from: String, to: String) {
                self.title = title
                self.code = code
                self.share = share
                self.from = from
                self.to = to
            }
        }
        public var stretches: [Stretch]

        /// Each stretch's width in a strip `width` wide: `minimum` each, and the rest by its share, so a language used
        /// for less than the note's minute (a zero share) still shows and can be hovered.
        public func widths(_ width: Double, minimum: Double = 8) -> [Double] {
            let minimum = min(minimum, width / Double(max(1, stretches.count))), left = max(0, width - minimum * Double(stretches.count))
            return stretches.map { minimum + left * $0.share }
        }
    }

    /// From the note's `language` line, `Ukrainian → English (09:17)`: each language from its time (the first from the
    /// start) to the next one's, the last to the meeting's end. A line from before round 6 (`auto, en`, codes without
    /// times), or with a time it can't read, gets equal stretches without times. nil for a meeting without a line.
    public static func languageStrip(_ meeting: MeetingStore.Meeting, calendar: Calendar = .current) -> LanguageStrip? {
        let line = meeting.language ?? ""
        let parts = line.components(separatedBy: line.contains("→") ? "→" : ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !parts.isEmpty else { return nil }
        let start = meeting.start, end = start.addingTimeInterval(max(0, meeting.duration ?? 0))
        let named = parts.map { part -> (name: String, at: Date?) in
            guard let m = part.wholeMatch(of: /(.+?)\s*\((\d{1,2}):(\d{2})\)/), let hour = Int(m.2), let minute = Int(m.3) else { return (part, nil) }
            // The first such clock time from the start's minute on: a meeting past midnight changes on the next day.
            let at = calendar.nextDate(after: start.addingTimeInterval(-60), matching: DateComponents(hour: hour, minute: minute), matchingPolicy: .nextTime)
            return (String(m.1), at)
        }
        let timed = named.dropFirst().allSatisfy { $0.at != nil }
        var froms: [Date] = []
        for (i, part) in named.enumerated() {
            let at = i == 0 ? start : timed ? part.at! : start.addingTimeInterval(end.timeIntervalSince(start) * Double(i) / Double(named.count))
            froms.append(min(max(at, froms.last ?? start), end))
        }
        let total = end.timeIntervalSince(start), time = DateFormatter.english("HH:mm", calendar)
        return LanguageStrip(stretches: named.enumerated().map { i, part in
            let to = i + 1 < froms.count ? froms[i + 1] : end
            // The note names its languages in English; a line from before round 6 has their codes.
            let code = MeetingNote.languageNames.first { $0.value == part.name }?.key ?? part.name
            return .init(title: Settings.languageTitle(code), code: MeetingNote.languageNames[code] == nil ? nil : code,
                         share: total > 0 ? to.timeIntervalSince(froms[i]) / total : 1 / Double(named.count),
                         from: timed ? time.string(from: froms[i]) : "", to: timed ? time.string(from: to) : "")
        })
    }

    static func minutes(_ duration: TimeInterval?) -> String? {
        duration.map { String(localized: "\(max(1, Int(($0 / 60).rounded()))) min", comment: "not a count: min is short for minutes") }
    }

    /// The name, or "Teams call" from the stored app, or "Meeting".
    public static func title(_ title: String?, _ app: String?) -> String {
        title ?? app.map { String(localized: "\(CallApp.title(of: $0)) call") } ?? String(localized: "Meeting")
    }

    private static func detail(_ running: LiveMeeting) -> String? {
        switch running.state {
        case .recording(let elapsed, _):
            [String(localized: "Recording"), StatusText.clock(elapsed), running.app?.title, running.language.map(Settings.languageTitle)]
                .compactMap { $0 }.joined(separator: " · ")
        case .finishing(let left): String(localized: "Finishing (\(left) left)")
        case .detectingSpeakers: String(localized: "Detecting speakers…")
        case .idle, .done, .interrupted: nil
        }
    }
}
