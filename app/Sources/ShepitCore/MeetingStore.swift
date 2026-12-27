import Foundation

/// meetings.sqlite (Meetings design §4): the list of meetings, their people and who said each line.
/// Names, paths and times only; the transcript's text stays in the note.
public final class MeetingStore {
    public struct Meeting: Equatable, Sendable {
        public var id: Int
        public var path: String
        public var title: String?
        public var app: String?
        public var start: Date
        public var duration: TimeInterval?
        /// The label "you" has in this note.
        public var you: String?
        /// The note's `language` line: `English`, or `Ukrainian → English (10:12)` (meeting languages spec §7); nil for a note
        /// without one.
        public var language: String?

        public init(id: Int, path: String, title: String?, app: String?, start: Date, duration: TimeInterval?, you: String?,
                    language: String? = nil) {
            self.id = id
            self.path = path
            self.title = title
            self.app = app
            self.start = start
            self.duration = duration
            self.you = you
            self.language = language
        }
    }

    /// A meeting's person: `key` is the label speaker detection gave; `name` the name shown for it (the linked person's,
    /// or for "you" the name in this note); `person` the person it is linked to (voices design §5), You for "you";
    /// `recognised` when that link came from a voice.
    public struct Person: Equatable, Sendable {
        public var key: String
        public var name: String?
        public var person: Int?
        public var recognised: Bool

        public init(key: String, name: String?, person: Int? = nil, recognised: Bool = false) {
            self.key = key
            self.name = name
            self.person = person
            self.recognised = recognised
        }
    }

    public typealias Place = MeetingNote.Place

    /// `words` and `seconds` as the session counted them (voices design §7); meetings listed before Voices have no `seconds`.
    public struct Line: Equatable, Sendable {
        public var place: Place
        public var original: String
        public var current: String
        public var words: Int?
        public var seconds: Double?

        public init(place: Place, original: String, current: String, words: Int? = nil, seconds: Double? = nil) {
            self.place = place
            self.original = original
            self.current = current
            self.words = words
            self.seconds = seconds
        }

        /// When the line starts, from its key, and how long it lasts: its talk time, or half a second a word for lines
        /// listed before Voices, at least half a second. nil when its key gives no time.
        func span(start: Date?, calendar: Calendar = .current) -> (start: Date, length: TimeInterval)? {
            guard let time = MeetingNote.date(key: place.timestamp, start: start, calendar: calendar) else { return nil }
            return (time, max(seconds ?? Double(words ?? 0) / 2, 0.5))
        }
    }

    let sqlite: SQLiteFile

    public var file: URL { sqlite.file }

    /// Changes as many times as the store does: what was read at one version still holds at the same one.
    public var version: Int { sqlite.totalChanges }

    public init(file: URL) {
        sqlite = SQLiteFile(file: file, schema: Self.schema, upgrades: Self.upgrades, functions: ["name_key": Names.key])
    }

    /// `body`'s reads on a connection of their own, off the main thread (meeting page design §9). A missing file stays
    /// missing: reads find nothing in it.
    public static func read<T: Sendable>(in file: URL, _ body: @Sendable @escaping (MeetingStore) throws -> T) async throws -> T {
        try await Task.detached { try body(MeetingStore(file: file)) }.value
    }

    /// Adds a meeting with a person per distinct label (in order of first line) and a line per labelled entry, with its
    /// words, and its talk time and voice sample when the session knows them (voices design §4, §7).
    /// nil when a meeting with this path is already listed.
    public func add(path: String, start: Date, duration: TimeInterval?, title: String?, app: String?, you: String?, language: String? = nil,
                    entries: [MeetingNote.Entry], samples: [Place: VoiceSample] = [:], seconds: [Place: Double] = [:]) throws -> Int? {
        try transaction {
            // Only the same path reads as listed: any other refusal is an error.
            try sqlite.run("""
                INSERT INTO meetings (path, title, app, start, duration, you, language) VALUES (?, ?, ?, ?, ?, ?, ?) ON CONFLICT (path) DO NOTHING
                """, [path, title, app, start.timeIntervalSince1970, duration, you, language])
            guard sqlite.changes == 1 else { return nil }
            let id = try sqlite.rows("SELECT last_insert_rowid()") { $0.int(0) }[0]
            let labelled = entries.filter { $0.label != nil }
            for (entry, place) in zip(labelled, MeetingNote.places(labelled.map(\.timestamp))) {
                try sqlite.run("INSERT INTO people (meeting, key) VALUES (?, ?) ON CONFLICT (meeting, key) DO NOTHING", [id, entry.label])
                if sqlite.changes == 1, let label = entry.label {
                    // A label that is a name ("[Olena]" in a note added by hand) is that person.
                    try link(id, key: label, to: label == you ? youID() : personID(named: label))
                }
                try sqlite.run("INSERT INTO lines (meeting, timestamp, ord, original, current, words, seconds) VALUES (?, ?, ?, ?, ?, ?, ?)",
                               [id, place.timestamp, place.order, entry.label, entry.label, Self.words(entry.text), seconds[place]])
                if let sample = samples[place] {
                    try sqlite.run("INSERT INTO samples (meeting, timestamp, ord, vector) VALUES (?, ?, ?, ?)",
                                   [id, place.timestamp, place.order, sample.blob])
                }
            }
            return id
        }
    }

    /// An entry's words; none for a line that wasn't recognised.
    static func words(_ text: String) -> Int {
        MeetingQueue.isFailedText(text) ? 0 : DictationStore.words(text)
    }

    /// A file with no entry headers.
    public struct NotATranscript: LocalizedError {
        public var errorDescription: String? { String(localized: "not a meeting transcript (no entries)") }
    }

    /// Adds the meeting of a note (§4). What the session knows (`start`, `duration`) wins, and its lines' talk time and voice samples are kept; otherwise the start is the front
    /// matter's (or the first header's) and the duration runs to the last header. `you` is kept only when the note has
    /// that label. The labels the note has now count as what speaker detection gave. nil when already listed.
    public func add(note: URL, you: String?, start: Date? = nil, duration: TimeInterval? = nil, samples: [Place: VoiceSample] = [:],
                    seconds: [Place: Double] = [:], calendar: Calendar = .current) throws -> Int? {
        let parsed = MeetingNote.parse(try String(contentsOf: note, encoding: .utf8), calendar: calendar)
        let anchor = start ?? parsed.start
        let times = parsed.entries.filter { $0.label != nil }.compactMap { MeetingNote.date(key: $0.timestamp, start: anchor, calendar: calendar) }
        guard let first = times.first else { throw NotATranscript() }
        let begin = anchor ?? first
        let has = { (label: String) in parsed.entries.contains { $0.label == label } }
        // A note written before 0.11 called an unnamed you "Я" (interface language design §6).
        let you = you.flatMap { has($0) ? $0 : $0 == Settings.unnamed && has("Я") ? "Я" : nil }
        return try add(path: note.path, start: begin, duration: duration ?? max(0, (times.max() ?? begin).timeIntervalSince(begin)),
                       title: parsed.title, app: parsed.app, you: you,
                       language: parsed.language, entries: parsed.entries, samples: samples, seconds: seconds)
    }

    /// Newest first.
    public func meetings() throws -> [Meeting] {
        try meetings("ORDER BY start DESC, id DESC")
    }

    /// The newest `limit` meetings, newest first, as Home lists them.
    public func meetings(limit: Int) throws -> [Meeting] {
        try meetings("ORDER BY start DESC, id DESC LIMIT ?", [limit])
    }

    public func meeting(_ id: Int) throws -> Meeting? {
        try meetings("WHERE id = ?", [id]).first
    }

    public func meeting(path: String) throws -> Meeting? {
        try meetings("WHERE path = ?", [path]).first
    }

    func meetings(_ clause: String, _ values: [Any?] = []) throws -> [Meeting] {
        try sqlite.rows("SELECT id, path, title, app, start, duration, you, language FROM meetings \(clause)", values) { row in
            Meeting(id: row.int(0), path: row.text(1) ?? "", title: row.text(2), app: row.text(3), start: Date(timeIntervalSince1970: row.double(4)),
                    duration: row.isNull(5) ? nil : row.double(5), you: row.text(6), language: row.text(7))
        }
    }

    /// In the order they were added.
    public func people(_ meeting: Int) throws -> [Person] {
        // people.name is set only on the "you" row, and You has no name of its own.
        try sqlite.rows("""
            SELECT people.key, COALESCE(people.name, persons.name), people.person, people.recognised
            FROM people LEFT JOIN persons ON persons.id = people.person WHERE people.meeting = ? ORDER BY people.rowid
            """, [meeting]) { row in
            Person(key: row.text(0) ?? "", name: row.text(1), person: row.isNull(2) ? nil : row.int(2), recognised: row.int(3) == 1)
        }
    }

    /// In note order.
    public func lines(_ meeting: Int) throws -> [Line] {
        try sqlite.rows("SELECT timestamp, ord, original, current, words, seconds FROM lines WHERE meeting = ? ORDER BY timestamp, ord",
                        [meeting]) { row in
            Line(place: Place(timestamp: row.text(0) ?? "", order: row.int(1)), original: row.text(2) ?? "", current: row.text(3) ?? "",
                 words: row.isNull(4) ? nil : row.int(4), seconds: row.isNull(5) ? nil : row.double(5))
        }
    }

    public func rename(_ meeting: Int, title: String?) throws {
        try sqlite.run("UPDATE meetings SET title = ? WHERE id = ?", [title, meeting])
    }

    public func relink(_ meeting: Int, path: String) throws {
        try sqlite.run("UPDATE meetings SET path = ? WHERE id = ?", [path, meeting])
    }

    public func remove(_ meeting: Int) throws {
        try transaction {
            for table in ["lines", "people", "samples", "declined"] { try sqlite.run("DELETE FROM \(table) WHERE meeting = ?", [meeting]) }
            try sqlite.run("DELETE FROM meetings WHERE id = ?", [meeting])
            try dropUnlistedPersons()
        }
    }

    /// Links a meeting's person to the person with that name, or to a new one (voices design §5); nil: no name, it shows
    /// its label, and a label that is a name itself ("[Olena]" of a note added by hand) becomes the next free "Person N"
    /// (known bugs design §5). "you" keeps the name for this note only: the author is You whatever the name.
    public func setName(_ meeting: Int, person key: String, to name: String?) throws {
        try transaction {
            if try sqlite.rows("SELECT 1 FROM meetings WHERE id = ? AND you = ?", [meeting, key], read: { $0.int(0) }).isEmpty {
                var key = key
                if name == nil, Names.key(key) != nil {
                    let label = try nextPerson(meeting)
                    try sqlite.run("UPDATE people SET key = ? WHERE meeting = ? AND key = ?", [label, meeting, key])
                    try sqlite.run("UPDATE OR IGNORE declined SET key = ? WHERE meeting = ? AND key = ?", [label, meeting, key])
                    for column in ["original", "current"] {
                        try sqlite.run("UPDATE lines SET \(column) = ? WHERE meeting = ? AND \(column) = ?", [label, meeting, key])
                    }
                    key = label
                }
                try link(meeting, key: key, to: name.flatMap(personID(named:)))
                try dropUnlistedPersons()
            } else {
                try sqlite.run("UPDATE people SET name = ? WHERE meeting = ? AND key = ?", [name, meeting, key])
            }
        }
    }

    func link(_ meeting: Int, key: String, to person: Int?) throws {
        // A name of version 1 that is no person's ("Person 5") stays on its row until the row is named again.
        try sqlite.run("UPDATE people SET person = ?, name = NULL, recognised = 0 WHERE meeting = ? AND key = ?", [person, meeting, key])
    }

    func youID() throws -> Int {
        try sqlite.rows("SELECT id FROM persons WHERE you = 1") { $0.int(0) }[0]
    }

    /// The person called `name`, the one seen most recently when two share it, or a new person when nobody is;
    /// nil for a label that names nobody ("Person 3").
    private func personID(named name: String) throws -> Int? {
        guard let key = Names.key(name) else { return nil }
        let found = try sqlite.rows("""
            SELECT persons.id FROM persons
            LEFT JOIN people ON people.person = persons.id LEFT JOIN meetings ON meetings.id = people.meeting
            WHERE persons.you = 0 AND name_key(persons.name) = ? GROUP BY persons.id ORDER BY max(meetings.start) DESC LIMIT 1
            """, [key]) { $0.int(0) }
        if let id = found.first { return id }
        try sqlite.run("INSERT INTO persons (name) VALUES (?)", [name])
        return try sqlite.rows("SELECT last_insert_rowid()") { $0.int(0) }[0]
    }

    /// A person left with no meeting goes; You stays.
    func dropUnlistedPersons() throws {
        try sqlite.run("DELETE FROM persons WHERE you = 0 AND id NOT IN (SELECT person FROM people WHERE person IS NOT NULL)")
    }

    public func give(_ meeting: Int, line: Place, to person: String) throws {
        try sqlite.run("UPDATE lines SET current = ? WHERE meeting = ? AND timestamp = ? AND ord = ?",
                       [person, meeting, line.timestamp, line.order])
    }

    /// Every line of `person` goes to `into`.
    public func merge(_ meeting: Int, person: String, into: String) throws {
        try sqlite.run("UPDATE lines SET current = ? WHERE meeting = ? AND current = ?", [into, meeting, person])
    }

    /// A new person with the next free "Person N"; it has no lines until one is given to it.
    public func newPerson(_ meeting: Int) throws -> String {
        let key = try nextPerson(meeting)
        try sqlite.run("INSERT INTO people (meeting, key) VALUES (?, ?)", [meeting, key])
        return key
    }

    private func nextPerson(_ meeting: Int) throws -> String {
        let taken = try people(meeting).compactMap { $0.key.wholeMatch(of: /Person (\d+)/).flatMap { Int($0.1) } }
        return "Person \((taken.max() ?? 0) + 1)"
    }

    /// Every line back to the person speaker detection gave it. Names stay.
    public func reset(_ meeting: Int) throws {
        try sqlite.run("UPDATE lines SET current = original WHERE meeting = ?", [meeting])
    }

    /// Every real name of every meeting, for the name fields: names given in the window, and labels that are names
    /// ("you", the labels of notes added by hand), not "Person N" or the live label. Newest meeting first, each once.
    public func knownNames() throws -> [String] {
        let names = try sqlite.rows("""
            SELECT COALESCE(people.name, persons.name, people.key) FROM people JOIN meetings ON meetings.id = people.meeting
            LEFT JOIN persons ON persons.id = people.person ORDER BY meetings.start DESC, people.rowid
            """) { $0.text(0) }
        var seen = Set<String>()
        return names.filter { Names.key($0) != nil && seen.insert($0).inserted }
    }

    /// A note a change could not read or write: nothing was changed.
    public struct NoteNotChanged: LocalizedError {
        public var path: String
        public var reason: String
        public var errorDescription: String? { "\(path)\n\(reason)" }
    }

    /// A change that failed after some notes were written, of which `paths` could not be put back: they keep the change
    /// while the store doesn't.
    public struct NotesNotPutBack: LocalizedError {
        public var reason: String
        public var paths: [String]
        public var errorDescription: String? {
            String(localized: "\(reason)\nThese notes could not be put back as they were: \(paths.joined(separator: ", "))")
        }
    }

    /// A change to the people or lines of `meetings` made by `body` (Meetings design §8): the store and the notes' headers
    /// together, or none of them. Each note is read right before it is written, so edits made in Obsidian meanwhile stay;
    /// only the headers whose shown name changed are rewritten, and what `note` changes. A missing note changes only the
    /// store. Returns what `body` returns.
    @discardableResult
    public func change<T>(_ meetings: [Meeting], note edit: (String) -> String = { $0 }, _ body: () throws -> T) throws -> T {
        try transaction {
            let before = try meetings.map { (people: try people($0.id), lines: try lines($0.id)) }
            let value = try body()
            for (meeting, before) in zip(meetings, before) {
                let after = (people: try people(meeting.id), lines: try lines(meeting.id))
                let note = URL(fileURLWithPath: meeting.path)
                guard FileManager.default.fileExists(atPath: note.path) else { continue }
                do {
                    let text = try String(contentsOf: note, encoding: .utf8)
                    try write(edit(MeetingPage.relabelled(text, before: before, after: after)), to: note, was: text)
                } catch {
                    throw NoteNotChanged(path: meeting.path, reason: error.localizedDescription)
                }
            }
            return value
        }
    }

    /// Writes a changed note inside a transaction, which puts it back if it fails.
    private func write(_ text: String, to note: URL, was old: String) throws {
        guard text != old else { return }
        try Data(text.utf8).write(to: note, options: .atomic)
        undo.append((note.path, { try Data(old.utf8).write(to: note, options: .atomic) }))
    }

    /// Deletes lines from a meeting (the author, 2026-11-19): their entries leave the note, and their rows, with words and
    /// voice samples, leave the store, together or not at all. Only lines paired with the note as it is now are deleted. A
    /// later line of the same second moves up, as its place in the note does.
    public func delete(_ meeting: Meeting, lines places: Set<Place>) throws {
        let note = URL(fileURLWithPath: meeting.path)
        try transaction {
            let text: String
            do { text = try String(contentsOf: note, encoding: .utf8) } catch { throw NoteNotChanged(path: meeting.path, reason: error.localizedDescription) }
            let (kept, removed) = MeetingPage.removing(places, from: text, lines: try lines(meeting.id))
            for place in removed {
                for table in ["lines", "samples"] {
                    try sqlite.run("DELETE FROM \(table) WHERE meeting = ? AND timestamp = ? AND ord = ?", [meeting.id, place.timestamp, place.order])
                }
            }
            for timestamp in Set(removed.map(\.timestamp)) {
                let left = try sqlite.rows("SELECT ord FROM lines WHERE meeting = ? AND timestamp = ? ORDER BY ord", [meeting.id, timestamp]) { $0.int(0) }
                // In order, each to a place already free.
                for (order, old) in left.enumerated() where order != old {
                    for table in ["lines", "samples"] {
                        try sqlite.run("UPDATE \(table) SET ord = ? WHERE meeting = ? AND timestamp = ? AND ord = ?", [order, meeting.id, timestamp, old])
                    }
                }
            }
            do { try write(kept, to: note, was: text) } catch { throw NoteNotChanged(path: meeting.path, reason: error.localizedDescription) }
        }
    }

    /// Remove note from list (the note stays), or with `trash` Move file to Trash: the row and the file go together.
    public func remove(_ meeting: Meeting, trash: Bool) throws {
        try transaction {
            try remove(meeting.id)
            guard trash else { return }
            let note = URL(fileURLWithPath: meeting.path)
            var trashed: NSURL?
            try FileManager.default.trashItem(at: note, resultingItemURL: &trashed)
            if let trashed { undo.append((note.path, { try FileManager.default.moveItem(at: trashed as URL, to: note) })) }
        }
    }

    /// Renames a meeting (Meetings design §8): the store, the note's `title` line and file name, and `meeting-names.json`.
    /// The store and the note change together or not at all; a missing note changes only the store and the names file.
    public func rename(_ meeting: Meeting, to title: String?, template: String, namesFile: URL?, calendar: Calendar = .current) throws {
        let fm = FileManager.default
        let note = URL(fileURLWithPath: meeting.path)
        try transaction {
            try rename(meeting.id, title: title)
            guard fm.fileExists(atPath: note.path) else { return }
            let target = MeetingFileName.renamed(note, template: template, start: meeting.start, title: title, app: meeting.app,
                                                 calendar: calendar) { fm.fileExists(atPath: $0.path) }
            if target != note { try relink(meeting.id, path: target.path) }
            let text = try String(contentsOf: note, encoding: .utf8)
            try write(MeetingNote.settingTitle(text, title), to: note, was: text)
            guard target != note else { return }
            try fm.moveItem(at: note, to: target)
            undo.append((note.path, { try fm.moveItem(at: target, to: note) }))
        }
        guard let namesFile else { return }
        // Best effort: the names file only prefills the name dialog.
        try? MeetingNames.save(MeetingNames.renaming(MeetingNames.load(namesFile), start: meeting.start, to: title, app: meeting.app), to: namesFile)
    }

    /// What puts back the files a transaction wrote, oldest first, each with its note's path.
    private var undo: [(note: String, step: () throws -> Void)] = []

    /// Runs `body` as one change: all of it is kept, or none when it throws or can't be committed (another connection
    /// reads for too long). The notes it wrote go back too (known bugs design §4.5): each level of a nested one puts back
    /// its own, and what it keeps is the outer one's to put back.
    public func transaction<T>(_ body: () throws -> T) throws -> T {
        let before = undo.count
        do {
            let value = try sqlite.transaction(body)
            if !sqlite.inTransaction { undo = [] }
            return value
        } catch {
            let steps = undo.dropFirst(before).reversed()
            undo = Array(undo.prefix(before))
            var notPutBack: [String] = []
            // A note that can't be moved back isn't written at its old place either: that would leave two.
            for (note, step) in steps where !notPutBack.contains(note) {
                do { try step() } catch { notPutBack.append(note) }
            }
            guard notPutBack.isEmpty else { throw NotesNotPutBack(reason: error.localizedDescription, paths: notPutBack) }
            throw error
        }
    }

    /// Version 1's layout; later versions are `upgrades`.
    static let schema = [
        // Runs on every open. Deleted voice samples are overwritten; macOS's default (FAST) leaves freed pages as they were.
        "PRAGMA secure_delete = ON",
        lineVoices,
        """
        CREATE TABLE IF NOT EXISTS meetings (
          id INTEGER PRIMARY KEY, path TEXT NOT NULL UNIQUE, title TEXT, app TEXT, start REAL NOT NULL, duration REAL, you TEXT)
        """,
        "CREATE TABLE IF NOT EXISTS people (meeting INTEGER NOT NULL, key TEXT NOT NULL, name TEXT, PRIMARY KEY (meeting, key))",
        """
        CREATE TABLE IF NOT EXISTS lines (
          meeting INTEGER NOT NULL, timestamp TEXT NOT NULL, ord INTEGER NOT NULL, original TEXT NOT NULL, current TEXT NOT NULL,
          PRIMARY KEY (meeting, timestamp, ord))
        """,
    ]

    /// Version 2 (voices design §7): persons, voice samples, talk time and words per line. Names already given, and labels
    /// that are names, become persons: one per name the same ignoring case, accents and script, spelled as in the newest
    /// meeting. Each meeting's "you" row is You and keeps its name for that note; a linked row's name is its person's.
    static let upgrades = ["""
        CREATE TABLE persons (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, you INTEGER NOT NULL DEFAULT 0);
        ALTER TABLE people ADD COLUMN person INTEGER;
        ALTER TABLE people ADD COLUMN recognised INTEGER NOT NULL DEFAULT 0;
        ALTER TABLE lines ADD COLUMN words INTEGER;
        ALTER TABLE lines ADD COLUMN seconds REAL;
        CREATE TABLE samples (
          meeting INTEGER NOT NULL, timestamp TEXT NOT NULL, ord INTEGER NOT NULL, vector BLOB NOT NULL,
          PRIMARY KEY (meeting, timestamp, ord));
        CREATE TABLE declined (meeting INTEGER NOT NULL, key TEXT NOT NULL, person INTEGER NOT NULL, PRIMARY KEY (meeting, key, person));
        INSERT INTO persons (you) VALUES (1);
        UPDATE people SET person = (SELECT id FROM persons WHERE you = 1)
          WHERE key = (SELECT you FROM meetings WHERE meetings.id = people.meeting);
        INSERT INTO persons (name)
          SELECT name FROM (
            SELECT COALESCE(people.name, people.key) AS name, max(meetings.start)
            FROM people JOIN meetings ON meetings.id = people.meeting
            WHERE people.person IS NULL AND name_key(COALESCE(people.name, people.key)) IS NOT NULL
            GROUP BY name_key(COALESCE(people.name, people.key)));
        UPDATE people SET person = (
            SELECT persons.id FROM persons WHERE persons.you = 0 AND name_key(persons.name) = name_key(COALESCE(people.name, people.key)))
          WHERE person IS NULL;
        UPDATE people SET name = NULL WHERE person IN (SELECT id FROM persons WHERE you = 0)
        """,
        // Version 3 (query plans design §7.1): the list and Home read meetings by start; a person's reads find their rows.
        "CREATE INDEX IF NOT EXISTS meetings_start ON meetings (start); CREATE INDEX IF NOT EXISTS people_person ON people (person)",
        // Version 4 (meeting languages spec §7): the language a note names; none for the meetings listed before.
        "ALTER TABLE meetings ADD COLUMN language TEXT",
    ]
}
