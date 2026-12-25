import Foundation

/// The call's audio of a meeting whose people weren't told apart, kept beside failed dictations (`Paths.failedDir`) for
/// `failedAudioHours`, a day at most, to be detected again (known bugs design §4.2): `meeting-<its start>.wav`, the call's
/// side only (all the Mac played, as the tap records it), and a `.json` with where its lines are, and none of their text.
/// `FailedAudio.cleanup` deletes both in time. By its start, which the session that keeps it knows and the list has too.
public enum KeptCall {
    static let prefix = "meeting-"

    /// A call line: its place in the note, its offsets in the audio in seconds, and how many lines its second had, so a
    /// second whose lines changed since can be told.
    public struct Line: Codable, Equatable, Sendable {
        public var timestamp: String
        public var order: Int
        public var start: Double
        public var end: Double
        public var of: Int

        public var place: MeetingNote.Place { .init(timestamp: timestamp, order: order) }
        public var offsets: Range<Double> { start..<max(start, end) }
    }


    public struct Found: Sendable {
        public var audio: URL
        public var lines: [Line]
        /// When it is deleted.
        public var until: Date
    }

    private static func files(_ start: Date, in dir: URL) -> (audio: URL, lines: URL) {
        let name = "\(prefix)\(Int((start.timeIntervalSince1970 * 1000).rounded()))"
        return (dir.appending(path: "\(name).wav"), dir.appending(path: "\(name).json"))
    }

    /// Moves the `audio` of the meeting that began at `start` there. Its time runs from when it was written.
    public static func keep(_ audio: URL, lines: [Line], of start: Date, in dir: URL) throws {
        try FailedAudio.folder(dir)
        let files = files(start, in: dir)
        do {
            try FileManager.default.moveItem(at: audio, to: files.audio)
            OwnerOnly.file(files.audio)
            try JSONEncoder().encode(lines).write(to: files.lines, options: .atomic)
            OwnerOnly.file(files.lines)
        } catch {
            delete(start, in: dir) // both or neither
            throw error
        }
    }

    /// nil when none is kept for this meeting, or its time is up.
    public static func find(_ start: Date, in dir: URL, hours: Int, now: Date) -> Found? {
        let files = files(start, in: dir)
        guard let until = FailedAudio.until(files.audio, hours: hours, now: now), until > now,
              let lines = try? JSONDecoder().decode([Line].self, from: Data(contentsOf: files.lines)) else { return nil }
        return Found(audio: files.audio, lines: lines, until: until)
    }

    /// The meetings that have one, with when it is deleted.
    public static func all(of meetings: [MeetingStore.Meeting], in dir: URL, hours: Int, now: Date) -> [Int: Date] {
        let names = Set((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [])
        return Dictionary(uniqueKeysWithValues: meetings.compactMap { meeting in
            guard names.contains(files(meeting.start, in: dir).audio.lastPathComponent) else { return nil }
            return find(meeting.start, in: dir, hours: hours, now: now).map { (meeting.id, $0.until) }
        })
    }

    public static func delete(_ start: Date, in dir: URL) {
        let files = files(start, in: dir)
        for file in [files.audio, files.lines] { try? FileManager.default.removeItem(at: file) }
    }
}
