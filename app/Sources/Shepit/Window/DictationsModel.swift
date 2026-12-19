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
    typealias Search = @Sendable (String, DateInterval?) async throws -> [DictationSearch.Found]

    /// Newest first.
    private(set) var entries: [DictationStore.Entry] = [] {
        didSet { rebuild() }
    }
    /// The day titles and the rows: of `results` while searching, else of `entries`.
    private(set) var lines: [DictationPage.Line] = []
    /// The search field's text; typing searches after a short pause.
    var query = "" {
        didSet { if query != oldValue { search() } }
    }
    /// What the search found; nil while not searching. While a read is out the previous results stay, with the text
    /// they were found with: the field may already have another.
    private(set) var results: DictationSearch.Results? {
        didSet { rebuild() }
    }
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
    /// The search waiting or reading; nil once it came back. A new search cancels it, and a cancelled one's read is
    /// thrown away.
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?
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

    /// The newest entries again, as many as are loaded (at least a page): when the section appears, after Clear
    /// history… and the daily removal of old ones, and when it comes back stale. An entry new ones pushed past the end
    /// comes with the next page.
    func reload() {
        stale = false
        AppIcons.forgetMissing()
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
        guard results == nil, !end, let last = entries.last, entries.suffix(20).contains(where: { $0.id == id }) else { return }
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
            if searchTask != nil { search() } else { results?.added(entry) }
        case .deleted(let id):
            entries.removeAll { $0.id == id }
            open.remove(id)
            if searchTask != nil { search() } else { results?.deleted(id) } // a read out may have read it: read again
        case .reset:
            reload()
        }
    }

    /// The next find; after the last, the first (Return, ⌘G, ↓).
    func next() {
        results?.step(by: 1)
        jumps += 1
    }

    /// The previous find; before the first, the last (Shift-Return, ⇧⌘G, ↑).
    func previous() {
        results?.step(by: -1)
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
        lines = DictationPage.lines(results?.found.map(\.entry) ?? entries, now: now())
    }

    /// Searches the period after the pause. The newest search wins: it cancels the one before, whose read is thrown
    /// away when it comes back. No search word is logged.
    private func search() {
        searchTask?.cancel()
        searchTask = nil
        guard !query.allSatisfy(\.isWhitespace) else {
            results = nil
            return
        }
        let query = query, range = period.range(now: now())
        searchTask = Task { [read, pause] in
            if pause > .zero {
                try? await Task.sleep(for: pause)
                guard !Task.isCancelled else { return }
            }
            do {
                let found = try await read(query, range)
                guard !Task.isCancelled else { return }
                searchTask = nil
                results = DictationSearch.Results(query: query, found: found)
                jumps += 1
            } catch {
                guard !Task.isCancelled else { return }
                searchTask = nil
                results = nil // not another search's or another period's results
                NSLog("Shepit dictations search: %@", loggable(error))
            }
        }
    }

    private func read(_ body: () throws -> Void) {
        do {
            try body()
        } catch {
            NSLog("Shepit dictations: %@", loggable(error))
        }
    }
}
