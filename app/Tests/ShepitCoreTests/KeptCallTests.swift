import Foundation
import Testing
@testable import ShepitCore

// Known bugs design §4.2.
struct KeptCallTests {
    private let dir = FileManager.default.temporaryDirectory.appending(path: "kept-\(UUID().uuidString)", directoryHint: .isDirectory)
    private let now = Date(timeIntervalSince1970: 1_785_484_800)
    private var failed: URL { dir.appending(path: "failed", directoryHint: .isDirectory) }
    private let lines = [KeptCall.Line(timestamp: "2026-07-31 10:00:03", order: 0, start: 3.2, end: 4.5, of: 1)]

    private func meeting(_ id: Int, start: Double = 0) -> MeetingStore.Meeting {
        .init(id: id, path: "/n/\(id).md", title: nil, app: nil, start: now.addingTimeInterval(start - 3600), duration: 60, you: nil)
    }

    /// A call's audio written at `now`, as Stop leaves it.
    private func audio(_ count: Int = 10) throws -> URL {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appending(path: "call.wav")
        try WAV.data(samples: [Float](repeating: 0.1, count: count)).write(to: file)
        try FileManager.default.setAttributes([.modificationDate: now], ofItemAtPath: file.path)
        return file
    }

    @Test func aCallIsKeptForItsMeetingUntilItsTimeIsUp() throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        let source = try audio()
        try KeptCall.keep(source, lines: lines, of: meeting(5), in: failed)
        #expect(!FileManager.default.fileExists(atPath: source.path))
        #expect(permissions(failed) == 0o700)
        #expect(try FileManager.default.contentsOfDirectory(atPath: failed.path).sorted() == ["meeting-5.json", "meeting-5.wav"])
        for name in ["meeting-5.json", "meeting-5.wav"] { #expect(permissions(failed.appending(path: name)) == 0o600) }
        let found = try #require(KeptCall.find(meeting(5), in: failed, hours: 24, now: now.addingTimeInterval(86_399)))
        #expect(found.lines == lines && found.until == now.addingTimeInterval(86_400))
        #expect(KeptCall.find(meeting(5), in: failed, hours: 24, now: now.addingTimeInterval(86_400)) == nil)
        #expect(KeptCall.find(meeting(5), in: failed, hours: 0, now: now) == nil)
        #expect(KeptCall.all(of: [meeting(4), meeting(5)], in: failed, hours: 24, now: now) == [5: found.until])
        KeptCall.delete(5, in: failed)
        #expect(try FileManager.default.contentsOfDirectory(atPath: failed.path).isEmpty)
        #expect(KeptCall.all(of: [meeting(5)], in: dir.appending(path: "none"), hours: 24, now: now).isEmpty)
    }

    /// A removed meeting's number can be used again.
    @Test func anotherMeetingWithItsNumberGetsNoneOfIt() throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        try KeptCall.keep(try audio(), lines: lines, of: meeting(5), in: failed)
        #expect(KeptCall.find(meeting(5, start: 600), in: failed, hours: 24, now: now) == nil)
        try KeptCall.keep(try audio(20), lines: [], of: meeting(5, start: 600), in: failed)
        let found = try #require(KeptCall.find(meeting(5, start: 600), in: failed, hours: 24, now: now))
        #expect(try found.lines.isEmpty && WAV.count(found.audio) == 20)
    }

    /// Thirty days suit a short dictation that failed, not a whole call.
    @Test func aCallIsKeptForADayAtMost() throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        try KeptCall.keep(try audio(), lines: lines, of: meeting(5), in: failed)
        #expect(KeptCall.find(meeting(5), in: failed, hours: 720, now: now)?.until == now.addingTimeInterval(86_400))
        let dictation = failed.appending(path: "2026-07-31_10-00-00.wav"), kept = failed.appending(path: "meeting-5.json")
        try Data().write(to: dictation)
        for file in [dictation, kept] { try FileManager.default.setAttributes([.modificationDate: now], ofItemAtPath: file.path) }
        FailedAudio.cleanup(failed, olderThanHours: 720, now: now.addingTimeInterval(86_401))
        #expect(try FileManager.default.contentsOfDirectory(atPath: failed.path) == [dictation.lastPathComponent])
    }

    @Test func audioFromAfterNowIsNotKeptLonger() throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        try KeptCall.keep(try audio(), lines: lines, of: meeting(5), in: failed)
        #expect(KeptCall.find(meeting(5), in: failed, hours: 24, now: now.addingTimeInterval(-60)) != nil) // a small correction
        let before = now.addingTimeInterval(-7200) // the clock set back by two hours
        #expect(KeptCall.find(meeting(5), in: failed, hours: 24, now: before) == nil)
        FailedAudio.cleanup(failed, olderThanHours: 24, now: before)
        #expect(!FileManager.default.fileExists(atPath: failed.appending(path: "meeting-5.wav").path))
    }

    @Test func theFolderIsLeftOutOfBackups() throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        try KeptCall.keep(try audio(), lines: lines, of: meeting(5), in: failed)
        #expect(try URL(filePath: failed.path, directoryHint: .isDirectory).resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }

    @Test func aCallWithoutItsLinesIsNotOffered() throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        try KeptCall.keep(try audio(), lines: lines, of: meeting(5), in: failed)
        try Data("{".utf8).write(to: failed.appending(path: "meeting-5.json"))
        #expect(KeptCall.find(meeting(5), in: failed, hours: 24, now: now) == nil)
    }

    @Test func theAudioIsNotKeptWithoutItsLines() throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        let unwritable = [KeptCall.Line(timestamp: "2026-07-31 10:00:03", order: 0, start: .nan, end: 4.5, of: 1)] // no JSON for it
        let call = try audio()
        #expect(throws: (any Error).self) { try KeptCall.keep(call, lines: unwritable, of: meeting(5), in: failed) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: failed.path).isEmpty)
    }

    @Test func theCleanupOfFailedAudioTakesItInTime() throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        try KeptCall.keep(try audio(), lines: lines, of: meeting(5), in: failed)
        try FileManager.default.setAttributes([.modificationDate: now], ofItemAtPath: failed.appending(path: "meeting-5.json").path)
        FailedAudio.cleanup(failed, olderThanHours: 24, now: now.addingTimeInterval(86_000))
        #expect(KeptCall.find(meeting(5), in: failed, hours: 24, now: now) != nil)
        FailedAudio.cleanup(failed, olderThanHours: 24, now: now.addingTimeInterval(86_401))
        #expect(try FileManager.default.contentsOfDirectory(atPath: failed.path).isEmpty)
    }
}
