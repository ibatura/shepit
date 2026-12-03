import Foundation
import SQLite3
import Testing
@testable import ShepitCore

// Dictations and Dictionary design §4.
struct DictationStoreTests {
    private func store() -> (DictationStore, URL) {
        let dir = FileManager.default.temporaryDirectory.appending(path: "dictation-store-\(UUID().uuidString)")
        return (DictationStore(file: dir.appending(path: "dictations.sqlite")), dir)
    }

    private let start = Date(timeIntervalSince1970: 1_785_484_800)
    private let slack = AppRef(bundleID: "com.tinyspeck.slackmacgap", name: "Slack")

    @Test func entriesComeBackNewestFirstAndSurviveReopening() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        let first = try store.add(text: "Окей, давай після обіду.", app: slack, at: start)
        let second = try store.add(text: "  The build is\tgreen again. ", app: nil, at: start.addingTimeInterval(60))
        let expected = [
            DictationStore.Entry(id: second, time: start.addingTimeInterval(60), appName: nil, appBundleID: nil,
                                 text: "  The build is\tgreen again. ", words: 5),
            DictationStore.Entry(id: first, time: start, appName: "Slack", appBundleID: "com.tinyspeck.slackmacgap",
                                 text: "Окей, давай після обіду.", words: 4),
        ]
        #expect(try store.page(limit: 10) == expected)
        #expect(try store.page(limit: 1) == [expected[0]])
        #expect(try DictationStore(file: store.file).page(limit: 10) == expected)
        #expect(try version(store.file) == 1)
    }

    @Test func pagesContinueWithoutRepeatsOrGapsWithinOneSecond() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        var ids: [Int] = []
        for i in 0..<7 { ids.append(try store.add(text: "entry \(i)", app: nil, at: start.addingTimeInterval(i < 5 ? 0 : Double(i)))) }
        var seen: [Int] = []
        var last: DictationStore.Entry?
        while true {
            let page = try store.page(before: last, limit: 2)
            guard let end = page.last else { break }
            seen += page.map(\.id)
            last = end
        }
        #expect(seen == [ids[6], ids[5], ids[4], ids[3], ids[2], ids[1], ids[0]])
    }

    @Test func pagesStayInThePeriod() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        for i in 0..<6 { try store.add(text: "entry \(i)", app: nil, at: start.addingTimeInterval(Double(i) * 60)) }
        let range = DateInterval(start: start.addingTimeInterval(120), end: start.addingTimeInterval(300)) // entry 5 is at its end
        let first = try store.page(in: range, limit: 2)
        #expect(first.map(\.text) == ["entry 4", "entry 3"])
        #expect(try store.page(before: first.last, in: range, limit: 2).map(\.text) == ["entry 2"])
    }

    // Dictations look design §4: a page ends at a day's end, so each day's counts are whole.
    private let kyiv: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Kyiv")!
        return calendar
    }()

    /// `start` is 31 July 2026, 11:00 in Kyiv; `hours` after it.
    private func add(_ store: DictationStore, _ hours: [Double]) throws {
        for (i, hour) in hours.enumerated() { try store.add(text: "entry \(i)", app: nil, at: start.addingTimeInterval(hour * 3600)) }
    }

    @Test func aFullPageEndsAtTheEndOfItsLastDayAndTheNextStartsTheDayBefore() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        try add(store, [-24, -2, -1, 0, 1, 2]) // entry 0 on 30 July, the rest on 31 July
        let first = try store.page(limit: 2, wholeDays: kyiv)
        #expect(first.map(\.text) == ["entry 5", "entry 4", "entry 3", "entry 2", "entry 1"])
        #expect(try store.page(before: first.last, limit: 2, wholeDays: kyiv).map(\.text) == ["entry 0"])
        #expect(try store.page(limit: 2).map(\.text) == ["entry 5", "entry 4"]) // without wholeDays, as before
    }

    @Test func aPageThatIsNotFullIsLeftAsItIs() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        try add(store, [-24, 0, 1])
        #expect(try store.page(limit: 5, wholeDays: kyiv).map(\.text) == ["entry 2", "entry 1", "entry 0"])
    }

    @Test func theRestOfTheDayStaysInThePeriod() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        try add(store, [-2, -1, 0, 1, 2]) // all on 31 July
        let range = DateInterval(start: start.addingTimeInterval(-1.5 * 3600), end: start.addingTimeInterval(1.5 * 3600))
        let page = try store.page(in: range, limit: 1, wholeDays: kyiv)
        #expect(page.map(\.text) == ["entry 3", "entry 2", "entry 1"])
        #expect(try store.page(before: page[0], in: range, limit: 1, wholeDays: kyiv).map(\.text) == ["entry 2", "entry 1"])
    }

    @Test func pageQueriesSearchTheTimeIndex() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        try add(store, [0])
        let last = try #require(try store.page(limit: 1).first)
        let range = DateInterval(start: start, end: start.addingTimeInterval(60))
        for (before, range) in [(last, range), (nil, range), (last, nil)] as [(DictationStore.Entry?, DateInterval?)] {
            let query = DictationStore.pageQuery(before: before, in: range, limit: 10)
            let plan = try store.sqlite.rows("EXPLAIN QUERY PLAN \(query.sql)", query.values) { $0.text(3) }.joined(separator: "\n")
            #expect(plan.contains("USING INDEX dictations_time (time") && !plan.contains("TEMP B-TREE"), "\(plan)")
        }
    }

    @Test func deleteRemovesOneEntry() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        let keep = try store.add(text: "keep", app: nil, at: start)
        let drop = try store.add(text: "drop", app: nil, at: start.addingTimeInterval(1))
        try store.delete(drop)
        #expect(try store.page(limit: 10).map(\.id) == [keep])
    }

    @Test func pruneRemovesOlderEntriesAndCountsThem() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        try store.add(text: "old", app: nil, at: start)
        try store.add(text: "older", app: nil, at: start.addingTimeInterval(-10))
        let new = try store.add(text: "new", app: nil, at: start.addingTimeInterval(10))
        #expect(try store.prune(before: start.addingTimeInterval(1)) == 2)
        #expect(try store.page(limit: 10).map(\.id) == [new])
        #expect(try store.prune(before: start) == 0)
    }

    @Test func clearDeletesTheFileAndTheNextAddStartsANewOne() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        try store.add(text: "secret", app: nil, at: start)
        try store.clear()
        #expect(!FileManager.default.fileExists(atPath: store.file.path))
        try store.add(text: "again", app: nil, at: start)
        #expect(try store.page(limit: 10).map(\.text) == ["again"])
    }

    @Test func readingCreatesNoFile() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(try store.page(limit: 10).isEmpty)
        #expect(try store.prune(before: start) == 0)
        try store.delete(1)
        #expect(!FileManager.default.fileExists(atPath: store.file.path))
    }

    @Test func aFileDeletedUnderTheStoreIsCreatedAgain() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        try store.add(text: "gone", app: nil, at: start)
        try FileManager.default.removeItem(at: store.file)
        #expect(try store.page(limit: 10).isEmpty)
        try store.add(text: "again", app: nil, at: start)
        #expect(FileManager.default.fileExists(atPath: store.file.path))
        #expect(try DictationStore(file: store.file).page(limit: 10).map(\.text) == ["again"])
    }

    /// Long texts end on overflow pages, which macOS's default `secure_delete = FAST` leaves as they were.
    @Test func deletedAndPrunedTextLeavesNoTraceInTheFile() throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        let long = String(repeating: "word ", count: 3000)
        try store.add(text: "kept words", app: nil, at: start.addingTimeInterval(100))
        let deleted = try store.add(text: long + "Marker-deleted-7Q2X", app: nil, at: start.addingTimeInterval(50))
        try store.add(text: long + "Marker-pruned-9K4Z", app: nil, at: start)
        try store.delete(deleted)
        try store.prune(before: start.addingTimeInterval(1))
        let bytes = try Data(contentsOf: store.file)
        #expect(bytes.range(of: Data("kept words".utf8)) != nil)
        #expect(bytes.range(of: Data("Marker-deleted-7Q2X".utf8)) == nil)
        #expect(bytes.range(of: Data("Marker-pruned-9K4Z".utf8)) == nil)
    }

    private func version(_ file: URL) throws -> Int32 {
        var handle: OpaquePointer?
        guard sqlite3_open(file.path, &handle) == SQLITE_OK else { throw CocoaError(.fileReadUnknown) }
        defer { sqlite3_close(handle) }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, "SELECT version FROM schema_version", -1, &statement, nil) == SQLITE_OK else {
            throw CocoaError(.fileReadUnknown)
        }
        defer { sqlite3_finalize(statement) }
        return sqlite3_step(statement) == SQLITE_ROW ? sqlite3_column_int(statement, 0) : 0
    }

    // Dictations look design §5: the period's dictations with the text, newest first, read off the main thread.
    @MainActor
    @Test func searchFindsThePeriodsDictationsNewestFirstWithTheirFinds() async throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        try store.add(text: "Звіт готовий", app: nil, at: start)
        try store.add(text: "звіт, ще звіт", app: slack, at: start.addingTimeInterval(60))
        try store.add(text: "нічого", app: nil, at: start.addingTimeInterval(120))
        try store.add(text: "звіт пізніше", app: nil, at: start.addingTimeInterval(86_400))
        let day = DateInterval(start: start, duration: 3_600)
        let found = try await DictationStore.search("звіт", in: store.file, range: day)
        #expect(found.map(\.entry.text) == ["звіт, ще звіт", "Звіт готовий"])
        #expect(found.map(\.entry.appName) == ["Slack", nil])
        #expect(found.map(\.finds) == [2, 1])
        #expect(try await DictationStore.search("звіт", in: store.file, range: nil).count == 3)
        #expect(try await DictationStore.search("рахунок", in: store.file, range: nil).isEmpty)
        #expect(try await DictationStore.search(" ", in: store.file, range: nil).isEmpty)
    }

    @MainActor
    @Test func searchReadsNothingForAnEmptyQueryAndCreatesNoFile() async throws {
        let (store, dir) = store()
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(try await DictationStore.search("звіт", in: store.file, range: nil).isEmpty) // after Clear history…
        #expect(!FileManager.default.fileExists(atPath: store.file.path))
        try FileManager.default.createDirectory(at: store.file, withIntermediateDirectories: true) // can't be read
        await #expect(throws: (any Error).self) { try await DictationStore.search("звіт", in: store.file, range: nil) }
        #expect(try await DictationStore.search("  ", in: store.file, range: nil).isEmpty)
    }

    // Dictations look design §6: a new entry is reported as it is, so the open list puts it on top without a read.
    @Test func everyChangeIsReportedWithWhatChanged() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: "dictations-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        var reported: [DictationStore.Change] = []
        let store = DictationStore(file: dir.appending(path: "dictations.sqlite")) { reported.append($0) }
        let id = try store.add(text: "one two", app: AppRef(bundleID: "com.tinyspeck.slackmacgap", name: "Slack"),
                               at: Date(timeIntervalSince1970: 100.25))
        try store.add(text: "three", app: nil, at: Date(timeIntervalSince1970: 200))
        let added = try store.page(limit: 10).reversed().map { DictationStore.Change.added($0) } // as a read gives them
        #expect(reported == added)
        try store.delete(id)
        try store.prune(before: Date(timeIntervalSince1970: 150)) // nothing that old: no report
        try store.prune(before: Date(timeIntervalSince1970: 250))
        _ = try store.page(limit: 10)
        try store.clear()
        #expect(reported == added + [.deleted(id), .reset, .reset])
    }
}
