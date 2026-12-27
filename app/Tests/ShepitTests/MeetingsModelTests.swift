import Foundation
import Testing
@testable import Shepit
@testable import ShepitCore

// Meetings design §6, §8: the questions, notices and choices of the Meetings section. The note and store changes themselves are tested in MeetingStoreTests.
@MainActor
struct MeetingsModelTests {
    private let note = """
    ---
    date: 2026-07-31
    time: "10:00"
    ---
    [Ivan] 2026-07-31 10:00:01
    hi
    [Person 1] 2026-07-31 10:00:03
    yes
    [Person 2] 2026-07-31 10:00:05
    I said this in Obsidian, edited
    [Person 1] 2026-07-31 10:00:07
    ok

    """

    private func rig() throws -> (MeetingsModel, MeetingStore, Int, URL, URL) {
        let dir = FileManager.default.temporaryDirectory.appending(path: "meetings-model-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appending(path: "n.md")
        try Data(note.utf8).write(to: file)
        let store = MeetingStore(file: dir.appending(path: "meetings.sqlite"))
        let id = try #require(try store.add(note: file, you: "Ivan"))
        let defaults = testDefaults()
        let model = MeetingsModel(store: store, settings: { .defaults }, names: dir.appending(path: MeetingNames.fileName), defaults: defaults)
        model.reload()
        return (model, store, id, file, dir)
    }

    private func headers(_ file: URL) throws -> [String] {
        try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n").filter { $0.hasPrefix("[") }
    }

    // Reads off the main thread (meeting page design §9)

    @Test func renameRenamesTheNoteAndItsFile() async throws {
        let (model, store, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        let meeting = try #require(try store.meeting(id))
        #expect(await model.rename(meeting, typed: " Planning "))
        let renamed = try #require(try store.meeting(id))
        #expect(renamed.title == "Planning")
        #expect(renamed.path != file.path && FileManager.default.fileExists(atPath: renamed.path))
        #expect(!FileManager.default.fileExists(atPath: file.path))
        #expect(model.meetings.first { $0.id == id }?.title == "Planning")
        #expect(MeetingNames.load(dir.appending(path: MeetingNames.fileName)).map(\.title) == ["Planning"])
    }

    @Test func renameOfANoteGoneSaysSo() async throws {
        let (model, store, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        let meeting = try #require(try store.meeting(id))
        try FileManager.default.removeItem(at: file)
        model.selection = .meeting(id) // reads it, and finds it gone
        await model.reading?.value
        #expect(!(await model.rename(meeting, typed: "Planning")))
        #expect(model.notice?.title == "Can't rename n.md")
        #expect(try store.meeting(id)?.title == nil)
    }

    @Test func addNotesAddsNewNotesAndSkipsOneAlreadyListed() async throws {
        let (model, _, _, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        let others = try ["a", "b"].map { name in
            let other = dir.appending(path: "\(name).md")
            try Data(note.utf8).write(to: other)
            return other
        }
        await model.add(notes: others + [file])
        #expect(model.meetings.count == 3)
        #expect(model.notice == .init(title: "2 notes added",
                                      message: "1 skipped: already in the list, being recorded, not a transcript, or can't be read."))
    }

    // Recognise voices again (meeting page design §6)

    @Test func recogniseAgainSaysWhyNobodyAndDoesNothingWhileRememberVoicesIsOff() async throws {
        let (off, store, id, _, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        try store.setName(id, person: "Person 1", to: "Olena")
        try store.setName(id, person: "Person 2", to: "Taras")
        #expect(!off.remembersVoices)
        await off.recogniseAgain(id)
        #expect(off.notice == nil && off.edits == 0)
        let remembering = { var settings = ShepitCore.Settings.defaults; settings.rememberVoices = true; return settings }()
        let on = MeetingsModel(store: store, settings: { remembering },
                               defaults: testDefaults())
        on.reload()
        #expect(on.remembersVoices)
        await on.recogniseAgain(id)
        #expect(on.notice == .init(title: "Nobody recognised", message: "Everyone here has a name."))
    }

    /// Known bugs design §5: a note added by hand with "[Olena]". Cleared, the name field used to do nothing.
    @Test func clearingANameThatIsTheLabelMakesAPersonWithoutAName() async throws {
        let (model, store, _, _, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appending(path: "hand.md")
        try Data(note.replacingOccurrences(of: "[Person 2]", with: "[Olena]").utf8).write(to: file)
        let id = try #require(try store.add(note: file, you: "Ivan"))
        model.reload()
        await model.name(id, person: "Olena", typed: "Olena")
        #expect(model.edits == 0)
        await model.name(id, person: "Olena", typed: "")
        #expect(try headers(file).map { $0.prefix { $0 != "]" } } == ["[Ivan", "[Person 1", "[Person 2", "[Person 1"])
        #expect(try store.people(id).first { $0.key == "Person 2" } == .init(key: "Person 2", name: nil))
        #expect(try store.people(id).count == 3)
        try store.change([try #require(try store.meeting(id))]) { try store.reset(id) }
        #expect(try store.lines(id).map(\.current) == ["Ivan", "Person 1", "Person 2", "Person 1"]) // no way back to the label
        await model.name(id, person: "Person 2", typed: "")
        #expect(model.edits == 1) // it has none already
    }

    /// Locate note… (known bugs design §4.5): the same file through a link or in another letter case.
    @Test func aNoteAnotherMeetingHasIsToldByItsFile() async throws {
        let (model, store, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        try store.rename(id, title: "Daily")
        _ = try store.add(path: dir.appending(path: "gone.md").path, start: Date(), duration: nil, title: "Lost", app: nil, you: nil, entries: [])
        model.reload()
        let lost = try #require(model.meetings.first { $0.title == "Lost" }), link = dir.appending(path: "link.md")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: file)
        for other in [file, link, dir.appending(path: "N.md")] {
            model.notice = nil
            model.use(other, for: lost)
            #expect(model.notice == .init(title: "Can't use this note", message: "It is already in the list as “Daily”."), "\(other.path)")
        }
        let copy = dir.appending(path: "copy.md")
        try FileManager.default.copyItem(at: file, to: copy)
        model.notice = nil
        model.use(copy, for: lost)
        #expect(try model.notice == nil && store.meeting(lost.id)?.path == copy.path)
    }

    // Detect again (known bugs design §4.2)

    @MainActor private struct Detector {
        var model: MeetingsModel
        var store: MeetingStore
        var id: Int
        var file: URL
        var calls: URL
        var dir: URL
        func text() throws -> String { try String(contentsOf: file, encoding: .utf8) }
        /// The kept audio, or its lines.
        func kept(_ type: String) throws -> URL {
            try #require(try FileManager.default.contentsOfDirectory(at: calls, includingPropertiesForKeys: nil).first { $0.pathExtension == type })
        }
        func page() async -> MeetingPage.Page? {
            await model.reading?.value
            if case .page(let page) = model.open?.content { return page } else { return nil }
        }
    }

    /// A meeting whose call of 4 s is kept, with a line at 1 s and one at 3 s.
    private func unplaced(_ speakers: SpeakerDetection.Detect?) async throws -> Detector {
        let dir = FileManager.default.temporaryDirectory.appending(path: "meetings-model-\(UUID().uuidString)")
        let calls = dir.appending(path: "failed"), file = dir.appending(path: "n.md"), audio = dir.appending(path: "call.wav")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("""
        ---
        date: 2026-07-31
        time: "10:00"
        ---
        [Participants] 2026-07-31 10:00:01
        hi
        [Participants] 2026-07-31 10:00:03
        yes
        ⚠ Speakers not detected: the speaker detection model isn't downloaded

        """.utf8).write(to: file)
        let store = MeetingStore(file: dir.appending(path: "meetings.sqlite"))
        let id = try #require(try store.add(note: file, you: nil)), meeting = try #require(try store.meeting(id))
        try WAV.data(samples: [Float](repeating: 0.1, count: 64_000)).write(to: audio)
        let lines = try JSONDecoder().decode([KeptCall.Line].self, from: Data("""
        [{"timestamp":"2026-07-31 10:00:01","order":0,"start":1,"end":2,"of":1},{"timestamp":"2026-07-31 10:00:03","order":0,"start":3,"end":4,"of":1}]
        """.utf8))
        try KeptCall.keep(audio, lines: lines, of: meeting.start, in: calls)
        let model = MeetingsModel(store: store, settings: { .defaults }, speakers: { speakers }, calls: calls, defaults: testDefaults())
        model.reload()
        model.selection = .meeting(id)
        return Detector(model: model, store: store, id: id, file: file, calls: calls, dir: dir)
    }

    private func turns(_ turns: SpeakerTurn...) -> SpeakerDetection.Detect {
        { @Sendable _ in Diarization(turns: turns) }
    }

    @Test func peopleFoundAgainGetTheirLinesAndTheAudioGoes() async throws {
        let d = try await unplaced(turns(.init(speaker: "a", start: 0, end: 2), .init(speaker: "b", start: 3, end: 4)))
        defer { try? FileManager.default.removeItem(at: d.dir) }
        #expect(d.model.kept.keys.contains(d.id) && d.model.canDetect)
        #expect(await d.page()?.undetected == .noModel)
        await d.model.detectAgain(d.id)
        #expect(try headers(d.file) == ["[Person 1] 2026-07-31 10:00:01", "[Person 2] 2026-07-31 10:00:03"])
        #expect(try !d.text().contains("⚠"))
        let page = await d.page()
        #expect(page?.undetected == nil && page?.people.map(\.key) == ["Person 1", "Person 2"])
        #expect(d.model.kept.isEmpty && d.model.detecting == nil && d.model.notice == nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: d.calls.path).isEmpty)
    }

    @Test func nobodyFoundAgainSaysWhyAndKeepsTheAudio() async throws {
        let d = try await unplaced(turns())
        defer { try? FileManager.default.removeItem(at: d.dir) }
        await d.model.detectAgain(d.id)
        #expect(d.model.notice == .init(title: "People not told apart", message: "Nobody spoke long enough at a time to tell the voices apart."))
        #expect(await d.page()?.undetected == .tooShort) // the note's reason was the missing model
        #expect(d.model.kept.keys.contains(d.id))
    }

    @Test func detectAgainWaitsForTheModelAndForARunningTranscript() async throws {
        let without = try await unplaced(nil), running = try await unplaced(turns(.init(speaker: "a", start: 0, end: 4)))
        defer { for d in [without, running] { try? FileManager.default.removeItem(at: d.dir) } }
        #expect(!without.model.canDetect)
        running.model.setLive(LiveMeeting(state: .recording(elapsed: 1, waiting: 0)))
        for d in [without, running] {
            let before = try d.text()
            await d.model.detectAgain(d.id)
            #expect(try d.text() == before && d.model.kept.keys.contains(d.id))
        }
    }

    @Test func peopleFoundForLinesThatChangedAreNotGuessed() async throws {
        let d = try await unplaced(turns(.init(speaker: "a", start: 0, end: 4)))
        defer { try? FileManager.default.removeItem(at: d.dir) }
        // As if each second had had two lines at Stop, and one was deleted since.
        let info = try d.kept("json")
        try Data(String(contentsOf: info, encoding: .utf8).replacingOccurrences(of: #""of":1"#, with: #""of":2"#).utf8).write(to: info)
        let before = try d.text()
        await d.model.detectAgain(d.id)
        #expect(d.model.notice?.message == "The lines have changed since the call, so the people found can't be matched to them.")
        #expect(try d.text() == before && d.model.kept.isEmpty)
    }

    /// Given to people by hand, the call's lines need no detection: its audio goes at once.
    @Test func theAudioGoesWhenEveryLineWasGivenToSomeone() async throws {
        let d = try await unplaced(turns(.init(speaker: "a", start: 0, end: 4)))
        defer { try? FileManager.default.removeItem(at: d.dir) }
        _ = await d.page()
        #expect(await d.model.giveToNewPerson(d.id, line: .init(timestamp: "2026-07-31 10:00:01", order: 0)) == "Person 1")
        _ = await d.page()
        #expect(!d.model.kept.isEmpty)
        // Only a change takes it away, never a read: one that failed once looked like a call with no line left.
        d.model.reload()
        _ = await d.page()
        #expect(!d.model.kept.isEmpty)
        await d.model.give(d.id, line: .init(timestamp: "2026-07-31 10:00:03", order: 0), to: "Person 1")
        #expect(await d.page()?.undetected == nil && d.model.kept.isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: d.calls.path).isEmpty)
    }

    @Test func audioThatWentMeanwhileOrWithItsMeetingIsNotOffered() async throws {
        let d = try await unplaced(turns(.init(speaker: "a", start: 0, end: 4)))
        defer { try? FileManager.default.removeItem(at: d.dir) }
        let wav = try d.kept("wav")
        let copy = try Data(contentsOf: wav)
        try FileManager.default.removeItem(at: wav) // the hourly cleanup
        await d.model.detectAgain(d.id)
        #expect(d.model.kept.isEmpty)
        #expect(try d.text().contains("⚠"))
        try copy.write(to: wav)
        d.model.reload()
        #expect(!d.model.kept.isEmpty)
        d.model.deleteAudio(try #require(try d.store.meeting(d.id)))
        #expect(d.model.kept.isEmpty && !FileManager.default.fileExists(atPath: wav.path))
        try copy.write(to: wav)
        await d.model.answer(.remove(try #require(try d.store.meeting(d.id))), yes: true)
        #expect(!FileManager.default.fileExists(atPath: wav.path))
    }

    // Paragraphs (transcript format design §5)

    @Test func joinLinesIsOnAtFirstAndRemembered() throws {
        let store = MeetingStore(file: FileManager.default.temporaryDirectory.appending(path: "meetings-model-\(UUID().uuidString)/m.sqlite"))
        let defaults = testDefaults()
        let model = MeetingsModel(store: store, settings: { .defaults }, defaults: defaults)
        #expect(model.joinLines)
        model.joinLines = false
        #expect(!MeetingsModel(store: store, settings: { .defaults }, defaults: defaults).joinLines)
    }

    @Test func copyJoinsLinesWhileJoinLinesIsOn() async throws {
        let (model, store, id, _, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        let meeting = try #require(try store.meeting(id))
        try store.give(id, line: .init(timestamp: "2026-07-31 10:00:05", order: 0), to: "Person 1")
        #expect(await model.copyText(meeting) == """
        [Ivan] 2026-07-31 10:00:01
        hi
        [Person 1] 2026-07-31 10:00:03
        yes I said this in Obsidian, edited ok

        """)
        model.joinLines = false
        #expect(await model.copyText(meeting) == note.replacingOccurrences(of: "---\ndate: 2026-07-31\ntime: \"10:00\"\n---\n", with: ""))
        try FileManager.default.removeItem(at: URL(fileURLWithPath: meeting.path))
        #expect(await model.copyText(meeting) == nil)
    }

    @Test func aNameAnotherPersonHasAsksToMergeFirst() async throws {
        let (model, store, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.name(id, person: "Person 1", typed: "Olena")
        await model.name(id, person: "Person 2", typed: "olena")
        #expect(model.question == .merge(meeting: id, person: "Person 2", into: "Person 1", name: "olena"))
        #expect(try store.people(id).first { $0.key == "Person 2" }?.name == nil) // nothing yet
        await model.answer(model.question!, yes: false)
        #expect(model.cancels == 1) // the name fields drop the typed name
        #expect(try headers(file)[2] == "[Person 2] 2026-07-31 10:00:05")
        await model.name(id, person: "Person 2", typed: "Olena")
        await model.answer(model.question!, yes: true)
        #expect(model.question == nil)
        #expect(try headers(file)[2] == "[Olena] 2026-07-31 10:00:05")
        #expect(try store.lines(id).map(\.current) == ["Ivan", "Person 1", "Person 1", "Person 1"])
    }

    @Test func aLineIsDeletedAtOnceAndAllOfAPersonsLinesAfterTheQuestion() async throws {
        let (model, store, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.delete(id, lines: [.init(timestamp: "2026-07-31 10:00:05", order: 0)])
        #expect(try headers(file) == ["[Ivan] 2026-07-31 10:00:01", "[Person 1] 2026-07-31 10:00:03", "[Person 1] 2026-07-31 10:00:07"])
        let theirs: Set<MeetingNote.Place> = [.init(timestamp: "2026-07-31 10:00:03", order: 0), .init(timestamp: "2026-07-31 10:00:07", order: 0)]
        model.question = .deleteLines(meeting: id, name: "Person 1", lines: theirs)
        await model.answer(model.question!, yes: false)
        #expect(try headers(file).count == 3)
        model.question = .deleteLines(meeting: id, name: "Person 1", lines: theirs)
        await model.answer(model.question!, yes: true)
        #expect(try headers(file) == ["[Ivan] 2026-07-31 10:00:01"])
        #expect(try store.lines(id).map(\.current) == ["Ivan"])
    }

    @Test func aNoteThatCannotBeWrittenChangesNothing() async throws {
        let (model, store, id, file, dir) = try rig()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path)
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: dir.path)
            try? FileManager.default.removeItem(at: dir)
        }
        let notes = dir.appending(path: "notes")
        try FileManager.default.createDirectory(at: notes, withIntermediateDirectories: true)
        let locked = notes.appending(path: "n.md")
        try FileManager.default.moveItem(at: file, to: locked)
        try store.relink(id, path: locked.path)
        model.reload()
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: notes.path) // no temp file, no rename
        await model.name(id, person: "Person 1", typed: "Olena")
        #expect(model.notice?.title == "Can't change n.md")
        #expect(model.notice?.message.contains(dir.path) == false) // the title names the note
        #expect(try store.people(id).first { $0.key == "Person 1" }?.name == nil)
        #expect(try headers(locked)[1] == "[Person 1] 2026-07-31 10:00:03")
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: notes.path)
    }

    // Meeting page design §5, §9.

    @Test func aNewPersonGetsTheLineAndTheirKeyComesBack() async throws {
        let (model, store, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(await model.giveToNewPerson(id, line: .init(timestamp: "2026-07-31 10:00:05", order: 0)) == "Person 3")
        #expect(try store.lines(id).map(\.current) == ["Ivan", "Person 1", "Person 3", "Person 1"])
        #expect(try headers(file)[2] == "[Person 3] 2026-07-31 10:00:05")
    }

    @Test func aNewPersonThatCouldNotBeMadeGivesNoKey() async throws {
        let (model, store, id, file, dir) = try rig()
        let notes = dir.appending(path: "notes"), locked = notes.appending(path: "n.md")
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: notes.path)
            try? FileManager.default.removeItem(at: dir)
        }
        try FileManager.default.createDirectory(at: notes, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: file, to: locked)
        try store.relink(id, path: locked.path)
        model.reload()
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: notes.path) // no temp file, no rename
        #expect(await model.giveToNewPerson(id, line: .init(timestamp: "2026-07-31 10:00:05", order: 0)) == nil)
        #expect(try store.people(id).map(\.key) == ["Ivan", "Person 1", "Person 2"])
        #expect(model.notice?.title == "Can't change n.md")
    }

    @Test func aMeetingIsReadWithItsNoteOffTheMainThread() async throws {
        let (model, store, id, _, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        try store.setName(id, person: "Person 1", to: "Olena")
        model.selection = .meeting(id)
        await model.reading?.value
        guard case .page(let page) = model.open?.content else { Issue.record("no page"); return }
        #expect(page.people.map(\.name) == ["Ivan", "Olena", "Person 2"])
        #expect(model.open?.suggestions == ["Ivan", "Olena"])
    }

    /// The page takes its anchor when a change starts and keeps its place when the next page is read (meeting page
    /// design §4.3): every change ends in a read, also one that failed or found its note gone.
    @Test func everyChangeStartsAndEndsInARead() async throws {
        let (model, _, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        model.selection = .meeting(id)
        await model.reading?.value
        #expect(model.edits == 0 && model.reads == 1)
        await model.give(id, line: .init(timestamp: "2026-07-31 10:00:05", order: 0), to: "Person 1")
        #expect(model.edits == 1 && model.reads == 1 && model.changed) // the page not read yet
        await model.reading?.value
        #expect(model.reads == 2)
        try FileManager.default.removeItem(at: file)
        await model.name(id, person: "Person 2", typed: "Olena")
        #expect(model.edits == 2 && model.reads == 3 && model.missing.contains(id) && !model.changed)
        await model.give(id, line: .init(timestamp: "2026-07-31 10:00:05", order: 0), to: "Person 2") // can't start: missing
        #expect(model.edits == 3 && model.reads == 4 && !model.changed)
    }

    // Import names design §6–7.
    /// The sheet for a file that lines up with the rig's meeting (Person 1 and Person 2, no clear match); its last cue makes
    /// it long enough to check.
    private func imported(_ model: MeetingsModel, _ id: Int, in dir: URL) async throws -> NameImport.Sheet {
        model.selection = .meeting(id)
        let file = dir.appending(path: "Daily.vtt")
        try Data("WEBVTT\n\n1\n00:00:05.000 --> 00:00:08.000\nOlena K.: hi\n\n2\n00:01:50.000 --> 00:01:51.000\nOlena K.: bye\n".utf8).write(to: file)
        await model.importNames(from: file)
        return try #require(model.importing?.sheet)
    }

    @Test func importNamesOpensTheSheetOrSaysWhyNot() async throws {
        let (model, _, id, _, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        model.selection = .meeting(id)
        let bad = dir.appending(path: "bad.vtt")
        try Data("hello".utf8).write(to: bad)
        await model.importNames(from: bad)
        #expect(model.importing == nil && model.notice == .init(title: "Can't import names from bad.vtt",
                                                                message: SpeakerTranscript.Problem.notATranscript.localizedDescription))
        let sheet = try await imported(model, id, in: dir)
        #expect(model.importing?.meeting == id && sheet.rows.map(\.key) == ["Person 1", "Person 2"] && sheet.others == ["Olena K."])
        #expect(sheet.subtitle == "From Daily.vtt · the file starts 0:00 into the meeting" && !model.importBusy)
    }

    @Test func applyNamesMergesThenNamesInTheStoreAndTheNoteTogether() async throws {
        let (model, store, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        var sheet = try await imported(model, id, in: dir)
        sheet.rows[0].name = "  Olena K. "
        sheet.merges = [.init(person: "Person 2", into: "Person 1", text: "")]
        await model.applyNames(id, sheet)
        #expect(try headers(file) == ["[Ivan] 2026-07-31 10:00:01", "[Olena K.] 2026-07-31 10:00:03",
                                      "[Olena K.] 2026-07-31 10:00:05", "[Olena K.] 2026-07-31 10:00:07"])
        #expect(try store.lines(id).map(\.current) == ["Ivan", "Person 1", "Person 1", "Person 1"])
        #expect(try store.people(id).first { $0.key == "Person 1" }?.name == "Olena K." && model.importing == nil)
    }

    @Test func aTickedRowWithAnEmptyFieldKeepsItsName() async throws {
        let (model, store, id, _, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        try store.setName(id, person: "Person 2", to: "Marko")
        model.reload()
        var sheet = try await imported(model, id, in: dir)
        sheet.rows[1].ticked = true
        await model.applyNames(id, sheet)
        #expect(try store.people(id).map(\.name) == [nil, nil, "Marko"])
    }

    @Test func applyNamesWithANoteThatCannotBeWrittenChangesNothing() async throws {
        let (model, store, id, file, dir) = try rig()
        let notes = dir.appending(path: "notes"), locked = notes.appending(path: "n.md")
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: notes.path)
            try? FileManager.default.removeItem(at: dir)
        }
        try FileManager.default.createDirectory(at: notes, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: file, to: locked)
        try store.relink(id, path: locked.path)
        model.reload()
        var sheet = try await imported(model, id, in: dir)
        sheet.rows[0].name = "Olena K."
        sheet.merges = [.init(person: "Person 2", into: "Person 1", text: "")]
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: notes.path) // no temp file, no rename
        await model.applyNames(id, sheet)
        #expect(model.notice?.title == "Can't change n.md")
        #expect(try store.lines(id).map(\.current) == ["Ivan", "Person 1", "Person 2", "Person 1"])
        #expect(try store.people(id).first { $0.key == "Person 1" }?.name == nil)
        #expect(try headers(locked)[2] == "[Person 2] 2026-07-31 10:00:05")
    }

    @Test func aNoteGoneSinceItWasOpenedChangesNothing() async throws {
        let (model, store, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.removeItem(at: file)
        await model.name(id, person: "Person 1", typed: "Olena")
        #expect(model.notice?.title == "Can't change n.md")
        #expect(try store.people(id).first { $0.key == "Person 1" }?.name == nil)
        #expect(model.missing.contains(id))
    }

    @Test func removeFromListKeepsTheNote() async throws {
        let (model, store, id, file, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        model.selection = .meeting(id)
        await model.answer(.remove(try #require(model.meetings.first)), yes: true)
        #expect(try store.meetings().isEmpty)
        #expect(model.selection == nil)
        #expect(FileManager.default.fileExists(atPath: file.path))
    }

    @Test func theFinishedTranscriptStaysChosenAndNamePeopleOpensIt() async throws {
        let (model, _, id, _, dir) = try rig()
        defer { try? FileManager.default.removeItem(at: dir) }
        model.selection = .running
        model.added(id)
        #expect(model.selection == .meeting(id))
        model.selection = nil
        model.added(id + 1) // not chosen: nothing was running in the window
        #expect(model.selection == nil)
        model.chooseLastAdded()
        #expect(model.selection == .meeting(id + 1))
    }
}
