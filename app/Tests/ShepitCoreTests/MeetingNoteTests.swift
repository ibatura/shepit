import Foundation
import Testing
@testable import ShepitCore

// Spec §5.4 "Content", §5.7 Copy, §5.10, §6.
struct MeetingNoteTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Kyiv")!
        return calendar
    }()

    private func at(_ h: Int, _ m: Int, _ s: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 7, day: 31, hour: h, minute: m, second: s))!
    }

    @Test func frontMatterWithTitleAndApp() {
        #expect(MeetingNote.frontMatter(start: at(14, 30, 5), title: "Weekly sync", app: "Teams", calendar: calendar) == """
        ---
        date: 2026-07-31
        time: "14:30"
        title: "Weekly sync"
        app: Teams
        tags: [transcript]
        ---

        """)
    }

    @Test func aTitleWithALineBreakStaysOnItsLine() {
        let front = MeetingNote.frontMatter(start: at(14, 30, 5), title: "Weekly\ntags: [x]", app: "Slack", calendar: calendar)
        #expect(front.contains(#"title: "Weekly tags: [x]""#))
        #expect(MeetingNote.parse(front, calendar: calendar).title == "Weekly tags: [x]")
    }

    @Test func frontMatterWithALanguageAfterTheApp() {
        let front = MeetingNote.frontMatter(start: at(9, 5, 0), title: nil, app: "Teams", language: "en", calendar: calendar)
        #expect(front == """
        ---
        date: 2026-07-31
        time: "09:05"
        app: Teams
        language: English
        tags: [transcript]
        ---

        """)
        #expect(MeetingNote.parse(front + "[Me] 2026-07-31 09:05:10\nhi\n", calendar: calendar).language == "English")
        #expect(MeetingNote.parse(MeetingNote.frontMatter(start: at(9, 5, 0), title: nil, app: "Teams", calendar: calendar), calendar: calendar).language == nil)
    }

    @Test func frontMatterWithoutTitleAndApp() {
        #expect(MeetingNote.frontMatter(start: at(9, 5, 0), title: nil, app: "", calendar: calendar) == """
        ---
        date: 2026-07-31
        time: "09:05"
        tags: [transcript]
        ---

        """)
    }

    @Test func titleQuotesAndBackslashesAreEscaped() {
        #expect(MeetingNote.frontMatter(start: at(9, 5, 0), title: #"Q4 "plan" \ review"#, app: nil, calendar: calendar)
            .contains(#"title: "Q4 \"plan\" \\ review""#))
    }

    @Test func entryMatchesTheUsersSample() {
        let text = MeetingNote.entry(label: "Ivan Kan", at: at(18, 22, 37), text: "all 40 years history of public data", calendar: calendar)
            + MeetingNote.entry(label: "Olha Barbara", at: at(18, 22, 45), text: "One. What's the urgency in Friday evening?", calendar: calendar)
        #expect(text == """
        [Ivan Kan] 2026-07-31 18:22:37
        all 40 years history of public data
        [Olha Barbara] 2026-07-31 18:22:45
        One. What's the urgency in Friday evening?

        """)
    }

    @Test func entryTextIsOneLine() {
        #expect(MeetingNote.entry(label: "A", at: at(1, 2, 3), text: "  перший\nрядок \t і   другий ", calendar: calendar)
            == "[A] 2026-07-31 01:02:03\nперший рядок і другий\n")
    }

    // The time on each line (transcript format design §4)

    @Test(arguments: MeetingNote.LineTime.allCases)
    func eachLineTimeWritesItsHeaderAndReadsItBack(_ lineTime: MeetingNote.LineTime) {
        let text = MeetingNote.entry(label: "Me", at: at(14, 30, 5), sinceStart: 12.9, text: "hi", lineTime: lineTime, calendar: calendar)
        let (header, key, shown) = switch lineTime {
        case .clock: ("[Me] 2026-07-31 14:30:05", "2026-07-31 14:30:05", "14:30:05")
        case .both: ("[Me] 2026-07-31 14:30:05 · 00:00:12", "2026-07-31 14:30:05", "14:30:05 · 00:00:12")
        case .start: ("[Me] 00:00:12", "00:00:12", "00:00:12")
        }
        #expect(text == header + "\nhi\n")
        #expect(MeetingNote.parse(text, calendar: calendar).entries == [.init(label: "Me", timestamp: key, text: "hi", line: 0, shown: shown)])
    }

    @Test func theTimeFromTheStartIsInWholeSecondsRoundedDown() {
        func header(_ seconds: TimeInterval) -> String {
            MeetingNote.entry(label: "Me", at: at(14, 30, 5), sinceStart: seconds, text: "hi", lineTime: .start, calendar: calendar)
        }
        #expect(header(0) == "[Me] 00:00:00\nhi\n")
        #expect(header(3725.99) == "[Me] 01:02:05\nhi\n")
        #expect(header(-0.001) == "[Me] 00:00:00\nhi\n")
    }

    @Test func aLabelIsWrittenOnOneLine() {
        #expect(MeetingNote.entry(label: "Ivan\n Batura", at: at(14, 30, 5), text: "hi", calendar: calendar)
                == "[Ivan Batura] 2026-07-31 14:30:05\nhi\n")
    }

    @Test func onlyTheThreeShapesAreHeaders() {
        let note = "[Me] 2026-07-31 14:30:05\nhi\n[Me] 2026-07-31 14:30:05 · 0:00:12\n[Me] 00:00:12 extra\n[Me] 14:30\n\\[Me] 00:00:12\n"
        #expect(MeetingNote.parse(note, calendar: calendar).entries.map(\.text)
                == ["hi\n[Me] 2026-07-31 14:30:05 · 0:00:12\n[Me] 00:00:12 extra\n[Me] 14:30\n[Me] 00:00:12"])
        // Text that would read as a header is escaped when it is written.
        let entry = MeetingNote.entry(label: "Me", at: at(14, 30, 5), text: "[Me] 00:00:12", calendar: calendar)
        #expect(MeetingNote.parse(entry, calendar: calendar).entries.map(\.text) == ["[Me] 00:00:12"])
    }

    @Test func aNoteMayMixTheShapesAndALabelMayHoldABracket() {
        let note = "[A] B] 2026-07-31 14:30:05\none\n[Me] 2026-07-31 14:30:09 · 00:00:13\ntwo\n00:00:20\n[Me] 00:00:21\nthree\n"
        #expect(MeetingNote.parse(note, calendar: calendar).entries == [
            .init(label: "A] B", timestamp: "2026-07-31 14:30:05", text: "one", line: 0),
            .init(label: "Me", timestamp: "2026-07-31 14:30:09", text: "two\n00:00:20", line: 2, shown: "14:30:09 · 00:00:13"),
            .init(label: "Me", timestamp: "00:00:21", text: "three", line: 5),
        ])
        #expect(Speakers.setLabels(note, [0: "Olena"]).hasPrefix("[Olena] 2026-07-31 14:30:05\n"))
    }

    @Test func aKeysDateIsItsClockOrTheStartPlusItsSeconds() {
        let start = at(14, 30, 0)
        #expect(MeetingNote.date(key: "2026-07-31 14:30:05", start: start, calendar: calendar) == at(14, 30, 5))
        #expect(MeetingNote.date(key: "2026-07-31 14:30:05", start: nil, calendar: calendar) == at(14, 30, 5))
        #expect(MeetingNote.date(key: "00:01:02", start: start, calendar: calendar) == at(14, 31, 2))
        #expect(MeetingNote.date(key: "00:01:02", start: nil, calendar: calendar) == nil)
        #expect(MeetingNote.date(key: "soon", start: start, calendar: calendar) == nil)
    }

    @Test func markdownMarkersAtTheStartAreEscaped() {
        func body(_ text: String) -> String {
            MeetingNote.entry(label: "A", at: at(1, 2, 3), text: text, calendar: calendar).split(separator: "\n")[1].description
        }
        #expect(body("# заголовок") == ##"\# заголовок"##)
        #expect(body("- пункт") == #"\- пункт"#)
        #expect(body("> цитата") == #"\> цитата"#)
        #expect(body("[Person 1] 2026-07-31 01:02:03") == #"\[Person 1] 2026-07-31 01:02:03"#)
        #expect(body("1. перше") == #"1\. перше"#)
        #expect(body("2026 рік") == "2026 рік")
        #expect(body("звичайний текст") == "звичайний текст")
    }

    @Test(arguments: MeetingNote.Undetected.allCases) func whyNobodyWasToldApartReadsBack(why: MeetingNote.Undetected) throws {
        let note = "---\ndate: 2026-07-31\n---\n" + MeetingNote.entry(label: "Participants", at: Date(), text: "hi") + why.line
        let last = try #require(MeetingNote.parse(note).entries.last)
        #expect(last.label == nil && MeetingNote.Undetected(line: last.text) == why && !why.text.isEmpty)
        #expect(MeetingNote.Undetected(line: "⚠ Recording interrupted at 10:00:00") == nil)
    }

    @Test func noticeLines() {
        #expect(MeetingNote.interruptedLine(at: at(15, 4, 9), calendar: calendar) == "⚠ Recording interrupted at 15:04:09\n")
        #expect(MeetingNote.stoppedLine(.mine, at: at(15, 4, 9), calendar: calendar) == "⚠ The microphone stopped recording at 15:04:09\n")
        #expect(MeetingNote.stoppedLine(.call, at: at(15, 4, 9), calendar: calendar) == "⚠ Call audio stopped recording at 15:04:09\n")
    }

    // Writer

    private func tempFile(_ relative: String) -> (URL, URL) {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        return (dir.appending(path: relative), dir)
    }

    private func read(_ file: URL) throws -> String { try String(contentsOf: file, encoding: .utf8) }

    @Test func createMakesFoldersAndWritesFrontMatter() throws {
        let (file, dir) = tempFile("2026/07/note.md")
        defer { try? FileManager.default.removeItem(at: dir) }
        let writer = NoteWriter(file: file, frontMatter: "---\nx\n---\n")
        try writer.create()
        try writer.append("[A] t\nодин\n")
        try writer.append("[B] t\nдва\n")
        #expect(try read(file) == "---\nx\n---\n[A] t\nодин\n[B] t\nдва\n")
    }

    @Test func appendRecreatesADeletedNote() throws {
        let (file, dir) = tempFile("note.md")
        defer { try? FileManager.default.removeItem(at: dir) }
        let writer = NoteWriter(file: file, frontMatter: "---\nx\n---\n")
        try writer.create()
        try writer.append("[A] t\nодин\n")
        try FileManager.default.removeItem(at: dir)
        try writer.append("[B] t\nдва\n")
        #expect(try read(file) == "---\nx\n---\n[B] t\nдва\n")
    }

    @Test func appendAddsAMissingNewlineAfterTheUsersEdit() throws {
        let (file, dir) = tempFile("note.md")
        defer { try? FileManager.default.removeItem(at: dir) }
        let writer = NoteWriter(file: file, frontMatter: "---\nx\n---\n")
        try writer.create()
        try writer.append("[A] t\nодин\n")
        let handle = try FileHandle(forWritingTo: file)
        handle.seekToEndOfFile()
        handle.write(Data("моя примітка".utf8))
        try handle.close()
        try writer.append("[B] t\nдва\n")
        #expect(try read(file) == "---\nx\n---\n[A] t\nодин\nмоя примітка\n[B] t\nдва\n")
    }

    /// Known bugs design §4.5: an empty transcript leaves no folder of its own behind.
    @Test func aRemovedNoteTakesOnlyTheFoldersMadeForIt() throws {
        let (file, dir) = tempFile("there/2026/07/note.md")
        defer { try? FileManager.default.removeItem(at: dir) }
        let there = dir.appending(path: "there")
        try FileManager.default.createDirectory(at: there, withIntermediateDirectories: true)
        let writer = NoteWriter(file: file, frontMatter: "")
        try writer.create()
        writer.remove()
        #expect(try FileManager.default.contentsOfDirectory(atPath: there.path).isEmpty)
        try writer.create()
        let other = dir.appending(path: "there/2026/other.md")
        try Data().write(to: other)
        writer.remove()
        #expect(try FileManager.default.contentsOfDirectory(atPath: there.appending(path: "2026").path) == ["other.md"])
    }

    @Test func createFailsWhenTheFolderCannotBeMade() throws {
        let (blocker, dir) = tempFile("file")
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data().write(to: blocker)
        #expect(throws: (any Error).self) { try NoteWriter(file: blocker.appending(path: "note.md"), frontMatter: "").create() }
    }

    // Reading a note and changing its title (Meetings design §4, §6, §8)

    private let written = """
    ---
    date: 2026-07-31
    time: "14:30"
    title: "Say \\"hi\\" \\\\ bye"
    app: Teams
    tags: [transcript]
    ---
    [Ivan Batura] 2026-07-31 14:30:05
    \\# not a heading
    [Person 1] 2026-07-31 14:30:09
    ⚠ не вдалося розпізнати
    ⚠ Мікрофон перестав записувати о 14:31:00
    [Person 2] 2026-07-31 14:31:02
    1\\. first
    second line added in Obsidian

    """

    @Test(arguments: ["⚠ not recognised", "⚠ не вдалося розпізнати"])
    func parseReadsFrontMatterAndEntries(failed: String) {
        let note = MeetingNote.parse(written.replacingOccurrences(of: "⚠ не вдалося розпізнати", with: failed), calendar: calendar)
        #expect(note.start == calendar.date(from: DateComponents(year: 2026, month: 7, day: 31, hour: 14, minute: 30)))
        #expect(note.title == #"Say "hi" \ bye"#)
        #expect(note.app == "Teams")
        #expect(note.entries == [
            .init(label: "Ivan Batura", timestamp: "2026-07-31 14:30:05", text: "# not a heading", line: 7),
            .init(label: "Person 1", timestamp: "2026-07-31 14:30:09", text: failed, line: 9),
            .init(label: nil, timestamp: "", text: "⚠ Мікрофон перестав записувати о 14:31:00", line: 11),
            .init(label: "Person 2", timestamp: "2026-07-31 14:31:02", text: "1. first\nsecond line added in Obsidian", line: 12),
        ])
    }

    @Test func aWarningUnderAnEmptiedEntryIsALineOfItsOwn() {
        let note = MeetingNote.parse("[Me] 2026-07-31 14:30:05\n⚠ Запис перервано о 14:31:00\n", calendar: calendar)
        #expect(note.entries.map(\.label) == ["Me", nil])
    }

    @Test func parseWithoutFrontMatterOrHeaders() {
        let bare = MeetingNote.parse("[Me] 2026-07-31 14:30:05\nhello\n", calendar: calendar)
        #expect(bare.start == nil && bare.title == nil && bare.app == nil)
        #expect(bare.entries.map(\.line) == [0])
        #expect(MeetingNote.parse("---\ndate: 2026-07-31\n---\nJust text\n", calendar: calendar).entries.isEmpty)
    }

    @Test func parseReadsPlainAndSingleQuotedValuesAndCRLF() {
        let note = MeetingNote.parse("---\r\ndate: 2026-07-31\r\ntime: 09:05\r\ntitle: 'It''s on'\r\n---\r\n[Me] 2026-07-31 09:05:01\r\nhi\r\n", calendar: calendar)
        #expect(note.start == calendar.date(from: DateComponents(year: 2026, month: 7, day: 31, hour: 9, minute: 5)))
        #expect(note.title == "It's on")
        #expect(note.entries == [.init(label: "Me", timestamp: "2026-07-31 09:05:01", text: "hi", line: 5)])
    }

    /// Known bugs design §4.5: what other tools write where Shepit writes one quoted line.
    @Test(arguments: [
        ("title: >-\n  Sprint\n  planning", "Sprint planning"), ("title: |\n  Sprint planning", "Sprint planning"),
        ("title: Sprint\n  planning", "Sprint planning"), ("title: \"Sprint\n  planning\"", "Sprint planning"),
        ("title: \"Sprint plan\\\n  ning\"", "Sprint planning"), ("title: 'Sprint\n\n  planning'", "Sprint planning"),
        (#"title: "Sprint\nplanning\tA\x41 \u0404 \U0001F600 \\ \"x\"""#, "Sprint planning AA Є 😀 \\ \"x\""),
        ("title: # 5", "# 5"), ("title: a: b", "a: b"), (#"title: "\u04""#, "u04"),
    ]) func aTitleWrittenByAnotherToolIsRead(line: String, title: String) {
        for mark in ["", "\u{FEFF}"] {
            let note = "\(mark)---\ndate: 2026-07-31\ntime: \"14:30\"\n\(line)\napp: Teams\ntags:\n- transcript\n- work\n---\n[Me] 2026-07-31 14:30:05\nhi\n"
            let parsed = MeetingNote.parse(note, calendar: calendar)
            #expect(parsed.title == title && parsed.app == "Teams" && parsed.start == at(14, 30, 0) && parsed.entries.count == 1)
            // A rename takes every line of it, and nothing else; a removed name too.
            let renamed = note.replacingOccurrences(of: line, with: "title: \"New\"")
            #expect(MeetingNote.settingTitle(note, "New") == renamed)
            #expect(MeetingNote.settingTitle(note, nil) == note.replacingOccurrences(of: line + "\n", with: ""))
            let crlf = { (text: String) in text.replacingOccurrences(of: "\n", with: "\r\n") }
            #expect(MeetingNote.settingTitle(crlf(note), "New") == crlf(renamed))
        }
    }

    @Test func commentsAndEmptyLinesInTheFrontMatterAreNoFieldsOwn() {
        let note = "---\ndate: 2026-07-31\n# when\ntime: \"14:30\"\ntitle: >-\n  Sprint\n  planning\n# mine\n\napp: Teams\n\n---\n[Me] 2026-07-31 14:30:05\nhi\n"
        let parsed = MeetingNote.parse(note, calendar: calendar)
        #expect(parsed.title == "Sprint planning" && parsed.app == "Teams" && parsed.start == at(14, 30, 0))
        #expect(MeetingNote.settingTitle(note, "New") == note.replacingOccurrences(of: "title: >-\n  Sprint\n  planning", with: "title: \"New\""))
        #expect(MeetingNote.settingTitle(note, nil) == note.replacingOccurrences(of: "title: >-\n  Sprint\n  planning\n", with: ""))
    }

    @Test func timestampsReadBackAsDates() {
        #expect(MeetingNote.date("2026-07-31 14:30:05", calendar: calendar) == at(14, 30, 5))
        #expect(MeetingNote.date("2026-07-31 25:30:05", calendar: calendar) == nil)
    }

    @Test func settingTheTitleReplacesAddsOrRemovesOnlyThatLine() {
        let body = "[Me] 2026-07-31 14:30:05\ntitle: not front matter\n"
        let withTitle = "---\ndate: 2026-07-31\ntime: \"14:30\"\ntitle: \"Old\"\ntags: [transcript]\n---\n" + body
        let without = "---\ndate: 2026-07-31\ntime: \"14:30\"\ntags: [transcript]\n---\n" + body
        #expect(MeetingNote.settingTitle(withTitle, "New \"one\"") == withTitle.replacingOccurrences(of: #""Old""#, with: #""New \"one\"""#))
        #expect(MeetingNote.settingTitle(without, "New") == withTitle.replacingOccurrences(of: "Old", with: "New"))
        #expect(MeetingNote.settingTitle(withTitle, nil) == without)
        #expect(MeetingNote.settingTitle(withTitle, "  ") == without)
        #expect(MeetingNote.settingTitle(without, nil) == without)
        #expect(MeetingNote.settingTitle(body, "New") == body)
        let crlf = without.replacingOccurrences(of: "\n", with: "\r\n")
        #expect(MeetingNote.settingTitle(crlf, "Two\nlines") == withTitle.replacingOccurrences(of: "Old", with: "Two lines").replacingOccurrences(of: "\n", with: "\r\n"))
    }

    /// Meeting languages spec §7, round 6: names, an arrow, and each change's clock time.
    @Test func settingTheLanguageReplacesItOrAddsItBeforeTheTags() {
        let body = "[Me] 2026-07-31 14:30:05\nlanguage: not front matter\n"
        let without = "---\ndate: 2026-07-31\ntime: \"14:30\"\napp: Teams\ntags: [transcript]\n---\n" + body
        let line = "Auto-detect → English (14:42) → Ukrainian (15:01)"
        let with = without.replacingOccurrences(of: "app: Teams\n", with: "app: Teams\nlanguage: \(line)\n")
        let used = [("auto", at(14, 30, 5)), ("en", at(14, 42, 10)), ("uk", at(15, 1, 0))]
        #expect(MeetingNote.settingLanguage(without, used, calendar: calendar) == with)
        #expect(MeetingNote.settingLanguage(with.replacingOccurrences(of: line, with: "English"), used, calendar: calendar) == with)
        #expect(MeetingNote.settingLanguage(body, used, calendar: calendar) == body)
        let crlf = { (note: String) in note.replacingOccurrences(of: "\n", with: "\r\n") }
        #expect(MeetingNote.settingLanguage(crlf(without), used, calendar: calendar) == crlf(with))
        #expect(MeetingNote.parse(with, calendar: calendar).language == line)
        #expect(MeetingNote.settingLanguage(without, [("uk", at(14, 31, 0))], calendar: calendar).contains("language: Ukrainian\n"))
    }

    /// Code review, 2026-12-18: a language added to Settings only would reach the note as its bare code (`language: de`).
    @Test func everyLanguageHasItsNameInNotes() {
        #expect(Set(MeetingNote.languageNames.keys) == Set(Settings.languages.map(\.value)))
    }

}

struct MeetingFillerTests {
    @Test func entriesMadeOnlyOfSoundsAreFillers() {
        for text in ["Mm-hmm.", "you", "Uh...", "Hmm", "Угу.", "uh, um", "Mm-hmm. Mm-hmm."] { #expect(MeetingNote.isFiller(text), "\(text)") }
        for text in ["Mm-hmm, давай так", "You too", "Oh, what's", "Так", "Дякую.", "OK"] { #expect(!MeetingNote.isFiller(text), "\(text)") }
    }
}
