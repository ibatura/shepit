import Foundation

/// What the Dictations section shows (Dictations and Dictionary design §5, Dictations look design §4), built from store
/// entries.
public enum DictationPage {
    /// A day's title line: "Today · 3 dictations · 50 words".
    public struct Day: Equatable, Sendable {
        public var title: String
        public var isToday: Bool
        public var dictations: Int
        public var words: Int

        /// "3 dictations · 50 words", after the title.
        public var counts: String {
            "\(dictations) \(dictations == 1 ? "dictation" : "dictations") · \(DictationPage.words(words))"
        }
    }

    public struct Row: Equatable, Sendable {
        public var entry: DictationStore.Entry
        /// "Slack · 7 words"; the time is shown apart (`clock`).
        public var detail: String
        /// The day's rounded group has its corners on its first and last rows.
        public var first = false
        public var last = false
    }

    /// A line of the list: a day's title, then that day's dictations. One flat list, so SwiftUI builds only the lines
    /// on screen (sections of different lengths make it build every row to count them).
    public enum Line: Identifiable, Equatable, Sendable {
        case day(Day)
        case entry(Row)

        public enum ID: Hashable, Sendable {
            case day(String), entry(Int)
        }

        public var id: ID {
            switch self {
            case .day(let day): .day(day.title)
            case .entry(let row): .entry(row.entry.id)
            }
        }
    }

    /// `entries` newest first, as the store's pages give them: each day's title ("Today", "Yesterday", "13 November (Friday)",
    /// "31 December 2025 (Wednesday)") before its entries. Cheap enough to build again for thousands of entries: a day's start is
    /// worked out and its title formatted once per day, not per entry.
    public static func lines(_ entries: [DictationStore.Entry], now: Date, calendar: Calendar = .current) -> [Line] {
        let today = calendar.startOfDay(for: now)
        // startOfDay again: where summer time starts at midnight, a day back from today's start isn't yesterday's start.
        let yesterday = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -1, to: today) ?? today)
        let date = DateFormatter.english("d MMMM (EEEE)", calendar), dateAndYear = DateFormatter.english("d MMMM yyyy (EEEE)", calendar)
        var lines: [Line] = []
        var day: Day?
        var rows: [Row] = []
        func close() {
            guard let day else { return }
            lines.append(.day(day))
            for (i, row) in rows.enumerated() {
                var row = row
                row.first = i == 0
                row.last = i == rows.count - 1
                lines.append(.entry(row))
            }
            rows = []
        }
        var start = Date.distantFuture // the current day's start; entries come newest first
        for entry in entries {
            if entry.time < start {
                close()
                start = calendar.startOfDay(for: entry.time)
                let title = start == today ? "Today" : start == yesterday ? "Yesterday"
                    : (calendar.isDate(start, equalTo: now, toGranularity: .year) ? date : dateAndYear).string(from: start)
                day = Day(title: title, isToday: start == today, dictations: 0, words: 0)
            }
            day?.dictations += 1
            day?.words += entry.words
            rows.append(Row(entry: entry, detail: [entry.appName, words(entry.words)].compactMap { $0 }.joined(separator: " · ")))
        }
        close()
        return lines
    }

    static func words(_ count: Int) -> String {
        count == 1 ? "1 word" : "\(count) words"
    }

    /// The rows' time, "14:02"; the view keeps one and formats only the rows on screen.
    public static func clock(calendar: Calendar = .current) -> DateFormatter {
        DateFormatter.english("HH:mm", calendar)
    }

    /// "14:02" today, "05.11 14:02" before: Home's list and the menu's Recent.
    public static func when(_ time: Date, now: Date, calendar: Calendar = .current) -> String {
        DateFormatter.english(calendar.isDate(time, inSameDayAs: now) ? "HH:mm" : "dd.MM HH:mm", calendar).string(from: time)
    }

    /// The bottom bar's text for `historyDays`.
    public static func kept(days: Int) -> String {
        switch days {
        case 0: "Kept forever"
        case 1: "Kept for 1 day"
        default: "Kept for \(days) days"
        }
    }
}
