import Foundation
import Testing
@testable import ShepitCore

// Meetings design §5, §6, §8.
struct MeetingPageTests {
    private typealias Line = MeetingStore.Line
    private typealias Person = MeetingStore.Person

    private func entry(_ label: String?, _ second: Int, _ text: String = "one two", line: Int = 0) -> MeetingNote.Entry {
        .init(label: label, timestamp: label == nil ? "" : stamp(second), text: text, line: line)
    }

    private func stamp(_ second: Int) -> String { "2026-07-31 10:00:\(String(format: "%02d", second))" }

    private func line(_ second: Int, _ order: Int = 0, _ original: String, _ current: String? = nil) -> Line {
        Line(place: .init(timestamp: stamp(second), order: order), original: original, current: current ?? original)
    }

    // Pairing

    @Test func entriesPairWithLinesByTimestampAndOrder() {
        let entries = [entry("Me", 1), entry("Person 1", 3), entry("Person 2", 3), entry(nil, 0), entry("X", 9)]
        let lines = [line(1, 0, "Me"), line(3, 0, "Person 1"), line(3, 1, "Person 2")]
        #expect(MeetingPage.pair(entries, lines) == [lines[0], lines[1], lines[2], nil, nil])
    }

    @Test func aSecondWithEntriesAddedOrDeletedIsLeftUnpaired() {
        let lines = [line(1, 0, "Me"), line(3, 0, "Person 1"), line(3, 1, "Person 2")]
        #expect(MeetingPage.pair([entry("Me", 1), entry("Person 1", 3)], lines) == [lines[0], nil])
        #expect(MeetingPage.pair([entry("Me", 1), entry("Me", 1)], lines) == [nil, nil])
    }

    // The page of one meeting

    private let people = [Person(key: "Me", name: nil), Person(key: "Person 1", name: "Olena K."), Person(key: "Person 2", name: nil),
                          Person(key: "Person 3", name: nil)]

    @Test(arguments: ["⚠ not recognised", "⚠ не вдалося розпізнати"])
    func peopleRowsShowWhoHasLinesWithSharesOfWords(failed: String) {
        let note = [entry("Me", 1, "a b c"), entry("Person 2", 2, "a"), entry("Person 1", 3, "a b c d e f"),
                    entry("Person 1", 4, failed), entry(nil, 0, "⚠ Запис перервано о 10:01:00")]
        let lines = [line(1, 0, "Me"), line(2, 0, "Person 2"), line(3, 0, "Person 1"), line(4, 0, "Person 3", "Person 1")]
        let page = MeetingPage.page(people: people, lines: lines, you: "Me", entries: note)
        #expect(page.people.map(\.key) == ["Me", "Person 2", "Person 1"]) // Person 3 has no lines left
        #expect(page.people.map(\.name) == ["Me", "Person 2", "Olena K."])
        #expect(page.people.map(\.given) == ["Me", nil, "Olena K."])
        #expect(page.people.map(\.initials) == ["M", "P2", "OK"])
        #expect(page.people.map(\.isYou) == [true, false, false])
        #expect(page.people.map(\.share) == [0.3, 0.1, 0.6])
        #expect(page.people[0].mergeTargets.isEmpty)
        #expect(page.people[1].mergeTargets == ["Me", "Person 1"])
        #expect(page.canReset)
    }

    /// Meeting page design §8: an entry whose text was edited counts its text; one whose time was edited no longer pairs, so
    /// its stored line counts the words the store kept and the entry counts for nobody; a stored line without its words
    /// and without its entry counts nothing.
    @Test func everyStoredLineCountsOnceInTheShares() {
        let note = [entry("Me", 1, "a b c"), entry("Person 1", 20, "time edited in Obsidian")]
        let lines = [Line(place: .init(timestamp: stamp(1), order: 0), original: "Me", current: "Me", words: 9),
                     Line(place: .init(timestamp: stamp(2), order: 0), original: "Person 1", current: "Person 1", words: 4),
                     Line(place: .init(timestamp: stamp(5), order: 0), original: "Person 2", current: "Person 2")]
        let page = MeetingPage.page(people: people, lines: lines, you: "Me", entries: note)
        #expect(page.people.map(\.key) == ["Me", "Person 1", "Person 2"])
        let shares: [Double] = [3.0 / 7, 4.0 / 7, 0]
        #expect(page.people.map(\.share) == shares)
    }

    /// Known bugs design §4.2: the note's last line is the red box, not a row, so the paragraphs end with the rows.
    @Test(arguments: MeetingNote.Undetected.allCases) func whyNobodyWasToldApartIsNotARow(why: MeetingNote.Undetected) {
        let last = String(why.line.dropLast())
        let note = [entry("Me", 1, "hi"), entry("Participants", 3, "yes"), entry(nil, 0, "⚠ stop"), entry(nil, 0, last)]
        let page = MeetingPage.page(people: [], lines: [line(1, 0, "Me"), line(3, 0, "Participants")], you: "Me", entries: note)
        #expect(page.undetected == why)
        #expect(page.rows.map(\.text) == ["hi", "yes", "⚠ stop"] && page.paragraphs == [0..<1, 1..<2, 2..<3])
        // Every line given to someone: nothing is left to say.
        let given = MeetingPage.page(people: people, lines: [line(1, 0, "Me"), line(3, 0, "Participants", "Person 1")], you: "Me", entries: note)
        #expect(given.undetected == nil && given.rows.count == 3)
    }

    @Test func transcriptRowsShowTheStoredPersonOrTheNotesLabel() {
        let note = [entry("Me", 1, "hi"), entry("Edited by hand", 3, "yes"), entry("Person 9", 7, "added"), entry(nil, 0, "⚠ stop")]
        let lines = [line(1, 0, "Me", "Person 1"), line(3, 0, "Person 2")]
        let page = MeetingPage.page(people: people, lines: lines, you: "Me", entries: note)
        #expect(page.rows == [
            .init(name: "Olena K.", time: "10:00:01", text: "hi", place: .init(timestamp: stamp(1), order: 0), person: "Person 1"),
            .init(name: "Person 2", time: "10:00:03", text: "yes", place: .init(timestamp: stamp(3), order: 0), person: "Person 2"),
            .init(name: "Person 9", time: "10:00:07", text: "added", place: nil, person: nil),
            .init(name: nil, time: "", text: "⚠ stop", place: nil, person: nil),
        ])
        #expect(!MeetingPage.page(people: people, lines: [line(1, 0, "Me")], you: "Me", entries: note).canReset)
    }

    // Paragraphs (transcript format design §5)

    private let ten = MeetingNote.date("2026-07-31 10:00:00")!

    /// An entry `who` said `second`s after 10:00:00, and its line.
    private func said(_ who: String, at second: Int, seconds: Double? = 1, words: Int? = nil, text: String = "w") -> (MeetingNote.Entry, Line?) {
        let key = MeetingNote.timestamp(ten.addingTimeInterval(Double(second)))
        return (.init(label: who, timestamp: key, text: text, line: 0),
                Line(place: .init(timestamp: key, order: 0), original: who, current: who, words: words, seconds: seconds))
    }

    private func paragraphs(_ spoken: [(MeetingNote.Entry, Line?)], start: Date? = nil) -> [Range<Int>] {
        MeetingPage.page(people: people, lines: spoken.compactMap(\.1), you: "Me", entries: spoken.map(\.0), start: start).paragraphs
    }

    @Test func oneSpeakersNeighboursJoinAcrossAPauseOfUpToThreeSeconds() {
        #expect(paragraphs([said("Me", at: 0, seconds: 2), said("Me", at: 5)]) == [0..<2]) // 3.0 s
        #expect(paragraphs([said("Me", at: 0, seconds: 1.9), said("Me", at: 5)]) == [0..<1, 1..<2]) // 3.1 s
    }

    @Test func aParagraphLastsAtMostSixtySeconds() {
        // Lines of 10 s back to back: the sixth ends at 60 s and joins; the seventh would end at 70 s.
        #expect(paragraphs((0..<7).map { said("Me", at: $0 * 10, seconds: 10) }) == [0..<6, 6..<7])
    }

    @Test(arguments: zip(["Participants", "Співрозмовники"], ["⚠ not recognised", "⚠ не вдалося розпізнати"]))
    func whatNeverJoins(live: String, failed: String) {
        let breakers: [(MeetingNote.Entry, Line?)] = [
            (.init(label: nil, timestamp: "", text: "⚠ Запис перервано о 10:00:01", line: 0), nil),
            (said("Me", at: 1).0, nil), // not paired with the store
            said("Me", at: 1, text: failed),
            said("Me", at: 1, text: ""),
            said("Me", at: 1, text: "added\nin Obsidian"),
            said("Person 1", at: 1),
        ]
        for breaker in breakers {
            #expect(paragraphs([said("Me", at: 0), breaker, said("Me", at: 2)]) == [0..<1, 1..<2, 2..<3])
        }
        // the call label: speaker detection found nobody, so it may be anyone
        #expect(paragraphs([said(live, at: 0), said(live, at: 1)]) == [0..<1, 1..<2])
    }

    @Test func aLineThatStartsBeforeTheRunWidensItFromTheFront() {
        // 100–160 s, then a line of 50–110 s (an edited note): together they would last 110 s.
        #expect(paragraphs([said("Me", at: 100, seconds: 60), said("Me", at: 50, seconds: 60)]) == [0..<1, 1..<2])
        #expect(paragraphs([said("Me", at: 100, seconds: 10), said("Me", at: 95, seconds: 2)]) == [0..<2])
    }

    @Test func linesWithoutSecondsCountHalfASecondAWord() {
        #expect(paragraphs([said("Me", at: 0, seconds: nil, words: 8), said("Me", at: 7)]) == [0..<2]) // 4 s, then 3 s
        #expect(paragraphs([said("Me", at: 0, seconds: nil, words: 6), said("Me", at: 7)]) == [0..<1, 1..<2]) // 3 s, then 4 s
    }

    @Test func timesFromTheStartJoinAsTheClockDoes() {
        func key(_ s: Int) -> String { String(format: "%02d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) }
        let spoken: [(MeetingNote.Entry, Line?)] = [3598, 3601, 3606].map { s in
            (.init(label: "Me", timestamp: key(s), text: "w", line: 0), Line(place: .init(timestamp: key(s), order: 0), original: "Me", current: "Me", seconds: 1))
        }
        #expect(paragraphs(spoken, start: ten) == [0..<2, 2..<3]) // across the hour
        #expect(paragraphs(spoken) == [0..<1, 1..<2, 2..<3]) // no start, no times
    }

    @Test func aLineGivenAwaySplitsItsParagraph() {
        var spoken = [said("Me", at: 0), said("Me", at: 1), said("Me", at: 2)]
        #expect(paragraphs(spoken) == [0..<3])
        spoken[1].1?.current = "Person 1"
        #expect(paragraphs(spoken) == [0..<1, 1..<2, 2..<3])
    }

    @Test func copyJoinsEachParagraphUnderItsFirstHeader() {
        func entry(_ who: String, _ second: Int, _ text: String) -> String {
            MeetingNote.entry(label: who, at: ten.addingTimeInterval(Double(second)), text: text)
        }
        let body = "Text before.\n" + entry("Me", 0, "one") + entry("Me", 1, "- item") + "\n" + entry("Person 1", 3, "two")
            + "⚠ Запис перервано о 10:00:09\n"
        let labelled = MeetingNote.parse(body).entries.filter { $0.label != nil }
        let lines = zip(MeetingNote.places(labelled.map(\.timestamp)), labelled).map {
            Line(place: $0, original: $1.label!, current: $1.label!, seconds: 0.5)
        }
        let expected = "Text before.\n[Me] 2026-07-31 10:00:00\none - item\n\n[Person 1] 2026-07-31 10:00:03\ntwo\n⚠ Запис перервано о 10:00:09\n"
        let frontMatter = "---\ndate: 2026-07-31\n---\n"
        #expect(MeetingPage.copied(body, lines: lines) == expected)
        #expect(MeetingPage.copied(frontMatter + body, lines: lines) == expected)
        #expect(MeetingPage.copied((frontMatter + body).replacingOccurrences(of: "\n", with: "\r\n"), lines: lines)
                == expected.replacingOccurrences(of: "\n", with: "\r\n"))
        // A blank line between a header and its text (edited in Obsidian) stays; with no store lines nothing joins.
        let spaced = body.replacingOccurrences(of: "10:00:01\n", with: "10:00:01\n\n")
        #expect(MeetingPage.copied(spaced, lines: lines) == expected.replacingOccurrences(of: "one - item\n", with: "one - item\n\n"))
        #expect(MeetingPage.copied(body, lines: []) == body)
        #expect(MeetingPage.copied(frontMatter + body, lines: []) == body) // Join lines unticked
        #expect(MeetingPage.copied((frontMatter + body).replacingOccurrences(of: "\n", with: "\r\n"), lines: [])
                == body.replacingOccurrences(of: "\n", with: "\r\n"))
        #expect(MeetingPage.copied("---\nnot closed\n", lines: []) == "---\nnot closed\n")
        #expect(MeetingPage.copied("---\ndate: 2026-07-31\n" + body, lines: lines) == "---\ndate: 2026-07-31\n" + expected) // not front matter
    }

    // Changes

    /// Transcript format design §4: the store meets a note of every line time.
    @Test(arguments: MeetingNote.LineTime.allCases)
    func pairingGivingAndDeletingWorkOnEveryLineTime(_ lineTime: MeetingNote.LineTime) throws {
        let start = try #require(MeetingNote.date("2026-07-31 10:00:00"))
        let written = [("Me", 1), ("Person 1", 3), ("Person 2", 3), ("Person 1", 5)]
        let note = written.map { MeetingNote.entry(label: $0.0, at: start.addingTimeInterval(Double($0.1)), sinceStart: Double($0.1), text: "words",
                                                   lineTime: lineTime) }.joined()
        let entries = MeetingNote.parse(note).entries
        let lines = zip(MeetingNote.places(entries.map(\.timestamp)), written).map { Line(place: $0, original: $1.0, current: $1.0) }
        #expect(MeetingPage.pair(entries, lines) == lines)
        let rows = note.components(separatedBy: "\n")
        var given = lines
        given[1].current = "Person 2"
        #expect(MeetingPage.relabelled(note, before: (people, lines), after: (people, given))
                == note.replacingOccurrences(of: rows[2], with: rows[2].replacingOccurrences(of: "[Person 1]", with: "[Person 2]")))
        let (kept, removed) = MeetingPage.removing([lines[1].place], from: note, lines: lines)
        #expect(removed == [lines[1].place])
        #expect(kept == (rows[0..<2] + rows[4...]).joined(separator: "\n"))
    }

    @Test func relabelledRewritesOnlyHeadersWhoseShownNameChanged() {
        let note = "[Me] \(stamp(1))\nhi\n[Person 1] \(stamp(3))\nyes\n[Typed by hand] \(stamp(5))\nok\n[Person 2] \(stamp(7))\nadded\n"
        let lines = [line(1, 0, "Me"), line(3, 0, "Person 1"), line(5, 0, "Person 1")]
        let before = (people: people, lines: lines)
        var named = people
        named[1].name = "Olena K." // already was: unchanged
        named[2].name = "Marko"
        var given = lines
        given[0].current = "Person 2"
        given[2].current = "Person 2"
        #expect(MeetingPage.relabelled(note, before: before, after: (named, given))
                == "[Marko] \(stamp(1))\nhi\n[Person 1] \(stamp(3))\nyes\n[Marko] \(stamp(5))\nok\n[Person 2] \(stamp(7))\nadded\n")
        #expect(MeetingPage.relabelled(note, before: before, after: before) == note)
    }

    @Test func aNameAnotherPersonHasIsAClash() {
        let lines = [line(1, 0, "Me"), line(3, 0, "Person 1"), line(5, 0, "Person 2")]
        #expect(MeetingPage.clash(people: people, lines: lines, person: "Person 2", name: " olena k. ") == "Person 1")
        #expect(MeetingPage.clash(people: people, lines: lines, person: "Person 2", name: "Олена К.") == "Person 1") // another script
        #expect(MeetingPage.clash(people: people, lines: lines, person: "Person 2", name: "Oléna K.") == "Person 1")
        #expect(MeetingPage.clash(people: people, lines: lines, person: "Person 1", name: "Person 2") == "Person 2")
        #expect(MeetingPage.clash(people: people, lines: lines, person: "Person 2", name: "Person 3") == nil) // no lines
        #expect(MeetingPage.clash(people: people, lines: lines, person: "Person 1", name: "Olena K.") == nil) // itself
    }

    @Test func namesAreOneLineAndEmptyMeansNone() {
        #expect(MeetingPage.name(" Olena\n K. ") == "Olena K.")
        #expect(MeetingPage.name("  ") == nil)
    }

    // Keeping the place (meeting page design §4.2)

    private func place(_ second: Int, _ order: Int = 0) -> MeetingNote.Place { .init(timestamp: stamp(second), order: order) }

    /// Rows at seconds 1–6, the third and fifth in second 3 and 5 after another line of theirs, and a ⚠ row last.
    private var rows: [MeetingPage.Row] {
        [place(1), place(2), place(3), place(3, 1), place(5), place(6)].map {
            MeetingPage.Row(name: "A", time: "", text: "w", place: $0, person: "A")
        } + [MeetingPage.Row(name: nil, time: "", text: "⚠", place: nil, person: nil)]
    }

    @Test func aChangeFromPeopleKeepsTheTopLineOnlyWhileTheTranscriptFillsTheTop() {
        #expect(MeetingPage.topAnchor([(place(1), -40), (place(2), 12), (nil, 30), (place(3), 50)]) == .init(place: place(2), top: 12))
        #expect(MeetingPage.topAnchor([(nil, -10), (place(3), 0)]) == .init(place: place(3), top: 0))
        #expect(MeetingPage.topAnchor([(place(1), 200), (place(2), 260)]) == nil) // People or the name above them on screen
        #expect(MeetingPage.topAnchor([(place(1), -300)]) == nil) // one paragraph fills the screen
        #expect(MeetingPage.topAnchor([(place(1), -40), (nil, 10)]) == nil)
    }

    @Test func aGivenLineKeepsItsTopAndAParagraphItJoinsKeepsItsFirstLine() {
        let tops = [place(1): 10.0, place(2): 60, place(3): 90]
        // On its own after the change, or the first of the lines it joined below: its own top.
        #expect(MeetingPage.kept(.init(place: place(2), top: 60), rows: rows, runs: [0..<1, 1..<2, 2..<3], tops: tops)! == (1..<2, 60))
        #expect(MeetingPage.kept(.init(place: place(2), top: 60), rows: rows, runs: [0..<1, 1..<3], tops: tops)! == (1..<3, 60))
        // Joined the paragraph above: that paragraph doesn't move.
        #expect(MeetingPage.kept(.init(place: place(2), top: 60), rows: rows, runs: [0..<2, 2..<3], tops: tops)! == (0..<2, 10))
        // Its first line was off the screen: the next run drawn keeps its top, so the line stays about where it was.
        #expect(MeetingPage.kept(.init(place: place(2), top: 60), rows: rows, runs: [0..<2, 2..<3], tops: [place(2): 60, place(3): 90])!
                == (2..<3, 90))
        // Nothing after it drawn either: the line's own top, as near as it gets.
        #expect(MeetingPage.kept(.init(place: place(2), top: 60), rows: rows, runs: [0..<2], tops: [:])! == (0..<2, 60))
        // Hidden by Only highlighted people, or gone.
        #expect(MeetingPage.kept(.init(place: place(2), top: 60), rows: rows, runs: [0..<1, 2..<3], tops: tops) == nil)
        #expect(MeetingPage.kept(.init(place: place(9), top: 60), rows: rows, runs: [0..<1], tops: tops) == nil)
    }

    @Test func aDeletedLinesPlaceGoesToTheNextLineShownAsItWillBe() {
        let runs = rows.indices.map { $0..<$0 + 1 }
        #expect(MeetingPage.anchor(deleting: 1, top: 60, rows: rows, runs: runs, tops: [:]) == .init(place: place(3), top: 60))
        // The next line is later in the same second: one order up once the deleted one is gone.
        #expect(MeetingPage.anchor(deleting: 2, top: 60, rows: rows, runs: runs, tops: [:]) == .init(place: place(3, 0), top: 60))
        // The next shown: Only highlighted people hides the row after it.
        #expect(MeetingPage.anchor(deleting: 1, top: 60, rows: rows, runs: [0..<1, 1..<2, 4..<5], tops: [:]) == .init(place: place(5), top: 60))
        // The last line with a place (a ⚠ row after it): the line before keeps its own top, when it was drawn.
        #expect(MeetingPage.anchor(deleting: 5, top: 60, rows: rows, runs: runs, tops: [place(5): 20]) == .init(place: place(5), top: 20))
        #expect(MeetingPage.anchor(deleting: 5, top: 60, rows: rows, runs: runs, tops: [:]) == nil)
        #expect(MeetingPage.anchor(deleting: 6, top: 60, rows: rows, runs: runs, tops: [:]) == nil) // a ⚠ row can't be deleted
    }

    // Recognise voices again (meeting page design §6.2)

    @Test func recognisedSaysWhoOrWhyNobody() {
        typealias Recognition = MeetingStore.Recognition
        func said(_ result: Recognition) -> [String] {
            let text = MeetingPage.recognised(result)
            return [text.title, text.message]
        }
        let olena = Recognition.Named(key: "Person 3", name: "Olena", isYou: false)
        let you = Recognition.Named(key: "Person 2", name: "Me", isYou: true)
        #expect(said(.init(named: [olena], why: nil)) == ["Recognised 1 person", "Person 3 is Olena."])
        #expect(said(.init(named: [you, olena], why: nil)) == ["Recognised 2 people", "Person 2 is you. Person 3 is Olena."])
        #expect(said(.init(named: [], why: .everyoneNamed)) == ["Nobody recognised", "Everyone here has a name."])
        #expect(said(.init(named: [], why: .noVoices)) == ["Nobody recognised", "No voices are kept for the people without a name. Remember voices was off during this meeting, or their voices were forgotten 30 days after it."])
        #expect(said(.init(named: [], why: .tooFewSamples)) == ["Nobody recognised", "Each voice needs 3 samples: the people without a name have fewer."])
        #expect(said(.init(named: [], why: .noSureMatch)) == ["Nobody recognised", "No saved voice is a sure match for theirs."])
    }

    // The list

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Kyiv")!
        calendar.firstWeekday = 2
        return calendar
    }()

    private func day(_ month: Int, _ day: Int, _ hour: Int = 10, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    private func meeting(_ id: Int, _ start: Date, title: String? = nil, app: String? = "Teams", duration: TimeInterval? = 48 * 60) -> MeetingStore.Meeting {
        .init(id: id, path: "/\(id).md", title: title, app: app, start: start, duration: duration, you: "Me")
    }

    // Dictations look design §7: Today and Yesterday, then the weeks, then months.
    @Test func theListIsGroupedByDayThenWeekThenMonth() {
        // Thursday 12 Nov 2026; the week starts on Monday 9 Nov.
        let meetings = [meeting(6, day(11, 12, 9, 5)), meeting(7, day(11, 11, 16)),
                        meeting(1, day(11, 10), title: "Sprint planning"), meeting(2, day(11, 9, 15, 30), app: "Zoom"),
                        meeting(3, day(11, 6, 12), title: "Weekly sync", app: nil, duration: nil), meeting(4, day(10, 3, 9, 5), app: nil),
                        meeting(5, day(9, 30))]
        let groups = MeetingPage.list(meetings, missing: [3], running: nil, now: day(11, 12, 18), calendar: calendar)
        #expect(groups.map(\.title) == ["Today", "Yesterday", "This week", "Last week", "October 2026", "September 2026"])
        #expect(groups.map(\.kind) == [.today, .recent, .recent, .recent, .month, .month])
        #expect(groups[0].rows == [.init(id: 6, title: "Teams call", detail: "09:05 · 48 min · Teams")])
        #expect(groups[1].rows == [.init(id: 7, title: "Teams call", detail: "16:00 · 48 min · Teams")])
        #expect(groups[2].rows == [.init(id: 1, title: "Sprint planning", detail: "Tue 10:00 · 48 min · Teams"),
                                   .init(id: 2, title: "Zoom call", detail: "Mon 15:30 · 48 min · Zoom")])
        #expect(groups[3].rows == [.init(id: 3, title: "Weekly sync", detail: "Fri 12:00 · note not found")])
        #expect(groups[4].rows == [.init(id: 4, title: "Meeting", detail: "3 Oct, 09:05 · 48 min")])
    }

    @Test func onAMondayYesterdayIsSundayAndThereIsNoThisWeek() {
        // Monday 16 Nov 2026: Sunday is last week's.
        let meetings = [meeting(4, day(11, 16, 9)), meeting(3, day(11, 15, 11)), meeting(2, day(11, 13)), meeting(1, day(11, 8))]
        let groups = MeetingPage.list(meetings, missing: [], running: nil, now: day(11, 16, 18), calendar: calendar)
        #expect(groups.map(\.title) == ["Today", "Yesterday", "Last week", "November 2026"])
        #expect(groups.map { $0.rows.map(\.id) } == [[4], [3], [2], [1]])
    }

    @Test func theWeeksStartOnTheCalendarsFirstDay() {
        // Monday 16 Nov 2026 where weeks start on Sunday: this week is Sunday and today, and Sunday is Yesterday.
        var sundayFirst = calendar
        sundayFirst.firstWeekday = 1
        let meetings = [meeting(5, day(11, 16, 9)), meeting(4, day(11, 15)), meeting(3, day(11, 14)), meeting(2, day(11, 8)),
                        meeting(1, day(11, 7))]
        let groups = MeetingPage.list(meetings, missing: [], running: nil, now: day(11, 16, 18), calendar: sundayFirst)
        #expect(groups.map(\.title) == ["Today", "Yesterday", "Last week", "November 2026"])
        #expect(groups.map { $0.rows.map(\.id) } == [[5], [4], [3, 2], [1]])
    }

    @Test func midnightStartsToday() {
        let meetings = [meeting(2, day(11, 12, 0, 0)), meeting(1, day(11, 11, 23, 59))]
        let groups = MeetingPage.list(meetings, missing: [1], running: nil, now: day(11, 12, 18), calendar: calendar)
        #expect(groups.map(\.title) == ["Today", "Yesterday"])
        #expect(groups.map { $0.rows.map(\.detail) } == [["00:00 · 48 min · Teams"], ["23:59 · note not found"]])
    }

    @Test func onASundayYesterdayIsSaturdayAndThisWeekHoldsTheRest() {
        // Sunday 15 Nov 2026, with no meeting today: no empty group.
        let meetings = [meeting(3, day(11, 14)), meeting(2, day(11, 13)), meeting(1, day(11, 9))]
        let groups = MeetingPage.list(meetings, missing: [], running: nil, now: day(11, 15, 18), calendar: calendar)
        #expect(groups.map(\.title) == ["Yesterday", "This week"])
        #expect(groups.map { $0.rows.map(\.id) } == [[3], [2, 1]])
    }

    @Test func theRunningTranscriptComesFirst() {
        let running = { (state: MeetingState) in
            MeetingPage.list([meeting(1, day(11, 10))], missing: [], running: .init(state: state, title: "Weekly sync", app: .teams),
                             now: day(11, 12), calendar: calendar).first?.rows.first
        }
        #expect(running(.recording(elapsed: 754, waiting: 2)) == .init(id: nil, title: "Weekly sync", detail: "Recording · 12:34 · Teams"))
        #expect(running(.finishing(left: 3))?.detail == "Finishing (3 left)")
        #expect(running(.detectingSpeakers)?.detail == "Detecting speakers…")
        let english = MeetingPage.list([], missing: [], running: .init(state: .recording(elapsed: 754, waiting: 0), title: nil, app: .teams, language: "en"),
                                       now: day(11, 12), calendar: calendar).first?.rows.first
        #expect(english?.detail == "Recording · 12:34 · Teams · English") // meeting languages spec §7
        #expect(running(.done(speakers: 2))?.id == 1) // no running row once it is done
        #expect(MeetingPage.list([], missing: [], running: .init(state: .detectingSpeakers, title: nil, app: nil), now: day(11, 12),
                                 calendar: calendar).map(\.kind) == [.running])
    }

    @Test func theFactsOfAMeeting() {
        #expect(MeetingPage.facts(meeting(1, day(11, 10, 9, 5)), calendar: calendar) == ["Teams", "10 Nov 2026, 09:05", "48 min"])
        #expect(MeetingPage.facts(meeting(1, day(11, 10), app: nil, duration: nil), calendar: calendar) == ["10 Nov 2026, 10:00"])
        var english = meeting(1, day(11, 10, 9, 5))
        english.language = "English"
        #expect(MeetingPage.facts(english, calendar: calendar).count == 3) // the language is the strip's (spec §7, round 6)
    }

    // Meeting languages spec §7, round 6: a stretch per language, as long as it lasted.
    @Test func aLanguageUsedForLessThanTheNotesMinuteStillShows() {
        // The author's test: English from 09:05:30, Ukrainian in the same minute, English again at 09:07; three minutes.
        var m = meeting(1, day(11, 10, 9, 5).addingTimeInterval(30), duration: 180)
        m.language = "English → Ukrainian (09:05) → English (09:07)"
        let strip = MeetingPage.languageStrip(m, calendar: calendar)!
        #expect(strip.stretches.map(\.share) == [0, 0.5, 0.5])
        #expect(strip.widths(116) == [8, 54, 54])
        #expect(strip.widths(12) == [4, 4, 4]) // too narrow for 8 each: equal parts
        #expect(MeetingPage.LanguageStrip(stretches: []).widths(100) == [])
    }

    @Test func theLanguageStripOfAMeeting() {
        typealias Stretch = MeetingPage.LanguageStrip.Stretch
        func strip(_ line: String?, _ start: Date = day(11, 10, 9, 5), duration: TimeInterval? = 48 * 60) -> [Stretch]? {
            var m = meeting(1, start, duration: duration)
            m.language = line
            return MeetingPage.languageStrip(m, calendar: calendar)?.stretches
        }
        #expect(strip(nil) == nil)
        #expect(strip(" → ") == nil) // a line emptied by hand
        #expect(strip("English") == [Stretch(title: "English", code: "en", share: 1, from: "09:05", to: "09:53")])
        #expect(strip("Ukrainian → English (09:17) → Ukrainian (09:41)") == [
            Stretch(title: "Ukrainian", code: "uk", share: 0.25, from: "09:05", to: "09:17"),
            Stretch(title: "English", code: "en", share: 0.5, from: "09:17", to: "09:41"),
            Stretch(title: "Ukrainian", code: "uk", share: 0.25, from: "09:41", to: "09:53"),
        ])
        // A line from before round 6: codes without times, in equal stretches without times; so a time it can't read.
        #expect(strip("auto, en") == [Stretch(title: "Auto-detect", code: "auto", share: 0.5, from: "", to: ""),
                                      Stretch(title: "English", code: "en", share: 0.5, from: "", to: "")])
        #expect(strip("English → Ukrainian (25:00)")?.map(\.from) == ["", ""])
        // Times out of order or past the end are held between the one before and the end.
        #expect(strip("English → Ukrainian (09:29) → Auto-detect (09:17)")?.map(\.share) == [0.5, 0, 0.5])
        #expect(strip("English → Ukrainian (10:30)")?.map(\.share) == [1, 0])
        #expect(strip("English (US) → Ukrainian (09:29)")?.first?.title == "English (US)") // a name typed by hand
        #expect(strip("Polish")?.first?.code == nil) // a name Shepit doesn't know: grey
        #expect(strip("English → Ukrainian (00:05)", day(11, 10, 23, 50), duration: 30 * 60)?.map(\.share) == [0.5, 0.5]) // past midnight
        #expect(strip("English → Ukrainian (09:17)", duration: nil)?.map(\.share) == [0.5, 0.5]) // no duration: equal
    }

    @Test func namesMatchAnywhereInAnyScript() {
        let names = ["Ivan Batura", "Олена К.", "Marko D.", "José"]
        #expect(MeetingPage.matching(names, typed: "Іван") == ["Ivan Batura"])
        #expect(MeetingPage.matching(names, typed: "bat") == ["Ivan Batura"])
        #expect(MeetingPage.matching(names, typed: "olena") == ["Олена К."])
        #expect(MeetingPage.matching(names, typed: "jose") == ["José"])
        #expect(MeetingPage.matching(names, typed: " ") == names)
        #expect(MeetingPage.matching(names, typed: "zz").isEmpty)
    }
}
