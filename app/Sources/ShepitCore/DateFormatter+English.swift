import Foundation

extension DateFormatter {
    /// English dates in the calendar's time zone, whatever the Mac's language: for data (file names, a note's headers).
    static func english(_ format: String, _ calendar: Calendar) -> DateFormatter {
        shown(format, calendar, locale: Locale(identifier: "en_US_POSIX"))
    }

    /// Dates as the window and the menu show them, in the interface language (interface language design §5.4).
    static func shown(_ format: String, _ calendar: Calendar, locale: Locale = InterfaceLanguage.shownLocale) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = locale
        // Gregorian whatever the Mac's calendar, so a year is 2026, not 2569.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        formatter.calendar = gregorian
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = format
        return formatter
    }

    /// `string(from:)` with its first letter raised, for a date that is a title: «Грудень 2026».
    func title(from date: Date) -> String {
        let text = string(from: date)
        return text.prefix(1).uppercased() + text.dropFirst()
    }
}

extension InterfaceLanguage {
    /// Ukrainian when Shepit speaks it, otherwise English, so a date and the words around it are one language. Read once:
    /// the language is set before anything is shown and stays for the run.
    public static let shownLocale = Bundle.main.localizations.contains("uk") && Bundle.main.preferredLocalizations.first == "uk"
        ? Locale(identifier: "uk") : Locale(identifier: "en_US_POSIX")
}
