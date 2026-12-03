import Foundation
import Testing
@testable import ShepitCore

// Import names design §4: the speakers of a Teams or Zoom .vtt, and of a Meet Caption Saver .txt. Made-up files.
struct SpeakerTranscriptTests {
    private typealias Cue = SpeakerTranscript.Cue

    @Test func teamsGivesTheVoiceTagsName() throws {
        let file = """
            WEBVTT

            0f7c1e2a-1111-4c2d-9e8f-0123456789ab/12-0
            00:00:06.059 --> 00:00:08.859
            <v Olena K.>Good morning, everyone.</v>

            0f7c1e2a-1111-4c2d-9e8f-0123456789ab/13-0
            00:01:02.000 --> 01:00:05.500
            <v Marko D. (Guest)>First line,
            and the second: still Marko.</v>

            0f7c1e2a-1111-4c2d-9e8f-0123456789ab/14-0
            00:02:00.000 --> 00:02:01.000
            <v  Olena K. >no closing tag

            00:03:00.000 --> 00:03:01.000
            <v.loud.slow Marko D.>A voice with classes.</v>
            """
        #expect(try SpeakerTranscript.cues(file) == [
            Cue(start: 6.059, end: 8.859, speaker: "Olena K."),
            Cue(start: 62, end: 3605.5, speaker: "Marko D. (Guest)"),
            Cue(start: 120, end: 121, speaker: "Olena K."),
            Cue(start: 180, end: 181, speaker: "Marko D."),
        ])
    }

    @Test func zoomGivesWhatComesBeforeTheFirstColon() throws {
        let file = """
            WEBVTT

            1
            00:00:54.450 --> 00:00:55.980
            Olena K.: Right, let's start: the plan.

            2
            00:00:56.000 --> 00:00:58.000
            Marko D.: Yes.

            3
            00:00:58.000 --> 00:00:59.000
            no name here
            """
        #expect(try SpeakerTranscript.cues(file) == [
            Cue(start: 54.45, end: 55.98, speaker: "Olena K."),
            Cue(start: 56, end: 58, speaker: "Marko D."),
        ])
    }

    @Test func aBOMCRLFShortTimesSettingsAndNotesAreRead() throws {
        let file = "\u{FEFF}WEBVTT - made by a meeting app\r\n\r\nNOTE a comment\r\nover two lines\r\n\r\n"
            + "12:04.320 --> 12:07.950 align:start position:0%\r\n<v Olena K.>Hello</v>\r\n"
        #expect(try SpeakerTranscript.cues(file) == [Cue(start: 724.32, end: 727.95, speaker: "Olena K.")])
    }

    @Test func aFileOfNeitherLayoutOrWithNoSpeakersIsRefused() {
        #expect(throws: SpeakerTranscript.Problem.notATranscript) { try SpeakerTranscript.cues("") }
        #expect(throws: SpeakerTranscript.Problem.notATranscript) { try SpeakerTranscript.cues("1\n00:00:01.000 --> 00:00:02.000\nOlena: Hi\n") }
        #expect(throws: SpeakerTranscript.Problem.notATranscript) { try SpeakerTranscript.cues("[10:00:00] Olena K.: hi\nhello\nworld\n") }
        #expect(throws: SpeakerTranscript.Problem.noSpeakers) { try SpeakerTranscript.cues("WEBVTT\n\n00:00:01.000 --> 00:00:02.000\nHello\n") }
        #expect(SpeakerTranscript.Problem.noSpeakers.localizedDescription == "This transcript has no speaker names.")
        #expect(SpeakerTranscript.Problem.notATranscript.localizedDescription
                == "Shepit reads the .vtt that Teams and Zoom save and the .txt that Meet Caption Saver saves; this file is neither.")
    }

    // Meet import names design §4: the .txt Meet Caption Saver saves, a time of day on every line.
    @Test func meetLinesGiveCuesFromTheFirstLineLastingHalfASecondAWord() throws {
        let file = "\u{FEFF}[9:05:00] Olena K.: one two three\r\n\r\nMeet Caption Saver\r\n"
            + "[9:05:31] Marko D. (Guest): the plan: first [draft]\r\n[9:05:40] no colon here\r\n"
            + "[25:00:00] Olena K.: out of range\r\n[9:05:41]   Olena K.  : \r\n"
        #expect(try SpeakerTranscript.cues(file) == [
            Cue(start: 0, end: 1.5, speaker: "Olena K."),
            Cue(start: 31, end: 33, speaker: "Marko D. (Guest)"),
            Cue(start: 41, end: 41.5, speaker: "Olena K."), // no words: half a second
        ])
    }

    /// A file larger than any transcript, picked by mistake, is refused without reading past the limit; so is one that
    /// isn't UTF-8 text.
    @Test func aFileOver10MBOrNotUTF8IsRefused() throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "big-\(UUID().uuidString).txt")
        defer { try? FileManager.default.removeItem(at: file) }
        try Data("[10:00:00] Olena K.: hi\n".utf8).write(to: file)
        #expect(try SpeakerTranscript.cues(contentsOf: file) == [Cue(start: 0, end: 0.5, speaker: "Olena K.")])
        let handle = try FileHandle(forWritingTo: file)
        try handle.truncate(atOffset: UInt64(SpeakerTranscript.maxFileBytes) + 1) // sparse: no disk used
        try handle.close()
        #expect(throws: SpeakerTranscript.Problem.notATranscript) { try SpeakerTranscript.cues(contentsOf: file) }
        try Data([0x5B, 0xFF, 0xFE, 0x0A]).write(to: file)
        #expect(throws: SpeakerTranscript.Problem.notATranscript) { try SpeakerTranscript.cues(contentsOf: file) }
    }

    @Test func meetTimesPastMidnightGoOnFromTheFirstCue() throws {
        // A day added at each midnight, kept for the lines after it; a time a little earlier is just earlier.
        let file = "Meet Caption Saver\n[23:59:50] Olena K.: a\n[00:00:10] Marko D.: b\n[00:00:40] Olena K.: c\n"
            + "[23:59:55] Marko D.: d\n[00:00:05] Olena K.: e\n"
        #expect(try SpeakerTranscript.cues(file).map(\.start) == [0, 20, 50, 86_405, 86_415])
        #expect(try SpeakerTranscript.cues("[10:00:05] Olena K.: x\n[10:00:04] Marko D.: y\n").map(\.start) == [0, -1])
    }

    /// Zoom's captions file has no names, but a few lines of text have a colon.
    @Test func colonsInAFewCaptionsAreNotSpeakers() {
        let captions = (0..<10).map { "00:00:0\($0).000 --> 00:00:0\($0).900\nJust words, line \($0)." }
        let file = "WEBVTT\n\n" + (captions + ["00:00:10.000 --> 00:00:11.000\nThe thing is: it works."]).joined(separator: "\n\n")
        #expect(throws: SpeakerTranscript.Problem.noSpeakers) { try SpeakerTranscript.cues(file) }
    }
}
