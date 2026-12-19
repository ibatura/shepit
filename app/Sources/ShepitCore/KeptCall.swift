import Foundation

/// The call's audio of a meeting whose people weren't told apart, kept beside failed dictations (`Paths.failedDir`) for
/// `failedAudioHours`, a day at most, to be detected again (known bugs design §4.2): `meeting-<id>.wav`, the call's side
/// only (all the Mac played, as the tap records it), and `meeting-<id>.json` with where its lines are, and none of their
/// text. `FailedAudio.cleanup` deletes both in time.
public enum KeptCall {
    /// A long `failedAudioHours` was set for short dictations, not for whole calls.
    static func hours(_ failedAudioHours: Int) -> Int { min(failedAudioHours, 24) }
    static func isOne(_ file: URL) -> Bool { file.lastPathComponent.hasPrefix("meeting-") }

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

    private struct Info: Codable {
        /// The meeting's start: a removed meeting's number can be used again.
        var start: Double
        var lines: [Line]
    }

    public struct Found: Sendable {
        public var audio: URL
        public var lines: [Line]
        /// When it is deleted.
        public var until: Date
    }

    private static func files(_ meeting: Int, in dir: URL) -> (audio: URL, info: URL) {
        (dir.appending(path: "meeting-\(meeting).wav"), dir.appending(path: "meeting-\(meeting).json"))
    }

    /// Moves `audio` there, over what another meeting with this number left. Its time runs from when it was written.
    public static func keep(_ audio: URL, lines: [Line], of meeting: MeetingStore.Meeting, in dir: URL) throws {
        try FailedAudio.folder(dir)
        delete(meeting.id, in: dir)
        let files = files(meeting.id, in: dir)
        do {
            try FileManager.default.moveItem(at: audio, to: files.audio)
            OwnerOnly.file(files.audio)
            try JSONEncoder().encode(Info(start: meeting.start.timeIntervalSince1970, lines: lines)).write(to: files.info, options: .atomic)
            OwnerOnly.file(files.info)
        } catch {
            delete(meeting.id, in: dir) // both or neither
            throw error
        }
    }

    /// nil when none is kept for this meeting, or its time is up.
    public static func find(_ meeting: MeetingStore.Meeting, in dir: URL, hours: Int, now: Date) -> Found? {
        let files = files(meeting.id, in: dir)
        guard let written = try? files.audio.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
              let info = try? JSONDecoder().decode(Info.self, from: Data(contentsOf: files.info)),
              abs(info.start - meeting.start.timeIntervalSince1970) < 1 else { return nil }
        let until = FailedAudio.until(written, hours: Self.hours(hours), now: now)
        return until > now ? Found(audio: files.audio, lines: info.lines, until: until) : nil
    }

    /// The meetings that have one, with when it is deleted.
    public static func all(of meetings: [MeetingStore.Meeting], in dir: URL, hours: Int, now: Date) -> [Int: Date] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        let ids = Set(names.compactMap { $0.wholeMatch(of: /meeting-(\d+)\.wav/).flatMap { Int($0.1) } })
        guard !ids.isEmpty else { return [:] }
        return Dictionary(uniqueKeysWithValues: meetings.filter { ids.contains($0.id) }.compactMap { meeting in
            find(meeting, in: dir, hours: hours, now: now).map { (meeting.id, $0.until) }
        })
    }

    public static func delete(_ meeting: Int, in dir: URL) {
        let files = files(meeting, in: dir)
        for file in [files.audio, files.info] { try? FileManager.default.removeItem(at: file) }
    }
}
