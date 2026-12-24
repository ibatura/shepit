import Foundation
import Testing
@testable import ShepitCore

// Spec §5.1–5.5, §5.10, §6, with fake audio, voice detection, recognition and speakers.

@MainActor
private final class FakeAudio: MeetingAudioSource {
    var startError: Error?
    var onStart: (() -> Void)?
    private(set) var started = false
    private(set) var stopped = false
    private var onSamples: (@Sendable ([Float], Int) -> Void)?
    private var onFailure: (@MainActor (String) -> Void)?
    private var index = 0

    func start(onSamples: @escaping @Sendable ([Float], Int) -> Void, onFailure: @escaping @MainActor (String) -> Void) throws -> String? {
        onStart?()
        if let startError { throw startError }
        started = true
        self.onSamples = onSamples
        self.onFailure = onFailure
        return nil
    }

    func stop() { stopped = true }

    func push(_ samples: [Float]) {
        onSamples?(samples, index)
        index += samples.count
    }

    func fail(_ message: String) { onFailure?(message) }
}

/// Loud frames are speech.
private struct FakeVAD: VoiceDetector {
    func probability(_ frame: [Float]) async throws -> Float { (frame.map(abs).max() ?? 0) > 0.1 ? 0.9 : 0.05 }
}

/// Like Silero: one sample that isn't sound (NaN, infinite, far beyond full scale) breaks it for good, and every
/// later frame reads as speech.
private actor BreakableVAD: VoiceDetector {
    private var broken = false
    func probability(_ frame: [Float]) async throws -> Float {
        if frame.contains(where: { !($0.magnitude <= 4) }) { broken = true }
        return broken ? 0.97 : try await FakeVAD().probability(frame)
    }
}

private struct Unrecognizable: Error {}

/// Tells the streams apart by loudness: 0.5 is "my" speech, 0.3 the call's, 0.2 a lone ".", 0.7 can't be recognized.
private let fakeTranscribe: @Sendable ([Float], String?, String) async throws -> Transcript = { samples, _, _ in
    let peak = samples.map(abs).max() ?? 0
    if peak > 0.6 { throw Unrecognizable() }
    let text = peak > 0.4 ? "мій текст" : peak > 0.25 ? "їхній текст" : "."
    return Transcript(text: text, segments: [Segment(text: text, start: 0, end: Double(samples.count) / 16_000)], detectedLanguage: nil)
}

private func seconds(_ s: Double, _ amplitude: Float = 0) -> [Float] {
    [Float](repeating: amplitude, count: Int(s * 16_000))
}

@MainActor
struct MeetingSessionTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Kyiv")!
        return calendar
    }()

    private final class Clock: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    private struct Rig {
        let session: MeetingSession
        let mic: FakeAudio
        let call: FakeAudio
        let config: MeetingConfig
        let clock: Clock
        let root: URL
        var notices: [String] = []
        var note: String { (try? String(contentsOf: config.noteFile, encoding: .utf8)) ?? "<missing>" }
        /// The note's entries, without the line that says nobody was told apart: most tests run without a speaker model.
        var body: String { MeetingNote.Undetected.allCases.reduce(MeetingPage.copied(note, lines: [])) { $0.replacingOccurrences(of: $1.line, with: "") } }
    }

    private func rig(vad: @escaping @Sendable () -> any VoiceDetector = { FakeVAD() },
                     transcribe: @escaping @Sendable ([Float], String?, String) async throws -> Transcript = fakeTranscribe,
                     speakers: (@Sendable ([Float]) async throws -> Diarization)? = { _ in Diarization(turns: [SpeakerTurn(speaker: "S3", start: 0, end: 1000)]) },
                     second: Int = 30, keptCalls: Bool = true, change: (inout MeetingConfig) -> Void = { _ in }) -> Rig {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let start = calendar.date(from: DateComponents(year: 2026, month: 7, day: 31, hour: 18, minute: 22, second: second))!
        var config = MeetingConfig(noteFile: root.appending(path: "notes/meeting.md"), frontMatter: "---\ntags: [transcript]\n---\n",
                                   myName: "Ivan Batura", sessionDir: root.appending(path: "tmp/meeting-1", directoryHint: .isDirectory),
                                   stateDir: root.appending(path: "state", directoryHint: .isDirectory),
                                   engine: EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        config.frameSamples = 1600
        config.echoWindow = 0 // fake streams say different words; the hold is tested in MeetingQueueTests
        config.calendar = calendar
        change(&config)
        let clock = Clock(start)
        let mic = FakeAudio(), call = FakeAudio()
        let failed = keptCalls ? root.appending(path: "failed", directoryHint: .isDirectory) : nil
        let session = MeetingSession(config: config, mic: mic, call: call,
                                     services: MeetingServices(makeVAD: vad, transcribe: transcribe, speakers: speakers, keptCalls: { failed }),
                                     now: { clock.now })
        return Rig(session: session, mic: mic, call: call, config: config, clock: clock, root: root)
    }

    private func collectNotices(_ rig: inout Rig) -> () -> [String] {
        final class Box { var items: [String] = [] }
        let box = Box()
        rig.session.onNotice = { box.items.append($0) }
        return { box.items }
    }

    /// Mic: speech 0.5–1.5 s. Call: speech 2–3 s. Both: 4 s in total.
    private func talk(_ r: Rig) {
        r.mic.push(seconds(0.5) + seconds(1, 0.5) + seconds(2.5))
        r.call.push(seconds(2) + seconds(1, 0.3) + seconds(1))
    }

    @Test func theNoteExistsBeforeCaptureStarts() throws {
        let r = rig()
        defer { try? FileManager.default.removeItem(at: r.root) }
        var existed = false
        r.mic.onStart = { existed = FileManager.default.fileExists(atPath: r.config.noteFile.path) }
        try r.session.start()
        #expect(existed)
        #expect(r.note == r.config.frontMatter)
        #expect(r.session.state == .recording(elapsed: 0, waiting: 0))
    }

    @Test func aFolderThatCannotBeCreatedFailsStartWithThePath() throws {
        let r = rig(change: { $0.noteFile = URL(fileURLWithPath: "/dev/null/notes/meeting.md") })
        defer { try? FileManager.default.removeItem(at: r.root) }
        #expect { try r.session.start() } throws: { ($0 as? MeetingError)?.errorDescription?.contains("/dev/null/notes") == true }
        #expect(!r.mic.started && !r.call.started)
    }

    @Test func aCallTapThatCannotStartStopsTheMicAndLeavesNothing() throws {
        let r = rig()
        defer { try? FileManager.default.removeItem(at: r.root) }
        r.call.startError = MeetingError("denied")
        #expect { try r.session.start() } throws: { ($0 as? MeetingError)?.errorDescription?.contains("Screen & System Audio Recording") == true }
        #expect(r.mic.stopped)
        #expect(!FileManager.default.fileExists(atPath: r.config.noteFile.path))
        #expect(!FileManager.default.fileExists(atPath: r.config.sessionDir.path))
        #expect(!FileManager.default.fileExists(atPath: r.config.stateDir.appending(path: MeetingSession.activeMeetingFile).path))
    }

    /// A header as each line time writes it on the rig's day.
    private func header(_ label: String, _ clock: String, _ fromStart: String, _ lineTime: MeetingNote.LineTime) -> String {
        switch lineTime {
        case .clock: "[\(label)] 2026-07-31 \(clock)"
        case .both: "[\(label)] 2026-07-31 \(clock) · \(fromStart)"
        case .start: "[\(label)] \(fromStart)"
        }
    }

    @Test(arguments: MeetingNote.LineTime.allCases)
    func bothStreamsReachTheNoteInTimeOrderWithLiveLabels(_ lineTime: MeetingNote.LineTime) async throws {
        let r = rig(speakers: nil) { $0.lineTime = lineTime }
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        talk(r)
        await r.session.settle()
        let body = header("Ivan Batura", "18:22:30", "00:00:00", lineTime) + "\nмій текст\n"
            + header("Participants", "18:22:31", "00:00:01", lineTime) + "\nїхній текст\n"
        #expect(r.body == body)
        // The window's live entries are what the note reads back as, line numbers aside.
        func unnumbered(_ entries: [MeetingNote.Entry]) -> [MeetingNote.Entry] { entries.map { var e = $0; e.line = 0; return e } }
        #expect(unnumbered(r.session.liveEntries) == unnumbered(MeetingNote.parse(r.note).entries))
        await r.session.stop()
        #expect(r.body == body)
        #expect(r.note.hasPrefix("---\ntags: [transcript]\n---\n")) // no change of language: no line
    }

    // Meeting languages spec §6, §9: each phrase is recognised in the session's language as it is when the phrase's turn
    // comes, so a change while it records reaches the phrases still waiting; the phrase being recognised keeps the old one.
    @Test func aLanguageChangedWhileRecordingReachesThePhrasesAfterIt() async throws {
        final class Asked: @unchecked Sendable {
            var languages: [String] = []
            weak var session: MeetingSession?
        }
        let asked = Asked()
        let r = rig(transcribe: { samples, leaning, language in
            asked.languages.append(language)
            await MainActor.run { asked.session?.language = "uk" } // the second time it is uk already
            return try await fakeTranscribe(samples, leaning, language)
        }, second: 59, change: { $0.language = "en" }) // with speakers: the line is written after their labels
        defer { try? FileManager.default.removeItem(at: r.root) }
        asked.session = r.session
        #expect(r.session.language == "en")
        try r.session.start()
        talk(r) // a phrase on each stream
        await r.session.settle()
        #expect(asked.languages == ["en", "uk"])
        #expect(r.body.contains("мій текст") && r.body.contains("їхній текст"))
        await r.session.stop()
        // Every language it used, by name, a change with its first phrase's clock time (spec §7): the call's, at 18:23:01,
        // not the pick's or the start's (18:22:59).
        #expect(r.note.hasPrefix("---\nlanguage: English → Ukrainian (18:23)\ntags: [transcript]\n---\n"))
        #expect(permissions(r.config.noteFile) == 0o600) // the line's rewrite keeps the note owner-only (security review)
    }

    /// Meeting languages spec §7: the note names the languages its phrases were recognised in, not every pick.
    @Test func theNoteNamesTheLanguagesItsPhrasesUsed() async throws {
        let back = rig(speakers: nil, change: { $0.language = "en" })
        defer { try? FileManager.default.removeItem(at: back.root) }
        try back.session.start()
        back.session.language = "uk"
        back.session.language = "en" // a mis-click put right before any phrase
        talk(back)
        await back.session.settle()
        await back.session.stop()
        #expect(back.note.hasPrefix("---\ntags: [transcript]\n---\n"))

        let later = rig(speakers: nil, change: { $0.language = "en" })
        defer { try? FileManager.default.removeItem(at: later.root) }
        try later.session.start()
        later.session.language = "uk" // before any phrase: the whole meeting is in Ukrainian
        talk(later)
        await later.session.settle()
        await later.session.stop()
        #expect(later.note.hasPrefix("---\nlanguage: Ukrainian\ntags: [transcript]\n---\n"))

        // A phrase that gave no words (only "."), here the one in Ukrainian, names no language (code review).
        final class Back: @unchecked Sendable { weak var session: MeetingSession? }
        let back2 = Back()
        let noise = rig(transcribe: { samples, leaning, language in
            guard language == "uk" else { return try await fakeTranscribe(samples, leaning, language) }
            await MainActor.run { back2.session?.language = "en" }
            return Transcript(text: ".", segments: [], detectedLanguage: nil)
        }, speakers: nil, change: { $0.language = "en" })
        defer { try? FileManager.default.removeItem(at: noise.root) }
        back2.session = noise.session
        try noise.session.start()
        noise.session.language = "uk"
        talk(noise)
        await noise.session.settle()
        await noise.session.stop()
        #expect(noise.note.hasPrefix("---\ntags: [transcript]\n---\n"))
    }

    /// Code review: Shepit quitting mid-meeting names the languages used too, as Stop does.
    @Test func aQuitNamesTheLanguagesItsPhrasesUsed() async throws {
        let r = rig(speakers: nil, change: { $0.language = "en" })
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.session.language = "uk"
        talk(r)
        await r.session.settle()
        r.session.interrupt()
        #expect(r.note.hasPrefix("---\nlanguage: Ukrainian\ntags: [transcript]\n---\n"))
        #expect(r.body.hasSuffix("⚠ Recording interrupted at 18:22:30\n"))
    }

    @Test func anEntryWaitsForTheOtherStreamsOpenPhrase() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.call.push(seconds(0.2) + seconds(3, 0.3)) // the call is still talking
        r.mic.push(seconds(1) + seconds(1, 0.5) + seconds(1))
        await r.session.settle()
        #expect(r.body.isEmpty) // my phrase started after the call's open phrase
        r.call.push(seconds(1))
        await r.session.settle()
        #expect(r.body == "[Participants] 2026-07-31 18:22:30\nїхній текст\n[Ivan Batura] 2026-07-31 18:22:30\nмій текст\n")
    }

    @Test func callAudioIsKeptOnlyUntilTheSessionEnds() async throws {
        let r = rig()
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        talk(r)
        await r.session.settle()
        #expect(try FileManager.default.contentsOfDirectory(atPath: r.config.sessionDir.path) == ["call.wav"])
        let size = try FileManager.default.attributesOfItem(atPath: r.config.sessionDir.appending(path: "call.wav").path)[.size] as? Int
        #expect(size == 44 + 4 * 16_000 * 2) // all call audio so far, as 16-bit
        let active = r.config.stateDir.appending(path: MeetingSession.activeMeetingFile)
        #expect(try String(contentsOf: active, encoding: .utf8) == r.config.noteFile.path + "\n")
        #expect(permissions(active) == 0o600 && permissions(r.config.noteFile) == 0o600) // meeting page design §7
        await r.session.stop()
        #expect(!FileManager.default.fileExists(atPath: r.config.sessionDir.path))
        #expect(!FileManager.default.fileExists(atPath: active.path))
        #expect(!FileManager.default.fileExists(atPath: r.config.stateDir.appending(path: "last-meeting").path))
        #expect(r.session.liveEntries.count == r.session.entries && r.session.entries > 0)
        #expect(r.session.liveEntries.map(\.line) == Array(0..<r.session.entries))
        #expect(r.session.wordCount > 0)
    }

    @Test func anEmptyTranscriptIsRemoved() async throws {
        let r = rig()
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        #expect(!r.session.removeEmptyNote()) // still recording
        r.clock.now += 4
        await r.session.stop()
        #expect(r.session.entries == 0)
        #expect(r.session.removeEmptyNote())
        #expect(!FileManager.default.fileExists(atPath: r.config.noteFile.path))
    }

    @Test func aTranscriptWithEntriesIsNotRemoved() async throws {
        let r = rig()
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        talk(r)
        r.clock.now += 4
        await r.session.stop()
        #expect(r.session.entries == 2)
        #expect(!r.session.removeEmptyNote())
        #expect(FileManager.default.fileExists(atPath: r.config.noteFile.path))
    }

    /// A line break in the name is written as a space; an empty name makes no header, and its line still counts.
    @Test(arguments: [("Ivan\nB.", "Ivan B."), ("", "")])
    func yourLinesCountWhateverTheName(_ name: String, _ label: String) async throws {
        let r = rig(speakers: nil) { $0.myName = name; $0.lineTime = .start }
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        talk(r)
        await r.session.settle()
        #expect(r.session.entries == 2 && r.session.liveEntries.map(\.label) == [label, MeetingNote.callLabel])
    }

    @Test(arguments: MeetingNote.LineTime.allCases)
    func stopDetectsSpeakersRelabelsAndReportsTheMeeting(_ lineTime: MeetingNote.LineTime) async throws {
        let r = rig(change: { $0.app = .teams; $0.lineTime = lineTime })
        defer { try? FileManager.default.removeItem(at: r.root) }
        var record: MeetingRecord?
        r.session.onFinished = { record = $0 }
        var states: [MeetingState] = []
        r.session.onState = { states.append($0) }
        try r.session.start()
        talk(r)
        r.clock.now += 4
        await r.session.stop()
        #expect(r.body == header("Ivan Batura", "18:22:30", "00:00:00", lineTime) + "\nмій текст\n"
                + header("Person 1", "18:22:31", "00:00:01", lineTime) + "\nїхній текст\n")
        // Talk time is keyed as the note's headers read.
        #expect(Set(r.session.talk.keys.map(\.timestamp)) == Set(MeetingNote.parse(r.note).entries.map(\.timestamp)))
        #expect(r.session.state == .done(speakers: 1))
        #expect(states.contains(.detectingSpeakers))
        let got = try #require(record)
        #expect(got.wordsMine == 2 && got.wordsCall == 2 && got.speakers == 1 && got.failedChunks == 0)
        #expect(got.duration == 4)
        #expect(got.engine == r.config.engine && got.app == .teams)
        #expect(got.diarizationSeconds != nil)
    }

    @Test func callLinesGetVoiceSamplesOnlyWithWindowsAndEveryLineItsTalkTime() async throws {
        var vector = [Float](repeating: 0, count: VoiceSample.size)
        vector[7] = 1
        let voice = try #require(VoiceSample(vector))
        let windows = rig(speakers: { _ in Diarization(turns: [SpeakerTurn(speaker: "S3", start: 0, end: 1000)],
                                                       windows: [VoiceWindow(speaker: "S3", start: 1.5, end: 3.5, sample: voice)]) })
        let without = rig()
        defer { for r in [windows, without] { try? FileManager.default.removeItem(at: r.root) } }
        for r in [windows, without] {
            try r.session.start()
            talk(r)
            r.clock.now += 4
            await r.session.stop()
        }
        let mine = MeetingNote.Place(timestamp: "2026-07-31 18:22:30", order: 0), theirs = MeetingNote.Place(timestamp: "2026-07-31 18:22:31", order: 0)
        #expect(windows.session.samples == [theirs: voice]) // the microphone's line has none
        #expect(without.session.samples.isEmpty) // Remember voices off: no windows
        #expect(Set(windows.session.talk.keys) == [mine, theirs] && windows.session.talk.values.allSatisfy { $0 > 0 })
    }

    /// The microphone's speaker detection on the audio it is given: a run of 0.5 is you (Y), of 0.45 someone in the
    /// room (R), each with one window.
    private final class MicSpeakers: @unchecked Sendable {
        var heard: [[Float]] = []
        let you: VoiceSample, room: VoiceSample

        init(_ you: VoiceSample, _ room: VoiceSample) {
            self.you = you
            self.room = room
        }

        func detect(_ audio: [Float]) -> Diarization {
            heard.append(audio)
            var turns: [SpeakerTurn] = [], windows: [VoiceWindow] = []
            var i = 0
            while i < audio.count {
                guard audio[i] > 0.1 else { i += 1; continue }
                let isRoom = audio[i] < 0.475
                var j = i
                while j < audio.count, audio[j] > 0.1, (audio[j] < 0.475) == isRoom { j += 1 }
                let start = Double(i) / 16_000, end = Double(j) / 16_000
                turns.append(SpeakerTurn(speaker: isRoom ? "R" : "Y", start: start, end: end))
                windows.append(VoiceWindow(speaker: isRoom ? "R" : "Y", start: start, end: end, sample: isRoom ? room : you))
                i = j
            }
            return Diarization(turns: turns, windows: windows)
        }
    }

    private func axis(_ index: Int) throws -> VoiceSample {
        var vector = [Float](repeating: 0, count: VoiceSample.size)
        vector[index] = 1
        return try #require(VoiceSample(vector))
    }

    @Test func yourLinesGetSamplesOfYourVoiceFromTheMicrophone() async throws {
        let speakers = MicSpeakers(try axis(1), try axis(2))
        let detect: @Sendable ([Float]) async throws -> Diarization = { speakers.detect($0) }
        let on = rig(speakers: detect, change: { $0.rememberVoices = true })
        let off = rig(speakers: detect)
        let blocked = rig(speakers: detect, change: { $0.rememberVoices = true })
        let short = rig(speakers: detect, change: { $0.rememberVoices = true; $0.micVoiceSeconds = 0.5 })
        defer { for r in [on, off, blocked, short] { try? FileManager.default.removeItem(at: r.root) } }
        try FileManager.default.createDirectory(at: blocked.config.sessionDir.appending(path: "mic.wav"), withIntermediateDirectories: true)
        var kept: [[String]] = []
        for r in [on, off, blocked, short] {
            try r.session.start()
            // Your lines at 0.5–1.5 and 2.5–3.5 s, someone in the room at 4.5–5.5 s; the call is silent.
            r.mic.push(seconds(0.5) + seconds(1, 0.5) + seconds(1) + seconds(1, 0.5) + seconds(1) + seconds(1, 0.45) + seconds(0.5))
            r.call.push(seconds(6))
            await r.session.settle()
            kept.append(try FileManager.default.contentsOfDirectory(atPath: r.config.sessionDir.path).sorted())
            r.clock.now += 6
            await r.session.stop()
        }
        #expect(kept == [["call.wav", "mic.wav"], ["call.wav"], ["call.wav", "mic.wav"], ["call.wav", "mic.wav"]])
        let yours = ["2026-07-31 18:22:30", "2026-07-31 18:22:32"].map { MeetingNote.Place(timestamp: $0, order: 0) }
        #expect(on.session.samples == [yours[0]: try axis(1), yours[1]: try axis(1)]) // the room's line isn't your voice
        #expect(off.session.samples.isEmpty && blocked.session.samples.isEmpty)
        #expect(short.session.samples == [yours[0]: try axis(1)]) // half a second of speech: your first line only
        // Detection hears only the lines from the microphone, one after another: all three, then the first of short.
        let lines = on.session.talk.sorted { $0.key.timestamp < $1.key.timestamp }.map { Int(($0.value * 16_000).rounded()) }
        #expect(speakers.heard.count == 2 && lines.count == 3)
        #expect(abs(speakers.heard[0].count - lines.reduce(0, +)) <= 3 && abs(speakers.heard[1].count - lines[0]) <= 1)
        #expect(!FileManager.default.fileExists(atPath: on.config.sessionDir.path))
    }

    /// The author spoke first 17 minutes into a call (2026-11-19): the limit counts your speech, not the meeting's time.
    @Test func yourFirstWordsLateInTheMeetingStillGetSamples() async throws {
        let speakers = MicSpeakers(try axis(1), try axis(2))
        let r = rig(speakers: { speakers.detect($0) }, change: { $0.rememberVoices = true; $0.micVoiceSeconds = 1 })
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.mic.push(seconds(3.5) + seconds(1, 0.5) + seconds(0.5))
        r.call.push(seconds(5))
        await r.session.settle()
        r.clock.now += 5
        await r.session.stop()
        #expect(r.session.samples == [MeetingNote.Place(timestamp: "2026-07-31 18:22:33", order: 0): try axis(1)])
    }

    /// Once your lines hold the speech your samples need, the rest of the microphone isn't kept (review of 2026-11-19).
    @Test func theMicrophoneIsKeptOnlyUntilYourSpeechIsEnough() async throws {
        let speakers = MicSpeakers(try axis(1), try axis(2))
        let r = rig(speakers: { speakers.detect($0) }, change: { $0.rememberVoices = true; $0.micVoiceSeconds = 0.5 })
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.mic.push(seconds(0.5) + seconds(1, 0.5) + seconds(1))
        r.call.push(seconds(2.5))
        await r.session.settle() // your first line is written: a second of speech
        r.mic.push(seconds(1, 0.5) + seconds(1))
        r.call.push(seconds(2))
        await r.session.settle()
        let kept = try WAV.read(r.config.sessionDir.appending(path: "mic.wav"))
        r.clock.now += 5
        await r.session.stop()
        #expect(kept.count == Int(2.5 * 16_000))
        #expect(r.session.samples == [MeetingNote.Place(timestamp: "2026-07-31 18:22:30", order: 0): try axis(1)])
    }

    /// The microphone arrives in blocks: one after you unmute crashed Shepit on 2026-11-19 (a range with its bounds
    /// reversed for a muted part that had ended before the block).
    @Test func theMicrophoneKeptForYourVoiceIsSilentWhileYouAreMutedOrDictating() async throws {
        let speakers = MicSpeakers(try axis(1), try axis(2))
        let r = rig(speakers: { speakers.detect($0) }, change: { $0.rememberVoices = true })
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.session.micMuted(true, at: 16_000)
        r.session.micMuted(false, at: 2 * 16_000)
        r.session.dictationStarted(at: 3 * 16_000)
        for _ in 0..<4 { r.mic.push(seconds(1, 0.5)) } // still dictating at the end
        r.call.push(seconds(4))
        await r.session.settle()
        let kept = try WAV.read(r.config.sessionDir.appending(path: "mic.wav")) // the header's sizes come at Stop
        r.clock.now += 4
        await r.session.stop()
        #expect(kept.count == 4 * 16_000)
        func second(_ s: Int) -> ArraySlice<Float> { kept[(s * 16_000)..<((s + 1) * 16_000)] }
        #expect(second(0).allSatisfy { abs($0 - 0.5) < 0.01 } && second(2).allSatisfy { abs($0 - 0.5) < 0.01 }) // kept as 16-bit
        #expect(second(1).allSatisfy { $0 == 0 } && second(3).allSatisfy { $0 == 0 })
        #expect(speakers.heard.allSatisfy { $0.allSatisfy { $0 == 0 || abs($0 - 0.5) < 0.01 } })
    }

    /// Known bugs design §4.2: the live labels stay, and the note's last line says why.
    @Test(arguments: [MeetingNote.Undetected.failed, .tooShort, .noModel])
    func nobodyToldApartIsSaidInTheNote(why: MeetingNote.Undetected) async throws {
        let r = switch why {
        case .failed: rig(speakers: { _ in throw MeetingError("model broke") }, change: { $0.rememberVoices = true })
        case .tooShort: rig(speakers: { _ in Diarization(turns: []) })
        default: rig(speakers: nil)
        }
        defer { try? FileManager.default.removeItem(at: r.root) }
        let failed = r.root.appending(path: "failed")
        var record: MeetingRecord?, kept: KeptCall.Found?, left = true
        r.session.onFinished = { [session = r.session, config = r.config] in
            record = $0
            kept = KeptCall.find(session.startedAt, in: failed, hours: 24, now: .now)
            left = FileManager.default.fileExists(atPath: config.sessionDir.path)
                || FileManager.default.fileExists(atPath: config.stateDir.appending(path: MeetingSession.activeMeetingFile).path)
        }
        try r.session.start()
        talk(r)
        await r.session.stop()
        #expect(r.note.contains("[Participants] 2026-07-31 18:22:31"))
        #expect(r.note.hasSuffix("їхній текст\n\(why.line)") && r.session.undetected == why)
        // The call's audio is kept with where its line is, and nothing else is left, the microphone's neither.
        #expect(!left && kept?.lines.map(\.place) == [.init(timestamp: "2026-07-31 18:22:31", order: 0)] && kept?.lines.first?.of == 1)
        #expect(kept?.lines.first.map { $0.offsets.overlaps(2..<3) } == true) // where the call speaks in `talk`
        #expect(try WAV.count(try #require(kept).audio) == 4 * 16_000)
        #expect(r.session.state == .done(speakers: nil) && record?.speakers == nil && record?.diarizationSeconds == nil)
    }

    @Test func noAudioIsKeptWhenTheSettingSaysSo() async throws {
        let r = rig(speakers: nil, keptCalls: false)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        talk(r)
        await r.session.stop()
        #expect(r.session.undetected == .noModel && !FileManager.default.fileExists(atPath: r.config.sessionDir.path))
        #expect(!FileManager.default.fileExists(atPath: r.root.appending(path: "failed").path))
    }

    /// A quit while the speakers are detected: nothing of the call stays, whichever stream was being heard, and what that
    /// detection still finds changes nothing.
    @Test(arguments: [false, true], [false, true]) func aQuitDuringSpeakerDetectionKeepsNoAudio(microphone: Bool, found: Bool) async throws {
        final class Quit: @unchecked Sendable { weak var session: MeetingSession?; var tries = 0 }
        let quit = Quit()
        let r = rig(speakers: { _ in
            quit.tries += 1
            if quit.tries == (!microphone ? 1 : found ? 2 : 3) { await MainActor.run { quit.session?.interrupt() } } // the call's tries first
            guard found else { throw MeetingError("model broke") }
            return Diarization(turns: [SpeakerTurn(speaker: "A", start: 0, end: 4)])
        }, change: { $0.rememberVoices = true })
        defer { try? FileManager.default.removeItem(at: r.root) }
        quit.session = r.session
        var finished = false
        r.session.onFinished = { _ in finished = true }
        try r.session.start()
        talk(r)
        await r.session.stop()
        #expect(!finished && r.session.state == .interrupted)
        #expect(!FileManager.default.fileExists(atPath: r.root.appending(path: "failed").path))
        #expect(!FileManager.default.fileExists(atPath: r.config.sessionDir.path))
        // The call's people were in the note already only when the quit came with the microphone's turn.
        #expect(r.note.contains("[Person 1]") == (microphone && found) && r.session.samples.isEmpty)
        #expect(r.session.undetected == (microphone && !found ? .failed : nil))
    }

    @Test func aCallWithoutALineHasNobodyToTellApart() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.mic.push(seconds(0.5) + seconds(1, 0.5) + seconds(2.5))
        r.call.push(seconds(4))
        await r.session.stop()
        #expect(r.session.undetected == nil && !r.note.contains("⚠"))
    }

    @Test func missingSpeakerModelStillStartsWithANotice() throws {
        var r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        let notices = collectNotices(&r)
        try r.session.start()
        #expect(notices() == ["Speakers won't be detected: download the speaker model in Settings → Engines and models"])
    }

    @Test func dictationAudioIsLeftOutOfTheTranscript() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.session.dictationStarted(at: 8_000)
        r.mic.push(seconds(0.5) + seconds(1, 0.5))
        r.session.dictationEnded(at: 24_000)
        r.mic.push(seconds(2))
        r.call.push(seconds(3.5))
        await r.session.stop()
        #expect(r.body.isEmpty)
    }

    @Test func anEntryWithoutLettersOrDigitsIsLeftOut() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.call.push(seconds(0.5) + seconds(1, 0.2) + seconds(1) + seconds(1, 0.3) + seconds(1))
        r.mic.push(seconds(4.5))
        await r.session.stop()
        #expect(r.body == "[Participants] 2026-07-31 18:22:32\nїхній текст\n")
    }

    /// Known bugs design §4.3: no entry, no words counted, and no language named for it.
    @Test func whatTheEngineInventsIsLeftOut() async throws {
        final class Said: @unchecked Sendable { var texts = [" Увага на екран!", "pull request, code review"] }
        let said = Said()
        let r = rig(transcribe: { _, _, _ in
            Transcript(text: said.texts.removeFirst(), segments: [], detectedLanguage: nil)
        }, speakers: nil, change: { $0.terms = ["pull request", "code review"]; $0.language = "en" })
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.session.language = "uk"
        r.mic.push(seconds(5))
        r.call.push(seconds(0.5) + seconds(1, 0.3) + seconds(1) + seconds(1, 0.3) + seconds(1.5))
        await r.session.stop()
        #expect(said.texts.isEmpty && r.body.isEmpty && r.session.wordCount == 0 && r.session.entries == 0)
        #expect(!r.note.contains("language:"))
    }

    @Test func onlyTheInventedSegmentOfAPhraseIsLeftOut() async throws {
        let r = rig(transcribe: { _, _, _ in
            Transcript(text: "", segments: [Segment(text: "Добре, дякую.", start: 0, end: 0.5), Segment(text: "Увага на екран!", start: 0.5, end: 1)],
                       detectedLanguage: nil)
        })
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.mic.push(seconds(3))
        r.call.push(seconds(0.5) + seconds(1, 0.3) + seconds(1.5))
        await r.session.stop()
        #expect(r.body == "[Person 1] 2026-07-31 18:22:30\nДобре, дякую.\n")
    }

    @Test func speechWhileMutedInTheCallAppIsLeftOut() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.session.micMuted(true, at: 0)
        r.mic.push(seconds(0.5) + seconds(1, 0.5))          // said while muted
        r.session.micMuted(true, at: 24_000)                 // repeated state: no change
        r.session.dictationStarted(at: 26_000)               // a dictation inside the muted time
        r.session.dictationEnded(at: 30_000)
        r.session.micMuted(false, at: 32_000)
        r.mic.push(seconds(0.5) + seconds(1, 0.5) + seconds(2))
        r.call.push(seconds(6))
        await r.session.stop()
        #expect(r.body == "[Ivan Batura] 2026-07-31 18:22:32\nмій текст\n")
    }

    @Test func samplesThatAreNotSoundBecomeSilenceAndTheStreamGoesOn() async throws {
        let r = rig(vad: { BreakableVAD() }, speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        var glitch = seconds(0.1) // as an audio glitch can bring
        glitch[100] = .nan
        glitch[700] = -.infinity
        glitch[1300] = 70_000
        r.call.push(seconds(1) + glitch + seconds(1) + seconds(1, 0.3) + seconds(1))
        r.mic.push(seconds(4.1))
        await r.session.stop()
        #expect(r.body == "[Participants] 2026-07-31 18:22:31\nїхній текст\n")
    }

    @Test func aFailedChunkLeavesAVisibleGap() async throws {
        var r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        var record: MeetingRecord?
        r.session.onFinished = { record = $0 }
        _ = collectNotices(&r)
        try r.session.start()
        r.call.push(seconds(1) + seconds(1, 0.7) + seconds(1))
        r.mic.push(seconds(3))
        await r.session.stop()
        #expect(r.body == "[Participants] 2026-07-31 18:22:30\n⚠ not recognised\n")
        #expect(record?.failedChunks == 1 && record?.app == nil)
        #expect(record?.wordsCall == 0)
    }

    @Test func whenOneCaptureDiesTheOtherContinues() async throws {
        var r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        let notices = collectNotices(&r)
        try r.session.start()
        r.clock.now += 1
        r.call.fail("call audio stopped: gone")
        await r.session.settle()
        r.mic.push(seconds(0.5) + seconds(1, 0.5) + seconds(1))
        await r.session.settle()
        #expect(r.body == "⚠ Call audio stopped recording at 18:22:31\n[Ivan Batura] 2026-07-31 18:22:30\nмій текст\n")
        #expect(notices().contains("call audio stopped: gone"))
        #expect(r.session.state != .done(speakers: nil))
    }

    @Test func whenBothCapturesDieTheSessionEnds() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.call.fail("x")
        r.mic.fail("y")
        await r.session.settle()
        for _ in 0..<20 where r.session.state != .done(speakers: nil) { await Task.yield() }
        await r.session.settle()
        #expect(r.session.state == .done(speakers: nil))
    }

    @Test func stopsAfterThirtyMinutesWithoutSpeechAndAfterFourHours() async throws {
        for (advance, expected, silence) in [(30.0 * 60, "no speech for 30 minutes", 30.0 * 60), (4.0 * 3600, "after 4 hours", 5.0 * 3600)] {
            var r = rig(speakers: nil, change: { $0.maxSilence = silence })
            defer { try? FileManager.default.removeItem(at: r.root) }
            let notices = collectNotices(&r)
            try r.session.start()
            r.clock.now += advance - 1
            r.session.tick()
            #expect(notices().count == 1) // only the start notice
            r.clock.now += 1
            r.session.tick()
            for _ in 0..<50 where r.session.state != .done(speakers: nil) { await Task.yield() }
            #expect(notices().contains { $0.contains(expected) }, "\(notices())")
            #expect(r.session.state == .done(speakers: nil))
        }
    }

    @Test func silentCallWithASpeakingMicGivesOneNotice() async throws {
        var r = rig(speakers: nil, change: { $0.silentCallAfter = 1 })
        defer { try? FileManager.default.removeItem(at: r.root) }
        let notices = collectNotices(&r)
        try r.session.start()
        r.call.push(seconds(4))
        r.mic.push(seconds(0.2) + seconds(1.5, 0.5) + seconds(1))
        await r.session.settle()
        r.session.tick()
        r.session.tick()
        #expect(notices().filter { $0.hasPrefix("Call audio may not be recorded") }.count == 1)
    }

    @Test func aCallWithSoundGivesNoSilentCallNotice() async throws {
        var r = rig(speakers: nil, change: { $0.silentCallAfter = 1 })
        defer { try? FileManager.default.removeItem(at: r.root) }
        let notices = collectNotices(&r)
        try r.session.start()
        r.call.push(seconds(4) + [0.01])
        r.mic.push(seconds(0.2) + seconds(1.5, 0.5) + seconds(1))
        await r.session.settle()
        r.session.tick()
        #expect(!notices().contains { $0.hasPrefix("Call audio may not be recorded") })
    }

    @Test func interruptMarksTheNoteAndDeletesTheAudio() async throws {
        let r = rig()
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        talk(r)
        await r.session.settle()
        r.clock.now += 65
        r.session.interrupt()
        #expect(r.body.hasSuffix("⚠ Recording interrupted at 18:23:35\n"))
        #expect(r.mic.stopped && r.call.stopped)
        #expect(!FileManager.default.fileExists(atPath: r.config.sessionDir.path))
        #expect(!FileManager.default.fileExists(atPath: r.config.stateDir.appending(path: MeetingSession.activeMeetingFile).path))
        #expect(r.session.state == .interrupted)
    }

    @Test func recoveryAfterACrashMarksTheNoteAndDeletesLeftoverAudio() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let state = root.appending(path: "state"), sessions = root.appending(path: "tmp"), note = root.appending(path: "n.md")
        for dir in [state, sessions.appending(path: "meeting-old"), sessions.appending(path: "other")] {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        try Data("---\n---\n[A] t\nx\n".utf8).write(to: note)
        try Data((note.path + "\n").utf8).write(to: state.appending(path: MeetingSession.activeMeetingFile))
        try Data("/old.md\n".utf8).write(to: state.appending(path: "last-meeting")) // left by an earlier version
        let at = calendar.date(from: DateComponents(year: 2026, month: 7, day: 31, hour: 9, minute: 1, second: 2))!
        #expect(MeetingSession.recover(stateDir: state, sessionsRoot: sessions, now: at, calendar: calendar) == note)
        #expect(try String(contentsOf: note, encoding: .utf8) == "---\n---\n[A] t\nx\n⚠ Recording interrupted at 09:01:02\n")
        #expect(try FileManager.default.contentsOfDirectory(atPath: sessions.path) == ["other"])
        #expect(!FileManager.default.fileExists(atPath: state.appending(path: MeetingSession.activeMeetingFile).path))
        #expect(!FileManager.default.fileExists(atPath: state.appending(path: "last-meeting").path))
        #expect(MeetingSession.recover(stateDir: state, sessionsRoot: sessions, now: at, calendar: calendar) == nil)
    }

    @Test func aMicThatCannotStartLeavesNoNoteAndNoStateFiles() throws {
        let r = rig()
        defer { try? FileManager.default.removeItem(at: r.root) }
        r.mic.startError = MeetingError("no microphone access")
        #expect(throws: MeetingError("no microphone access")) { try r.session.start() }
        #expect(!r.call.started)
        #expect(!FileManager.default.fileExists(atPath: r.config.noteFile.path))
        #expect(!FileManager.default.fileExists(atPath: r.config.stateDir.appending(path: MeetingSession.activeMeetingFile).path))
    }

    @Test func entriesWaitFromTheStartUntilTheOtherStreamHasAudio() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.mic.push(seconds(0.5) + seconds(1, 0.5) + seconds(1)) // the call has delivered nothing yet
        await r.session.settle()
        #expect(r.body.isEmpty)
        r.call.push(seconds(3))
        await r.session.settle()
        #expect(r.body == "[Ivan Batura] 2026-07-31 18:22:30\nмій текст\n")
    }

    @Test func aStreamThatGoesQuietWithoutAnErrorStopsHoldingTheOtherBack() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.mic.push(seconds(0.5) + seconds(1, 0.5) + seconds(1))
        await r.session.settle()
        r.clock.now += 10
        r.session.tick()
        #expect(r.body.isEmpty)
        r.clock.now += 2
        r.session.tick()
        #expect(r.body == "[Ivan Batura] 2026-07-31 18:22:30\nмій текст\n")
    }

    @Test func stopRightAfterBothCapturesDieLosesNothing() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.mic.push(seconds(0.5) + seconds(1, 0.5)) // phrase still open
        r.call.push(seconds(1.5))
        r.call.fail("x")
        r.mic.fail("y")
        await r.session.stop()
        await r.session.settle()
        #expect(r.body.contains("[Ivan Batura] 2026-07-31 18:22:30\nмій текст\n"))
        #expect(r.session.state == .done(speakers: nil))
    }

    @Test func interruptWritesHeldEntriesBeforeTheMarkerAndNothingAfter() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.call.push(seconds(0.2) + seconds(3, 0.3)) // the call's phrase is still open
        r.mic.push(seconds(1) + seconds(1, 0.5) + seconds(1))
        await r.session.settle()
        #expect(r.body.isEmpty)
        r.session.interrupt()
        await r.session.stop()
        await r.session.settle()
        #expect(r.body == "[Ivan Batura] 2026-07-31 18:22:30\nмій текст\n⚠ Recording interrupted at 18:22:30\n")
        #expect(r.session.state == .interrupted)
    }

    @Test func receiveFillsGapsAndDropsOverlaps() async throws {
        let r = rig(speakers: nil)
        defer { try? FileManager.default.removeItem(at: r.root) }
        try r.session.start()
        r.call.push(seconds(3))
        await r.session.settle()
        let wav = r.config.sessionDir.appending(path: "call.wav")
        func size() throws -> Int { try FileManager.default.attributesOfItem(atPath: wav.path)[.size] as! Int }
        #expect(try size() == 44 + 3 * 32_000)
        r.call.push([]) // nothing
        await r.session.settle()
        #expect(try size() == 44 + 3 * 32_000)
    }
}

// Window shell design §5, §7: the menu, Home and the meeting hotkey decide Start/Stop alike.
struct MeetingControlTests {
    @Test func startOrStopFollowsTheState() {
        #expect(MeetingControl(.recording(elapsed: 1, waiting: 0), missing: "download the model") == .stop)
        #expect(MeetingControl(.finishing(left: 1), missing: nil) == .busy)
        #expect(MeetingControl(.detectingSpeakers, missing: nil) == .busy)
        #expect(MeetingControl(.idle, missing: nil) == .start)
        #expect(MeetingControl(.done(speakers: 2), missing: "download the model") == .blocked("download the model"))
    }

    @Test func activeWhileRecordingOrWriting() {
        let states: [MeetingState] = [.idle, .recording(elapsed: 1, waiting: 0), .finishing(left: 1), .detectingSpeakers, .done(speakers: nil), .interrupted]
        #expect(states.map(\.isActive) == [false, true, true, true, false, false])
    }
}
