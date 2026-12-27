import Foundation

/// The language Shepit speaks (interface language design §4): `interfaceLanguage` in settings.json. A note's own words
/// and the speech languages don't follow it.
public enum InterfaceLanguage: String, CaseIterable, Sendable {
    /// `system` is Same as macOS: Ukrainian when macOS's first language for Shepit is, English otherwise.
    case system, en, uk

    /// What Shepit started with: `main.swift` sets it before any string is looked up.
    @MainActor public static var launched = InterfaceLanguage.system
    /// The languages macOS is set to, kept by `main.swift` before it puts Shepit's own over them.
    @MainActor public static var macOS: [String] = []

    /// The setting as `settings.json` has it, read raw: the first string looked up fixes the language for the whole run,
    /// and the settings' own checks speak in looked-up strings. A file that can't be read, or a wrong value, is `.system`.
    public static func read(settingsData data: Data?) -> InterfaceLanguage {
        let file = data.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
        return (file?["interfaceLanguage"] as? String).flatMap(Self.init(rawValue:)) ?? .system
    }

    /// Ukrainian when Shepit speaks it, otherwise English, for dates and decimals, so a number and the words around it
    /// are one language. Read once: the language is set before anything is shown and stays for the run.
    public static let shownLocale = Bundle.main.localizations.contains("uk") && Bundle.main.preferredLocalizations.first == "uk"
        ? Locale(identifier: "uk") : Locale(identifier: "en_US_POSIX")

    /// The process's language list for this choice. Same as macOS looks only at the first of `macOS`, its list or
    /// Shepit's line in Language & Region: Ukrainian further down still gives English (the author, 2026-12-14).
    public func languages(macOS: [String]) -> [String] {
        guard self == .system else { return [rawValue] }
        return [macOS.first.flatMap { Locale(identifier: $0).language.languageCode?.identifier } == "uk" ? "uk" : "en"]
    }

    /// Why Restart Shepit has to wait (interface language design §4.3); nil when it can run.
    public static func restartBlocked(_ snapshot: AppSnapshot) -> String? {
        if snapshot.state != .idle { return String(localized: "Restart once the dictation ends") }
        if snapshot.meeting?.state.isActive == true { return String(localized: "Restart once the meeting transcript is finished") }
        return nil
    }
}
