import Foundation
import Testing
@testable import Shepit
@testable import ShepitCore

/// Holds the first search's result until `release()`, as a read still out when something changes; later ones go through.
private actor Hold {
    private var reads = 0
    private var started = false
    private var waiting: CheckedContinuation<Void, Never>?
    private var held: CheckedContinuation<Void, Never>?

    func read() async {
        reads += 1
        guard reads == 1 else { return }
        started = true
        waiting?.resume()
        await withCheckedContinuation { held = $0 }
    }

    /// Returns once the first search has read and is held.
    func firstHeld() async {
        if !started { await withCheckedContinuation { waiting = $0 } }
    }

    func release() {
        held?.resume()
        held = nil
    }
}

// Dictations and Dictionary design §5: pages, open rows and Delete in the Dictations section. The store itself is tested in
// DictationStoreTests, the day groups and row texts in DictationPageTests.
@MainActor
struct DictationsModelTests {
    private let start = Date(timeIntervalSince1970: 1_785_484_800)

    /// A store with `count` entries `apart` seconds apart, "entry 0" the oldest; the section shows all history. As in the
    /// app while the section is shown, the store's changes go to it. Pages end at a day's end, so paging is tested a day
    /// apart. Searches start at once; with `hold`, the first one's result waits for it.
    private func rig(_ count: Int, apart: TimeInterval = 60, hold: Hold? = nil) throws -> (DictationsModel, DictationStore, URL) {
        let dir = FileManager.default.temporaryDirectory.appending(path: "dictations-model-\(UUID().uuidString)")
        let file = dir.appending(path: "dictations.sqlite")
        var model: DictationsModel?
        let store = DictationStore(file: file) { model?.changed($0) }
        for i in 0..<count { try store.add(text: "entry \(i)", app: nil, at: start.addingTimeInterval(Double(i) * apart)) }
        let defaults = try defaults()
        defaults.set("all", forKey: "dictationsPeriod")
        var search: DictationsModel.Search?
        if let hold {
            search = { query, range in
                let found = try await DictationStore.search(query, in: file, range: range)
                await hold.read()
                return found
            }
        }
        model = DictationsModel(store: store, defaults: defaults, search: search, pause: .zero)
        return (try #require(model), store, dir)
    }

    /// The found dictations' texts once the search is done.
    private func found(_ model: DictationsModel) async -> [String]? {
        await model.searchTask?.value
        return model.results?.found.map(\.entry.text)
    }

    private func new(at time: Date) -> DictationStore.Entry {
        .init(id: 9_999, time: time, appName: "Slack", appBundleID: "com.tinyspeck.slackmacgap", text: "new", words: 1)
    }

    private func titles(_ model: DictationsModel) -> [String] {
        model.lines.compactMap { if case .day(let day) = $0 { day.title } else { nil } }
    }

    private func defaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "dictations-model-\(UUID().uuidString)"))
    }

    @Test func aPeriodListsOnlyItsDictationsAndIsRemembered() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: "dictations-model-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = DictationStore(file: dir.appending(path: "dictations.sqlite"))
        let now = Date()
        try store.add(text: "old", app: nil, at: now.addingTimeInterval(-40 * 86_400))
        try store.add(text: "this week", app: nil, at: now.addingTimeInterval(-3 * 86_400))
        try store.add(text: "now", app: nil, at: now)
        let defaults = try defaults()
        let model = DictationsModel(store: store, defaults: defaults)
        #expect(model.period == .preset(.month))
        model.reload()
        #expect(model.entries.map(\.text) == ["now", "this week"])
        model.period = .preset(.today)
        #expect(model.entries.map(\.text) == ["now"])
        model.period = .preset(.all)
        #expect(model.entries.map(\.text) == ["now", "this week", "old"])
        #expect(DictationsModel(store: store, defaults: defaults).period == .preset(.all))
        let custom = StatsPeriod.custom(from: now.addingTimeInterval(-41 * 86_400), through: now.addingTimeInterval(-39 * 86_400))
        model.period = custom
        #expect(model.entries.map(\.text) == ["old"])
        #expect(DictationsModel(store: store, defaults: defaults).period == custom)
    }

    @Test func theFirstPageThenTheNextWhenTheLastRowsAppear() throws {
        let (model, _, dir) = try rig(450, apart: 86_400)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        #expect(model.entries.count == 200)
        #expect(model.entries.first?.text == "entry 449")
        model.appeared(model.entries[100].id) // not near the end
        #expect(model.entries.count == 200)
        model.appeared(model.entries[185].id)
        #expect(model.entries.count == 400)
        model.appeared(model.entries[399].id)
        #expect(model.entries.count == 450)
        #expect(model.entries.last?.text == "entry 0")
        model.appeared(model.entries[449].id) // nothing older
        #expect(model.entries.count == 450)
        #expect(Set(model.entries.map(\.id)).count == 450)
        let lines = model.lines.map(\.id)
        #expect(lines.filter { if case .entry = $0 { true } else { false } }.count == 450)
        #expect(Set(lines).count == lines.count)
    }

    @Test func aPageTakesTheWholeOfItsLastDay() throws {
        let (model, store, dir) = try rig(450) // a minute apart: one or two days
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        let last = try #require(model.entries.last)
        #expect(model.entries.count >= 200)
        let older = try store.page(before: last, limit: 1).first // the next page's first: on another day, or none
        #expect(older.map { !Calendar.current.isDate($0.time, inSameDayAs: last.time) } ?? true)
    }

    // Dictations look design §6: a new dictation goes on top as the store reports it, without reading the list again.
    @Test func aNewDictationComesAtTheTopAndTheLoadedRowsStay() throws {
        let (model, store, dir) = try rig(300, apart: 86_400)
        defer { try? FileManager.default.removeItem(at: dir) }
        let now = Date()
        model.now = { now }
        model.reload()
        model.appeared(model.entries[199].id)
        #expect(model.entries.count == 300)
        let open = model.entries[250].id
        model.toggle(open)
        let new = new(at: start.addingTimeInterval(400 * 86_400))
        model.changed(.added(new)) // never written to the store: a read would not find it
        #expect(model.entries.count == 301)
        #expect(model.entries.first == new)
        #expect(model.open == [open])
        #expect(model.lines == DictationPage.lines([new] + (try store.page(limit: 1_000)), now: now))
        model.appeared(model.entries[300].id) // everything older was loaded already
        #expect(model.entries.count == 301)
    }

    @Test func aNewDictationOutsideThePeriodIsLeftOut() throws {
        let (model, _, dir) = try rig(3)
        defer { try? FileManager.default.removeItem(at: dir) }
        let now = Date()
        model.period = .custom(from: now.addingTimeInterval(-3 * 86_400), through: now.addingTimeInterval(-86_400))
        model.changed(.added(new(at: now)))
        #expect(model.entries.isEmpty)
        model.period = .preset(.today)
        model.changed(.added(new(at: now)))
        #expect(model.entries.map(\.text) == ["new"])
    }

    @Test func aDeletedDictationIsTakenOutWithoutARead() throws {
        let (model, _, dir) = try rig(3)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        let gone = model.entries[1]
        model.toggle(gone.id)
        model.changed(.deleted(gone.id)) // still in the store: a read would bring it back
        #expect(model.entries.map(\.text) == ["entry 2", "entry 0"])
        #expect(model.open.isEmpty)
    }

    /// The window passes a change on only while it shows the section; otherwise the section reads again when it comes back.
    @Test func aChangeWhileTheSectionIsNotShownIsReadWhenItComesBack() throws {
        let (model, store, dir) = try rig(2)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        try DictationStore(file: store.file).add(text: "while away", app: nil, at: Date()) // a store that tells no one
        model.returned()
        #expect(model.entries.count == 2) // nothing came meanwhile, so nothing is read
        model.markStale()
        model.returned()
        #expect(model.entries.map(\.text) == ["while away", "entry 1", "entry 0"])
    }

    @Test func aChangeToAStaleListReadsWhatItMissed() throws {
        let (model, store, dir) = try rig(2)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        model.markStale() // the window was hidden
        try DictationStore(file: store.file).add(text: "while away", app: nil, at: Date())
        // Shown again without coming to the front, so `returned` wasn't called; then a dictation.
        try store.add(text: "shown again", app: nil, at: Date().addingTimeInterval(1))
        #expect(model.entries.map(\.text) == ["shown again", "while away", "entry 1", "entry 0"])
    }

    @Test func aStaleListReadAfterMidnightHasTheNewDaysToday() throws {
        let (model, store, dir) = try rig(0)
        defer { try? FileManager.default.removeItem(at: dir) }
        let today = Calendar.current.startOfDay(for: Date()).addingTimeInterval(12 * 3_600)
        model.now = { today }
        try store.add(text: "today", app: nil, at: today)
        #expect(titles(model) == ["Today"])
        let tomorrow = today.addingTimeInterval(86_400)
        model.now = { tomorrow }
        model.markStale() // past midnight, the window closed
        try DictationStore(file: store.file).add(text: "tomorrow", app: nil, at: tomorrow)
        model.returned()
        #expect(titles(model) == ["Today", "Yesterday"])
        #expect(model.entries.map(\.text) == ["tomorrow", "today"])
    }

    @Test func aClickOpensARowAndAnotherClosesIt() throws {
        let (model, _, dir) = try rig(2)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        let id = model.entries[0].id
        model.toggle(id)
        #expect(model.open == [id])
        model.toggle(id)
        #expect(model.open.isEmpty)
    }

    @Test func deleteRemovesTheEntry() throws {
        let (model, store, dir) = try rig(3)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        let gone = model.entries[1]
        model.toggle(gone.id)
        model.delete(gone)
        #expect(model.entries.map(\.text) == ["entry 2", "entry 0"])
        #expect(model.open.isEmpty)
        #expect(try store.page(limit: 10).map(\.text) == ["entry 2", "entry 0"])
        #expect(model.notice == nil)
    }

    @Test func aClearedHistoryEmptiesTheList() throws {
        let (model, store, dir) = try rig(3)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        model.toggle(model.entries[0].id)
        try store.clear()
        #expect(model.entries.isEmpty && model.lines.isEmpty && model.open.isEmpty)
    }

    // Dictations look design §5: search in the period, every find counted, the newest search winning.
    @Test func aQueryFindsThePeriodsDictationsWithTheirFinds() async throws {
        let (model, store, dir) = try rig(3)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        try store.add(text: "entry and entry", app: nil, at: start.addingTimeInterval(600))
        model.query = "ENTRY"
        #expect(await found(model) == ["entry and entry", "entry 2", "entry 1", "entry 0"])
        #expect(model.results?.found.map(\.finds) == [2, 1, 1, 1])
        #expect(model.results?.total == 5)
        #expect(model.results?.current == .init(index: 0, entry: 0, find: 0)) // the newest
        #expect(model.results?.query == "ENTRY")
        #expect(model.lines.map(\.id) == DictationPage.lines(try #require(model.results?.found).map(\.entry), now: Date()).map(\.id))
        model.period = .preset(.today) // none of them is today
        #expect(await found(model) == [])
        #expect(model.results?.current == nil && model.lines.isEmpty)
        model.searchAllHistory()
        #expect(model.period == .preset(.all))
        #expect(await found(model)?.count == 4)
    }

    @Test func aReadStillOutWhenAnotherQueryIsTypedIsThrownAway() async throws {
        let hold = Hold()
        let (model, _, dir) = try rig(3, hold: hold)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        model.query = "entry 1"
        let first = model.searchTask
        await hold.firstHeld()
        model.query = "entry 2"
        #expect(await found(model) == ["entry 2"])
        await hold.release()
        await first?.value
        #expect(model.results?.found.map(\.entry.text) == ["entry 2"])
    }

    @Test func aDictationDeletedWhileAReadIsOutDoesNotComeBack() async throws {
        let hold = Hold()
        let (model, _, dir) = try rig(3, hold: hold)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        model.query = "entry"
        let first = model.searchTask
        await hold.firstHeld() // it read all three
        model.delete(model.entries[1])
        #expect(await found(model) == ["entry 2", "entry 0"])
        await hold.release()
        await first?.value
        #expect(model.results?.found.map(\.entry.text) == ["entry 2", "entry 0"])
    }

    @Test func aClearedHistorySearchesAgain() async throws {
        let (model, store, dir) = try rig(3)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        model.query = "entry"
        #expect(await found(model)?.count == 3)
        try store.clear()
        #expect(await found(model) == [])
        #expect(model.lines.isEmpty)
    }

    @Test func noPageIsLoadedUnderTheResults() async throws {
        let (model, _, dir) = try rig(450, apart: 86_400)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        model.query = "entry 4" // 4, 40–49, 400–449
        #expect(await found(model)?.count == 61)
        model.appeared(model.entries[199].id)
        #expect(model.entries.count == 200)
    }

    @Test func theArrowsStepThroughTheFindsAndWrap() async throws {
        let (model, store, dir) = try rig(2)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        try store.add(text: "entry, entry", app: nil, at: start.addingTimeInterval(600))
        model.query = "entry"
        _ = await found(model) // finds: 2, 1, 1
        model.next()
        model.next()
        #expect(model.results?.current == .init(index: 2, entry: 1, find: 0))
        model.next()
        model.next()
        #expect(model.results?.current == .init(index: 0, entry: 0, find: 0)) // after the last, the first
        model.previous()
        #expect(model.results?.current == .init(index: 3, entry: 2, find: 0))
    }

    @Test func aNewDictationThatMatchesComesOnTopAndTheCurrentFindStaysOnItsWord() async throws {
        let (model, store, dir) = try rig(3)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        model.query = "entry"
        _ = await found(model)
        model.next() // entry 1
        let jumps = model.jumps
        try store.add(text: "entry entry", app: nil, at: start.addingTimeInterval(600))
        try store.add(text: "nothing", app: nil, at: start.addingTimeInterval(700))
        #expect(model.jumps == jumps) // the list isn't scrolled back to the find
        #expect(model.results?.found.map(\.entry.text) == ["entry entry", "entry 2", "entry 1", "entry 0"])
        #expect(model.results?.current == .init(index: 3, entry: 2, find: 0))
        #expect(model.entries.first?.text == "nothing") // the list without the search has both
        model.changed(.deleted(try #require(model.results?.found)[0].entry.id))
        #expect(model.results?.current == .init(index: 1, entry: 1, find: 0)) // still entry 1
        model.changed(.deleted(try #require(model.results?.found)[1].entry.id)) // the current one: the next takes its place
        #expect(model.results?.found.map(\.entry.text) == ["entry 2", "entry 0"])
        #expect(model.results?.current == .init(index: 1, entry: 1, find: 0))
    }

    @Test func anEmptyQueryBringsTheListBack() async throws {
        let (model, _, dir) = try rig(3)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        let list = model.lines
        model.query = "entry 1"
        #expect(await found(model) == ["entry 1"])
        model.query = "  "
        #expect(model.results == nil)
        #expect(model.lines == list)
        model.query = "entry 1"
        _ = await found(model)
        model.clearSearch()
        #expect(model.query.isEmpty && model.results == nil && model.lines == list)
    }

    @Test func deletingTheLastFoundGoesToThePreviousFindAndTheOnlyOneToNone() async throws {
        let (model, _, dir) = try rig(3)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        model.query = "entry"
        _ = await found(model)
        model.previous() // entry 0, the last
        model.changed(.deleted(model.entries[2].id))
        #expect(model.results?.current == .init(index: 1, entry: 1, find: 0)) // entry 1
        model.query = "entry 2"
        _ = await found(model)
        model.changed(.deleted(model.entries[0].id))
        #expect(model.results?.found.isEmpty == true && model.results?.current == nil)
    }

    @Test func aQueryClearedOrADictationAddedWhileAReadIsOutWins() async throws {
        let hold = Hold()
        let (model, store, dir) = try rig(3, hold: hold)
        defer { try? FileManager.default.removeItem(at: dir) }
        model.reload()
        model.query = "entry"
        let first = model.searchTask
        await hold.firstHeld()
        try store.add(text: "entry 3", app: nil, at: start.addingTimeInterval(600)) // the held read didn't see it
        #expect(await found(model) == ["entry 3", "entry 2", "entry 1", "entry 0"])
        model.query = ""
        await hold.release()
        await first?.value
        #expect(model.results == nil)
    }

    @Test func aReadThatFailsLeavesNoOldResults() async throws {
        struct Failed: Error {}
        let dir = FileManager.default.temporaryDirectory.appending(path: "dictations-model-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appending(path: "dictations.sqlite")
        let store = DictationStore(file: file)
        try store.add(text: "entry", app: nil, at: start)
        let model = DictationsModel(store: store, defaults: try defaults(), search: { query, range in
            guard query != "fails" else { throw Failed() }
            return try await DictationStore.search(query, in: file, range: range)
        }, pause: .zero)
        model.period = .preset(.all)
        model.query = "entry"
        #expect(await found(model) == ["entry"])
        model.query = "fails"
        #expect(await found(model) == nil)
        #expect(model.results?.current == nil)
    }
}
