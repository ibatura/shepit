import Foundation

/// Voice samples, prints and recognition in the store (voices design §4, §5).
extension MeetingStore {
    /// Each kept sample with the line it belongs to now: its meeting, place and label (`key`), and that label's person
    /// (nil: nobody named). A print is the samples of the lines a person has now (voices design §5); every read and
    /// deletion of voices goes through this one definition. Temporary: made on every open, so changing it needs no upgrade.
    /// A sample counts only for a voice of its own channel (the author, 2026-11-19): yours is only your lines from the
    /// microphone (a line whose first label is the meeting's "you"), everyone else's only lines from the call. A call line
    /// given to you was 0.14 alike your microphone in the author's meetings and would only blur a print; so would your
    /// microphone given to someone in the room. Such a sample is nobody's voice, and goes after 30 days like an unnamed one.
    static let lineVoices = """
        CREATE TEMP VIEW IF NOT EXISTS line_voices AS
          SELECT lines.meeting, lines.timestamp, lines.ord, samples.vector, lines.current AS key, people.person
          FROM lines JOIN people ON people.meeting = lines.meeting AND people.key = lines.current
          JOIN samples USING (meeting, timestamp, ord) JOIN meetings ON meetings.id = lines.meeting
          WHERE (people.person IS (SELECT id FROM persons WHERE you = 1)) = (lines.original IS meetings.you)
        """

    /// Every sample of a line that belongs to a person now, for prints; `except` leaves one meeting out.
    public func voiceRows(except meeting: Int? = nil) throws -> [Voices.Row] {
        try sqlite.rows("SELECT person, meeting, vector FROM line_voices WHERE person IS NOT NULL AND meeting IS NOT ?", [meeting]) { row in
            VoiceSample(blob: row.blob(2)).map { Voices.Row(person: row.int(0), meeting: row.int(1), sample: $0) }
        }
    }

    /// The samples of each person of `meeting` that has no person yet, by key.
    public func unnamedVoices(_ meeting: Int) throws -> [String: [VoiceSample]] {
        let rows = try sqlite.rows("SELECT key, vector FROM line_voices WHERE meeting = ? AND person IS NULL", [meeting]) { row in
            VoiceSample(blob: row.blob(1)).map { (key: row.text(0) ?? "", sample: $0) }
        }
        return Dictionary(grouping: rows, by: \.key).mapValues { $0.map(\.sample) }
    }

    /// Everyone's prints, without the samples of `meeting`.
    public func prints(except meeting: Int? = nil) throws -> [Int: Voices.Print] {
        Voices.prints(try voiceRows(except: meeting))
    }

    /// `prints` read on a connection of its own, off the main thread: they need every sample kept (a year of meetings,
    /// ~150k samples, takes ~0.3 s).
    public static func prints(in file: URL, except meeting: Int? = nil) async throws -> [Int: Voices.Print] {
        try await Task.detached { try MeetingStore(file: file).prints(except: meeting) }.value
    }

    /// What `recognise` did (meeting page design §6.2): who it named, in the meeting's order, or why nobody.
    public struct Recognition: Equatable, Sendable {
        public struct Named: Equatable, Sendable {
            public var key: String
            /// The person's name; for a merge into you, your label.
            public var name: String
            public var isYou: Bool
        }

        /// Why nobody was named, the first that holds.
        public enum Why: Equatable, Sendable {
            /// No unnamed person has lines.
            case everyoneNamed
            /// The unnamed people have no samples kept.
            case noVoices
            /// Each has fewer than `Voices.enough`.
            case tooFewSamples
            /// Samples enough, but no print is a sure match, or the only match was declined or is already in the meeting.
            case noSureMatch
        }

        public var named: [Named]
        /// nil when someone was named.
        public var why: Why?
    }

    /// Names the people of `meeting` a print recognises, as the window names them (the note's headers and the store
    /// together), marked as recognised; a match with You merges that person into "you". Nobody is named a person the
    /// author declined for them in “May also be in”, or a person another key of the meeting already has (one voice split
    /// in two by speaker detection would show the same name twice), except You (meeting page design §6.1). `prints`:
    /// read beforehand, off the main thread (`prints(in:except:)`), or here.
    @discardableResult
    public func recognise(_ meeting: Meeting, prints: [Int: Voices.Print]? = nil) throws -> Recognition {
        let unnamed = try unnamedVoices(meeting.id)
        let links = Voices.recognise(unnamed, prints: try prints ?? self.prints(except: meeting.id))
        let you = try youID()
        let people = try self.people(meeting.id)
        let taken = Set(people.compactMap(\.person)).subtracting([you])
        struct Pair: Hashable { let key: String, person: Int }
        let declined = Set(try sqlite.rows("SELECT key, person FROM declined WHERE meeting = ?", [meeting.id]) { row in
            Pair(key: row.text(0) ?? "", person: row.int(1))
        })
        let applied = links.filter { key, person in
            (person != you || meeting.you != nil) && !taken.contains(person) && !declined.contains(Pair(key: key, person: person))
        }
        guard !applied.isEmpty else {
            let keys = Set(try lines(meeting.id).map(\.current))
            let why: Recognition.Why = if !people.contains(where: { $0.person == nil && keys.contains($0.key) }) { .everyoneNamed }
                else if unnamed.isEmpty { .noVoices }
                else if unnamed.values.allSatisfy({ $0.count < Voices.enough }) { .tooFewSamples }
                else { .noSureMatch }
            return Recognition(named: [], why: why)
        }
        try change([meeting]) {
            for (key, person) in applied {
                if person == you, let label = meeting.you {
                    try merge(meeting.id, person: key, into: label)
                } else {
                    try link(meeting.id, key: key, to: person)
                    try sqlite.run("UPDATE people SET recognised = 1 WHERE meeting = ? AND key = ?", [meeting.id, key])
                }
            }
        }
        let now = try self.people(meeting.id)
        return Recognition(named: people.compactMap { person in
            guard let link = applied[person.key] else { return nil }
            return link == you ? .init(key: person.key, name: meeting.you ?? "", isYou: true)
                : .init(key: person.key, name: now.first { $0.key == person.key }?.name ?? person.key, isYou: false)
        }, why: nil)
    }

    /// May also be in (voices design §6): the samples of each unnamed person (by key) of each meeting `person` isn't in,
    /// leaving out the ones declined for `person`.
    public func suggestedVoices(for person: Int) throws -> [Int: [String: [VoiceSample]]] {
        let rows = try sqlite.rows("""
            SELECT meeting, key, vector FROM line_voices
            WHERE person IS NULL AND meeting NOT IN (SELECT meeting FROM people WHERE person = ?)
              AND NOT EXISTS (SELECT 1 FROM declined
                WHERE declined.meeting = line_voices.meeting AND declined.key = line_voices.key AND declined.person = ?)
            """, [person, person]) { row in
            VoiceSample(blob: row.blob(2)).map { (meeting: row.int(0), key: row.text(1) ?? "", sample: $0) }
        }
        return Dictionary(grouping: rows, by: \.meeting).mapValues { Dictionary(grouping: $0, by: \.key).mapValues { $0.map(\.sample) } }
    }

    /// May also be in for `person` in one step, on a connection of its own, off the main thread (query plans design §7.5):
    /// it reads every unnamed voice kept. `found` is `Voices.suggestions`; `prints` are the ones it compared with: the
    /// given ones, else everyone's, read here only when there is an unnamed voice to compare (still nil when there isn't).
    public static func suggestions(in file: URL, for person: Int, prints: [Int: Voices.Print]?) async throws
        -> (found: [Int: String], prints: [Int: Voices.Print]?) {
        try await Task.detached {
            let store = MeetingStore(file: file)
            let unnamed = try store.suggestedVoices(for: person)
            guard !unnamed.isEmpty else { return ([:], prints) }
            let prints = try prints ?? store.prints()
            return (Voices.suggestions(person, unnamed: unnamed, prints: prints), prints)
        }.value
    }

    /// Name them (voices design §6): the suggested people (key by meeting) become `person`, in the notes too, unless they
    /// were named meanwhile; the `declined` ones aren't suggested for `person` again.
    public func nameSuggested(_ person: Int, named: [Int: String], declined: [Int: String]) throws {
        try change(try meetings().filter { named[$0.id] != nil }) {
            for (meeting, key) in named {
                try sqlite.run("UPDATE people SET person = ?, name = NULL, recognised = 0 WHERE meeting = ? AND key = ? AND person IS NULL",
                               [person, meeting, key])
            }
            for (meeting, key) in declined {
                try sqlite.run("INSERT OR IGNORE INTO declined (meeting, key, person) VALUES (?, ?, ?)", [meeting, key, person])
            }
        }
    }

    /// The samples of lines that belong to nobody named, in meetings started before `date` (voices design §4: 30 days).
    public func forgetUnnamedVoices(before date: Date) throws {
        try sqlite.runIfExists("""
            DELETE FROM samples WHERE meeting IN (SELECT id FROM meetings WHERE start < ?) AND NOT EXISTS (
              SELECT 1 FROM line_voices AS named WHERE named.meeting = samples.meeting AND named.timestamp = samples.timestamp
                AND named.ord = samples.ord AND named.person IS NOT NULL)
            """, [date.timeIntervalSince1970])
    }

    /// `forgetUnnamedVoices(before:)` on a connection of its own, off the main thread: it checks every old sample (query
    /// plans design §7.5). Only samples of nobody named go, so prints and People's counts don't change.
    public static func forgetUnnamedVoices(in file: URL, before date: Date) async throws {
        try await Task.detached { try MeetingStore(file: file).forgetUnnamedVoices(before: date) }.value
    }

    /// Delete voice…: the samples of the lines that are `person`'s now. The person and their names stay.
    public func deleteVoice(_ person: Int) throws {
        try sqlite.runIfExists("""
            DELETE FROM samples WHERE (meeting, timestamp, ord) IN (SELECT meeting, timestamp, ord FROM line_voices WHERE person = ?)
            """, [person])
    }

    /// Delete all voices…: every sample, named or not.
    public func deleteAllVoices() throws {
        try sqlite.runIfExists("DELETE FROM samples")
    }
}
