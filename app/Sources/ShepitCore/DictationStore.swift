import Foundation

/// dictations.sqlite (Dictations and Dictionary design §4): every dictation's time, app, text and word count.
/// The only place dictated text is kept; `stats.sqlite` keeps numbers only.
public final class DictationStore {
    public struct Entry: Equatable, Sendable {
        public var id: Int
        public var time: Date
        public var appName: String?
        public var appBundleID: String?
        public var text: String
        public var words: Int

        public init(id: Int, time: Date, appName: String?, appBundleID: String?, text: String, words: Int) {
            self.id = id
            self.time = time
            self.appName = appName
            self.appBundleID = appBundleID
            self.text = text
            self.words = words
        }
    }

    /// What changed (Dictations look design §6): the open list takes an added or deleted entry as it is, and reads
    /// again after a prune or Clear history….
    public enum Change: Equatable, Sendable {
        case added(Entry)
        case deleted(Int)
        case reset
    }

    public var file: URL { sqlite.file }
    let sqlite: SQLiteFile
    /// After every add, delete, prune and clear: the one place the app learns that the history changed.
    private let changed: (Change) -> Void

    public init(file: URL, changed: @escaping (Change) -> Void = { _ in }) {
        sqlite = SQLiteFile(file: file, schema: Self.schema)
        self.changed = changed
    }

    /// Returns the new entry's id.
    @discardableResult
    public func add(text: String, app: AppRef?, at time: Date) throws -> Int {
        let words = Self.words(text)
        try sqlite.run("INSERT INTO dictations (time, app_name, app_bundle_id, text, words) VALUES (?, ?, ?, ?, ?)",
                       [time.timeIntervalSince1970, app?.name, app?.bundleID, text, words])
        let id = try sqlite.rows("SELECT last_insert_rowid()") { $0.int(0) }[0]
        changed(.added(Entry(id: id, time: time, appName: app?.name, appBundleID: app?.bundleID, text: text, words: words)))
        return id
    }

    /// Words as the list and the statistics count them.
    public static func words(_ text: String) -> Int {
        text.split(whereSeparator: \.isWhitespace).count
    }

    /// Up to `limit` entries older than `before` (the newest when nil) and in `range` (any time when nil), newest first.
    /// Ordered by time, then id, so entries of one second neither repeat nor go missing from one page to the next.
    /// With `wholeDays`, a full page also takes the rest of its last entry's day (Dictations look design §4), so the
    /// section's day counts are whole.
    public func page(before: Entry? = nil, in range: DateInterval? = nil, limit: Int, wholeDays calendar: Calendar? = nil) throws -> [Entry] {
        let query = Self.pageQuery(before: before, in: range, limit: limit)
        var page = try sqlite.rows(query.sql, query.values) { row in
            Entry(id: row.int(0), time: Date(timeIntervalSince1970: row.double(1)), appName: row.text(2), appBundleID: row.text(3),
                  text: row.text(4) ?? "", words: row.int(5))
        }
        if let calendar, page.count == limit, let last = page.last {
            let day = calendar.startOfDay(for: last.time)
            let rest = DateInterval(start: max(day, range?.start ?? day), end: range?.end ?? .distantFuture)
            // shortcut: the whole rest of the day in one read on the main thread; page within a day if days of thousands appear.
            page += try self.page(before: last, in: rest, limit: -1) // SQLite: no limit
        }
        return page
    }

    /// The dictations in `range` (any time when nil) whose text has `query` (`DictationSearch`), newest first, each with
    /// its number of finds (Dictations look design §5). Read off the main thread on a connection of its own, so typing
    /// doesn't wait for it.
    public static func search(_ query: String, in file: URL, range: DateInterval?) async throws -> [DictationSearch.Found] {
        guard !query.allSatisfy(\.isWhitespace) else { return [] }
        // shortcut: a search typed over reads to its end and its result is dropped; make it cancellable if a history of
        // tens of thousands makes that slow.
        return try await Task.detached {
            try DictationStore(file: file).page(in: range, limit: -1).compactMap { entry in // SQLite: no limit
                let finds = DictationSearch.ranges(of: query, in: entry.text).count
                return finds > 0 ? DictationSearch.Found(entry: entry, finds: finds) : nil
            }
        }.value
    }

    /// The SQL `page` runs, apart so the query-plan test runs the same text.
    static func pageQuery(before: Entry?, in range: DateInterval?, limit: Int) -> (sql: String, values: [Any?]) {
        var conditions: [String] = []
        var values: [Any?] = []
        if let before {
            conditions.append("(time, id) < (?, ?)")
            values += [before.time.timeIntervalSince1970, before.id]
        }
        if let range {
            conditions.append("time >= ? AND time < ?")
            values += [range.start.timeIntervalSince1970, range.end.timeIntervalSince1970]
        }
        return ("""
            SELECT id, time, app_name, app_bundle_id, text, words FROM dictations
            \(conditions.isEmpty ? "" : "WHERE " + conditions.joined(separator: " AND ")) ORDER BY time DESC, id DESC LIMIT ?
            """, values + [limit])
    }

    public func delete(_ id: Int) throws {
        try sqlite.runIfExists("DELETE FROM dictations WHERE id = ?", [id])
        changed(.deleted(id))
    }

    /// Deletes entries older than `cutoff`; returns how many.
    @discardableResult
    public func prune(before cutoff: Date) throws -> Int {
        try sqlite.runIfExists("DELETE FROM dictations WHERE time < ?", [cutoff.timeIntervalSince1970])
        let count = sqlite.changes
        if count > 0 { changed(.reset) }
        return count
    }

    /// Clear history…: deletes the file; the next add creates it again.
    public func clear() throws {
        try sqlite.delete()
        changed(.reset)
    }

    // Later columns or tables are added with ALTER/CREATE IF NOT EXISTS; schema_version marks the layout.
    private static let schema = [
        // Runs on every open. Deleted text is overwritten; macOS's default (FAST) leaves freed overflow pages as they were.
        "PRAGMA secure_delete = ON",
        """
        CREATE TABLE IF NOT EXISTS dictations (
          id INTEGER PRIMARY KEY, time REAL NOT NULL, app_name TEXT, app_bundle_id TEXT, text TEXT NOT NULL, words INTEGER NOT NULL)
        """,
        "CREATE INDEX IF NOT EXISTS dictations_time ON dictations (time)",
        "CREATE TABLE IF NOT EXISTS schema_version (version INTEGER NOT NULL)",
        "INSERT INTO schema_version (version) SELECT 1 WHERE NOT EXISTS (SELECT 1 FROM schema_version)",
    ]
}
