import Foundation

/// What Shepit does when a call of an app starts (settings review design §7): start a transcript on its own, offer
/// one, or nothing.
public enum CallMode: String, CaseIterable, Sendable {
    case auto, offer, off

    public var title: String {
        switch self {
        case .auto: String(localized: "Auto")
        case .offer: String(localized: "Offer")
        case .off: String(localized: "Off")
        }
    }

    /// What the choice does, under it in Settings.
    public func about(autoStartSeconds: Int) -> String {
        switch self {
        case .auto: String(localized: "Starts a transcript on its own after \(autoStartSeconds) s", comment: "not a count: s is seconds")
        case .offer: String(localized: "Shows a panel with the call's name and a Start button")
        case .off: String(localized: "Does nothing")
        }
    }
}

/// A rule by meeting name: the first of an app's rules that matches the call's name decides instead of the app's choice.
public struct CallRule: Hashable, Sendable {
    public enum Match: String, CaseIterable, Sendable {
        case contains, `is`

        /// Its name in Settings; the raw value is what settings.json keeps.
        public var title: String { self == .contains ? String(localized: "contains") : String(localized: "is") }
    }

    public var app: CallApp
    public var match: Match
    /// Empty matches nothing.
    public var text: String
    public var then: CallMode
    /// The meeting's language; nil is the app's (meeting languages spec §5).
    public var language: String?

    public init(app: CallApp, match: Match, text: String, then: CallMode, language: String? = nil) {
        self.app = app
        self.match = match
        self.text = text
        self.then = then
        self.language = language
    }

    /// Case and the spaces around the name don't count.
    func matches(_ name: String) -> Bool {
        let text = text.trimmingCharacters(in: .whitespaces), name = name.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return false }
        switch match {
        case .contains: return name.range(of: text, options: .caseInsensitive) != nil
        case .is: return name.caseInsensitiveCompare(text) == .orderedSame
        }
    }

    /// A rule as `callRules` keeps it; nil when it isn't one.
    init?(file value: Any) {
        guard let rule = value as? [String: Any],
              let app = (rule["app"] as? String).flatMap(CallApp.init(rawValue:)),
              let match = (rule["match"] as? String).flatMap(Match.init(rawValue:)),
              let text = rule["text"] as? String,
              let then = (rule["then"] as? String).flatMap(CallMode.init(rawValue:)) else { return nil }
        let language = rule["language"] as? String
        guard rule["language"] == nil || Settings.languages.contains(where: { $0.value == language }) else { return nil }
        self.init(app: app, match: match, text: text, then: then, language: language)
    }
}

extension Settings {
    /// The app's choice; an app missing from `callModes` is Off (settings read from a file have every app).
    public func callMode(for app: CallApp) -> CallMode { callModes[app] ?? .off }

    /// The choice every app has; nil when they differ.
    public var callModeForAll: CallMode? {
        let modes = Set(CallApp.allCases.map(callMode))
        return modes.count == 1 ? modes.first : nil
    }

    /// Whether the app's choice can turn on the call's name: it has a rule with some text.
    public func hasCallRules(for app: CallApp) -> Bool {
        callRules.contains { $0.app == app && !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    /// What a call of `app` named `name` gets: an app set to Off ignores its rules; else its first rule that matches
    /// the name, else the app's choice.
    public func callChoice(app: CallApp, name: String?) -> CallMode {
        let mode = callMode(for: app)
        guard mode != .off else { return mode }
        return firstRule(app: app, name: name)?.then ?? mode
    }

    /// The language a meeting of a call of `app` named `name` starts in, unless one is picked for it (meeting languages
    /// spec §5): with Language for each meeting on, its first matching rule's, else the app's, else the main one. An app
    /// set to Off ignores its rules but keeps its language.
    public func callLanguage(app: CallApp?, name: String?) -> String {
        guard languageForEachMeeting, let app else { return meetingLanguage }
        let rule = callMode(for: app) == .off ? nil : firstRule(app: app, name: name)
        return rule?.language ?? callLanguages[app] ?? meetingLanguage
    }

    /// The app's first rule that matches the name; it decides both the choice and the language.
    private func firstRule(app: CallApp, name: String?) -> CallRule? {
        guard let name else { return nil }
        return callRules.first { $0.app == app && $0.matches(name) }
    }

    /// `callModes` as the file keeps it; nil when it isn't one.
    static func callModes(file value: Any) -> [CallApp: CallMode]? {
        byApp(file: value) { ($0 as? String).flatMap(CallMode.init(rawValue:)) }
    }

    /// `callLanguages` as the file keeps it; nil when it isn't one.
    static func callLanguages(file value: Any) -> [CallApp: String]? {
        byApp(file: value) { value in (value as? String).flatMap { language in languages.contains { $0.value == language } ? language : nil } }
    }

    /// An object from an app to a value `read` accepts; nil when it isn't one.
    private static func byApp<Value>(file value: Any, _ read: (Any) -> Value?) -> [CallApp: Value]? {
        guard let values = value as? [String: Any] else { return nil }
        var result: [CallApp: Value] = [:]
        for (app, value) in values {
            guard let app = CallApp(rawValue: app), let value = read(value) else { return nil }
            result[app] = value
        }
        return result
    }

    /// `callRules` as the file keeps it; nil when it isn't one.
    static func callRules(file value: Any) -> [CallRule]? {
        guard let rules = value as? [Any] else { return nil }
        let result = rules.compactMap(CallRule.init(file:))
        return result.count == rules.count ? result : nil
    }
}
