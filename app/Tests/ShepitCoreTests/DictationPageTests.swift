import Foundation
import Testing
@testable import ShepitCore

// Dictations and Dictionary design §5.
struct DictationPageTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Kyiv")!
        return calendar
    }()

    private func at(_ month: Int, _ day: Int, _ hour: Int = 10, _ minute: Int = 0, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func entry(_ id: Int, _ time: Date, app: String? = "Slack", words: Int = 7) -> DictationStore.Entry {
        .init(id: id, time: time, appName: app, appBundleID: nil, text: "text \(id)", words: words)
    }

    /// A day's title, then its entries' ids, as the list shows them.
    private func shown(_ lines: [DictationPage.Line]) -> [String] {
        lines.map {
            switch $0 {
            case .day(let day): day.title
            case .entry(let row): "\(row.entry.id)"
            }
        }
    }

    private func days(_ lines: [DictationPage.Line]) -> [DictationPage.Day] {
        lines.compactMap { if case .day(let day) = $0 { day } else { nil } }
    }

    private func rows(_ lines: [DictationPage.Line]) -> [DictationPage.Row] {
        lines.compactMap { if case .entry(let row) = $0 { row } else { nil } }
    }

    @Test func entriesAreListedByDayNewestFirst() {
        let entries = [
            entry(6, at(11, 16, 14, 2)), entry(5, at(11, 16, 0, 5)),
            entry(4, at(11, 15, 23, 59)),
            entry(3, at(11, 13, 9)), entry(2, at(11, 13, 8)),
            entry(1, at(12, 31, 18, year: 2025)),
        ]
        let lines = DictationPage.lines(entries, now: at(11, 16, 18), calendar: calendar)
        #expect(shown(lines) == ["Today", "6", "5", "Yesterday", "4", "13 November (Friday)", "3", "2", "31 December 2025 (Wednesday)", "1"])
        #expect(Set(lines.map(\.id)).count == lines.count)
    }

    // Dictations look design §4: the title's counts, and the day's rounded group.
    @Test func eachDaySaysWhetherItIsTodayAndCountsItsDictationsAndWords() {
        let entries = [entry(4, at(11, 16, 14), words: 7), entry(3, at(11, 16, 9), words: 1), entry(2, at(11, 16, 8), words: 42),
                       entry(1, at(11, 15, 9), words: 1)]
        #expect(days(DictationPage.lines(entries, now: at(11, 16, 18), calendar: calendar)) == [
            .init(title: "Today", isToday: true, dictations: 3, words: 50),
            .init(title: "Yesterday", isToday: false, dictations: 1, words: 1),
        ])
        #expect(DictationPage.Day(title: "Today", isToday: true, dictations: 3, words: 50).counts == "3 dictations · 50 words")
        #expect(DictationPage.Day(title: "Today", isToday: true, dictations: 1, words: 1).counts == "1 dictation · 1 word")
    }

    @Test func eachRowKnowsWhetherItIsTheFirstOrTheLastOfItsDay() {
        let entries = [entry(4, at(11, 16, 14)), entry(3, at(11, 16, 9)), entry(2, at(11, 16, 0, 0)), entry(1, at(11, 15, 9))]
        let lines = DictationPage.lines(entries, now: at(11, 16, 18), calendar: calendar)
        #expect(rows(lines).map { [$0.first, $0.last] } == [[true, false], [false, false], [false, true], [true, true]])
        #expect(shown(lines) == ["Today", "4", "3", "2", "Yesterday", "1"]) // midnight is the day's first moment
    }

    @Test func aRowSaysItsAppAndWordsAndTheTimeIsApart() {
        let lines = DictationPage.lines([entry(2, at(11, 16, 14, 2)), entry(1, at(11, 16, 9, 5), app: nil, words: 1)],
                                        now: at(11, 16, 18), calendar: calendar)
        #expect(rows(lines).map(\.detail) == ["Slack · 7 words", "1 word"])
        #expect(DictationPage.clock(calendar: calendar).string(from: at(11, 16, 9, 5)) == "09:05")
    }

    @Test func noEntriesNoLines() {
        #expect(DictationPage.lines([], now: at(11, 16), calendar: calendar).isEmpty)
    }

    @Test func whenIsTheTimeTodayAndTheDateBefore() {
        #expect(DictationPage.when(at(11, 16, 14, 2), now: at(11, 16, 18), calendar: calendar) == "14:02")
        #expect(DictationPage.when(at(11, 5, 9, 1), now: at(11, 16, 18), calendar: calendar) == "05.11 09:01")
    }

    @Test func datesAreGregorianWhateverTheCalendar() {
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = calendar.timeZone
        let lines = DictationPage.lines([entry(1, at(12, 31, 18, year: 2025))], now: at(11, 16, 18), calendar: buddhist)
        #expect(shown(lines) == ["31 December 2025 (Wednesday)", "1"])
    }

    @Test func keptSaysHowLongHistoryStays() {
        #expect(DictationPage.kept(days: 0) == "Kept forever")
        #expect(DictationPage.kept(days: 1) == "Kept for 1 day")
        #expect(DictationPage.kept(days: 30) == "Kept for 30 days")
    }
}
