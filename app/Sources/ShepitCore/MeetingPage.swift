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
    }

    public static func page(people: [Person], lines: [Line], you: String?, entries: [MeetingNote.Entry]) -> Page {
        let names = shownNames(people)
        let paired = pair(entries, lines)
        var words: [String: Int] = [:]
        for (entry, line) in zip(entries, paired) where entry.text != MeetingQueue.failedText {
            if let line { words[line.current, default: 0] += entry.text.split(whereSeparator: \.isWhitespace).count }
        }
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
            Row(name: line.map { names[$0.current] ?? $0.current } ?? entry.label, time: String(entry.timestamp.suffix(8)),
                text: entry.text, place: line?.place, person: line?.current)
        }
        return Page(people: rows, rows: transcript, canReset: lines.contains { $0.original != $0.current })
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
        let today = calendar.startOfDay(for: now)
        // startOfDay again: where summer time starts at midnight, a day back from today's start isn't yesterday's start.
        let yesterday = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -1, to: today) ?? today)
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let lastWeek = calendar.date(byAdding: .day, value: -7, to: thisWeek) ?? thisWeek
        let time = DateFormatter.english("HH:mm", calendar), weekday = DateFormatter.english("EEE HH:mm", calendar)
        let day = DateFormatter.english("d MMM, HH:mm", calendar), month = DateFormatter.english("LLLL yyyy", calendar)
        for meeting in meetings {
            let start = meeting.start
            let (group, kind): (String, ListGroup.Kind) = start >= today ? ("Today", .today)
                : start >= yesterday ? ("Yesterday", .recent)
                : start >= thisWeek ? ("This week", .recent)
                : start >= lastWeek ? ("Last week", .recent)
                : (month.string(from: start), .month)
            let when = (start >= yesterday ? time : kind == .recent ? weekday : day).string(from: start)
            let parts = missing.contains(meeting.id) ? [when, "note not found"] : [when, minutes(meeting.duration), meeting.app.map(CallApp.title(of:))].compactMap { $0 }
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
        [meeting.app.map(CallApp.title(of:)), DateFormatter.english("d MMM yyyy, HH:mm", calendar).string(from: meeting.start), minutes(meeting.duration)].compactMap { $0 }
    }

    static func minutes(_ duration: TimeInterval?) -> String? {
        duration.map { "\(max(1, Int(($0 / 60).rounded()))) min" }
    }

    /// The name, or "Teams call" from the stored app, or "Meeting".
    public static func title(_ title: String?, _ app: String?) -> String {
        title ?? app.map { "\(CallApp.title(of: $0)) call" } ?? "Meeting"
    }

    private static func detail(_ running: LiveMeeting) -> String? {
        switch running.state {
        case .recording(let elapsed, _): ["Recording", StatusText.clock(elapsed), running.app?.title].compactMap { $0 }.joined(separator: " · ")
        case .finishing(let left): "Finishing (\(left) left)"
        case .detectingSpeakers: "Detecting speakers…"
        case .idle, .done, .interrupted: nil
        }
    }
}
