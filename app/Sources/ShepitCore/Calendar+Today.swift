import Foundation

extension Calendar {
    /// The starts of today and yesterday, for the lists' Today and Yesterday.
    func todayAndYesterday(_ now: Date) -> (today: Date, yesterday: Date) {
        let today = startOfDay(for: now)
        // startOfDay again: where summer time starts at midnight, a day back from today's start isn't yesterday's start.
        return (today, startOfDay(for: date(byAdding: .day, value: -1, to: today) ?? today))
    }
}
