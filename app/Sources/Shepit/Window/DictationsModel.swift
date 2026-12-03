import Foundation
import Observation
import ShepitCore

/// What the Dictations section shows (Dictations and Dictionary design §5): the store's entries, read a page at a time
/// while the section is shown, and the rows opened to their whole text; or, while searching (Dictations look design
/// §5), every dictation of the period with the text. Nothing is read while the window is closed.
@MainActor
@Observable
final class DictationsModel {
    static let pageSize = 200
    /// A search's read: the dictations in a range with the text, each with its number of finds, newest first.
    typealias Search = @Sendable (String, DateInterval?) async throws -> [(entry: DictationStore.Entry, finds: Int)]

    /// Newest first.
    private(set) var entries: [DictationStore.Entry] = [] {
        didSet { rebuild() }
    }
    /// The day titles and the rows: of `found` while searching, else of `entries`.
    private(set) var lines: [DictationPage.Line] = []
    /// The search field's text; typing searches after a short pause.
    var query = "" {
        didSet { if query != oldValue { search() } }
    }
    /// The found dictations with their number of finds, newest first; nil while not searching. While a read is out,
    /// the previous results stay.
    private(set) var found: [(entry: DictationStore.Entry, finds: Int)]? {
        didSet { rebuild() }
    }
    /// The text `found` was found with; the field may already have another, still being searched.
    private(set) var searched = ""
    /// The find "3 of 24" points at; the newest when a search comes back.
    private(set) var current: DictationSearch.Step?
    /// Bumped when the current find should come into view: a step, or new results. Not when a new or deleted dictation
    /// only moves its number.
    private(set) var jumps = 0
    /// The days the list shows; remembered in the app's preferences, like the window's section.
    var period: StatsPeriod {
        didSet {
            guard period != oldValue else { return }
            defaults.set(period, section: "dictations")
            entries = []
            reload()
        }
    }
    /// Rows that show their whole text.
    private(set) var open: Set<Int> = []
    /// The entry Delete… asks about.
    var question: DictationStore.Entry?
    /// A delete that failed.
    var notice: String?

    /// Every older entry is loaded.
    @ObservationIgnored private var end = false
    /// The store changed while the section wasn't shown, or a day began: read again when it is.
    @ObservationIgnored private var stale = false
    /// The clock, set by the tests.
    @ObservationIgnored var now: () -> Date = Date.init
    /// The search running, for the tests to wait on.
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?
    /// Bumped by every search; a read that comes back to another number is thrown away.
    @ObservationIgnored private var generation = 0
    /// A read is out for the current search.
    @ObservationIgnored private var pending = false
    @ObservationIgnored private let read: Search
    @ObservationIgnored private let pause: Duration
    @ObservationIgnored private let store: DictationStore
    @ObservationIgnored private let defaults: UserDefaults

    /// The store tells the app of every change, and the window passes it on (`MainWindow.dictationsChanged`). `search`
    /// and `pause` are the tests'.
    init(store: DictationStore, defaults: UserDefaults = .standard, search: Search? = nil, pause: Duration = .milliseconds(250)) {
        self.store = store
        self.defaults = defaults
        read = search ?? { [file = store.file] in try await DictationStore.search($0, in: file, range: $1) }
        self.pause = pause
        period = defaults.period(section: "dictations")
    }

    /// Every find of the search, "24" in "3 of 24".
    var total: Int {
        found?.reduce(0) { $0 + $1.finds } ?? 0
    }

    /// The dictation the current find is in.
    var currentID: Int? {
        guard let current, let found, found.indices.contains(current.entry) else { return nil }
        return found[current.entry].entry.id
    }

    /// The newest entries again, as many as are loaded (at least a page): when the section appears, after Clear
    /// history… and the daily removal of old ones, and when it comes back stale. An entry new ones pushed past the end
    /// comes with the next page.
    func reload() {
        stale = false
        let limit = max(Self.pageSize, entries.count)
        read {
            let page = try store.page(in: period.range(now: now()), limit: limit, wholeDays: .current)
            end = page.count < limit
            entries = page
        }
        open.formIntersection(entries.map(\.id))
        if !query.isEmpty { search() } // a new period, Clear history…, or back after a change
    }

    /// A row came into view: the next page when it is one of the last ones.
    func appeared(_ id: Int) {
        guard found == nil, !end, let last = entries.last, entries.suffix(20).contains(where: { $0.id == id }) else { return }
        read {
            let page = try store.page(before: last, in: period.range(now: now()), limit: Self.pageSize, wholeDays: .current)
            end = page.count < Self.pageSize
            entries += page
        }
    }

    /// The store changed while the section is shown (Dictations look design §6): no read, so a dictation is pasted
    /// without waiting for thousands of loaded entries to be read again.
    func changed(_ change: DictationStore.Change) {
        // Stale and shown without coming to the front, so `returned` wasn't called: read what it missed too.
        guard !stale else { return reload() }
        switch change {
        case .added(let entry):
            // shortcut: on top, unsorted, as dictations don't overlap and a new one is the newest; sort if imports come.
            guard period.range(now: now())?.contains(entry.time) ?? true else { return }
            entries.insert(entry, at: 0)
            if pending { search() } else { foundAdded(entry) }
        case .deleted(let id):
            entries.removeAll { $0.id == id }
            open.remove(id)
            if pending { search() } else { foundDeleted(id) } // a read out may have read it: read again
        case .reset:
            reload()
        }
    }

    /// The next find; after the last, the first (Return, ⌘G, ↓).
    func next() {
        current = DictationSearch.step((current?.index ?? -1) + 1, in: found?.map(\.finds) ?? [])
        jumps += 1
    }

    /// The previous find; before the first, the last (Shift-Return, ⇧⌘G, ↑).
    func previous() {
        current = DictationSearch.step((current?.index ?? 0) - 1, in: found?.map(\.finds) ?? [])
        jumps += 1
    }

    /// Nothing found in a shorter period: the same search in all history.
    func searchAllHistory() {
        period = .preset(.all)
    }

    /// Esc, the clear button, and leaving the section.
    func clearSearch() {
        query = ""
    }

    /// The store changed while the section wasn't shown, or a day began.
    func markStale() {
        stale = true
    }

    /// The window came back to the front on this section.
    func returned() {
        if stale { reload() }
    }

    func toggle(_ id: Int) {
        if open.remove(id) == nil { open.insert(id) }
    }

    /// The list follows through the store's change (`changed`).
    func delete(_ entry: DictationStore.Entry) {
        do {
            try store.delete(entry.id)
        } catch {
            notice = error.localizedDescription
        }
    }

    private func rebuild() {
        lines = DictationPage.lines(found?.map(\.entry) ?? entries, now: now())
    }

    /// Searches the period after the pause. The newest search wins: one that comes back after another started is
    /// thrown away. No search word is logged.
    private func search() {
        searchTask?.cancel()
        generation += 1
        guard !query.allSatisfy(\.isWhitespace) else {
            pending = false
            searched = ""
            found = nil
            current = nil
            return
        }
        pending = true
        let mine = generation, query = query, range = period.range(now: now())
        searchTask = Task { [read, pause] in
            if pause > .zero {
                try? await Task.sleep(for: pause)
                guard !Task.isCancelled else { return }
            }
            do {
                let found = try await read(query, range)
                guard mine == generation else { return }
                pending = false
                searched = query
                self.found = found
                current = DictationSearch.step(0, in: found.map(\.finds))
                jumps += 1
            } catch {
                guard mine == generation else { return }
                pending = false
                self.found = nil // not another search's or another period's results
                current = nil
                NSLog("Shepit dictations search: %@", String(describing: error))
            }
        }
    }

    /// A new dictation that has the text goes on top of the results; the current find stays on its word.
    private func foundAdded(_ entry: DictationStore.Entry) {
        let finds = DictationSearch.ranges(of: searched, in: entry.text).count
        guard let found, finds > 0 else { return }
        self.found = [(entry, finds)] + found
        current = DictationSearch.step(current.map { $0.index + finds } ?? 0, in: self.found?.map(\.finds) ?? [])
    }

    /// A deleted dictation leaves the results; the current find stays on its word, or the next one takes its place (the
    /// previous one when it was the last).
    private func foundDeleted(_ id: Int) {
        guard var found, let at = found.firstIndex(where: { $0.entry.id == id }) else { return }
        let before = found[..<at].reduce(0) { $0 + $1.finds }, finds = found[at].finds
        found.remove(at: at)
        self.found = found
        let total = found.reduce(0) { $0 + $1.finds }
        current = current.flatMap {
            DictationSearch.step($0.index >= before + finds ? $0.index - finds : min($0.index, before, total - 1),
                                 in: found.map(\.finds))
        }
    }

    private func read(_ body: () throws -> Void) {
        do {
            try body()
        } catch {
            NSLog("Shepit dictations: %@", String(describing: error))
        }
    }
}
