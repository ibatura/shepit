import Foundation

public enum EngineID: String, CaseIterable, Sendable {
    case whisperkit
    case whispercpp
    case parakeet
    case apple
}

public struct EngineChoice: Equatable, Hashable, Sendable {
    public var engine: EngineID
    public var model: String

    public init(engine: EngineID, model: String) {
        self.engine = engine
        self.model = model
    }
}

public enum EngineTask: String, CaseIterable, Sendable {
    case dictation
    case preview
    case meetings

    /// The job's name, in Engines and models and on Home.
    public var title: String {
        switch self {
        case .dictation: String(localized: "Dictation")
        case .preview: String(localized: "Live draft")
        case .meetings: String(localized: "Meetings")
        }
    }
}

public struct Hotkey: Equatable, Sendable {
    public var mods: [String]
    public var key: String

    public init(mods: [String], key: String) {
        self.mods = mods
        self.key = key
    }

    /// The same key with the same modifiers, whatever the modifiers' order or the key name's case
    /// (`KeyNames` reads names in any case).
    public func sameKeys(as other: Hotkey) -> Bool {
        key.lowercased() == other.key.lowercased() && Set(mods) == Set(other.mods)
    }
}

/// The accent colours Shepit offers; `system` follows macOS.
public enum AccentColor: String, CaseIterable, Sendable {
    case system, blue, purple, pink, red, orange, yellow, green, graphite

    /// Its name for VoiceOver; the raw value is what settings.json keeps.
    public var title: String {
        switch self {
        case .system: String(localized: "Same as macOS")
        case .blue: String(localized: "Blue")
        case .purple: String(localized: "Purple")
        case .pink: String(localized: "Pink")
        case .red: String(localized: "Red")
        case .orange: String(localized: "Orange")
        case .yellow: String(localized: "Yellow")
        case .green: String(localized: "Green")
        case .graphite: String(localized: "Graphite")
        }
    }

    /// macOS's number for the colour (the per-app `AppleAccentColor` preference); nil follows macOS.
    public var code: Int? {
        switch self {
        case .system: nil
        case .graphite: -1
        case .red: 0
        case .orange: 1
        case .yellow: 2
        case .green: 3
        case .blue: 4
        case .purple: 5
        case .pink: 6
        }
    }
}

/// The dictation panel's look (dictation look design §7). An older file's other keys (width, colours, texts…) are
/// no longer read.
public struct OverlayStyle: Equatable, Sendable {
    /// "bottom", "top" or "center".
    public var position: String
    public var showTimer: Bool
    /// "card" or "minimal" (dictation look design §5).
    public var look: String

    public init(position: String, showTimer: Bool, look: String) {
        self.position = position
        self.showTimer = showTimer
        self.look = look
    }

    public static let defaults = OverlayStyle(position: "bottom", showTimer: true, look: "card")
}

public struct Settings: Equatable, Sendable {
    public var mode: String
    public var hotkey: Hotkey
    public var cancelKey: String
    public var language: String
    public var stylePrompt: String
    public var refocusOriginalApp: Bool
    public var restoreClipboard: Bool
    public var sounds: Bool
    public var maxRecordingSeconds: Int
    public var idleUnloadMinutes: Int
    public var overlay: Bool
    public var livePreview: Bool
    public var overlayStyle: OverlayStyle
    public var historyMenuItems: Int
    public var addWordHotkey: Hotkey
    public var microphone: String
    public var saveHistory: Bool
    public var historyDays: Int
    public var failedAudioHours: Int
    public var engines: [EngineTask: EngineChoice]
    public var launchAtLogin: Bool
    public var typingSpeedWpm: Int
    public var collectStats: Bool
    /// Where every SQLite database goes (dictations, meetings, statistics); read once at launch.
    public var databasesFolder: String
    public var meetingsFolder: String
    public var meetingFileName: String
    public var meetingAskTitle: Bool
    public var meetingBlocksDictation: Bool
    /// Meetings take dictation's style prompt, terms and replace rules (`MeetingDictionary`).
    public var meetingDictionary: Bool
    public var meetingMyName: String
    /// The main meeting language: for every meeting with the switch below off, else for those no call app or rule
    /// gives a language (`callLanguage(app:name:)`).
    public var meetingLanguage: String
    /// Language for each meeting: call apps and rules can have a language, and each meeting's can be picked (meeting
    /// languages spec §4).
    public var languageForEachMeeting: Bool
    /// The time on each line of new notes: "clock", "both", "start" (`MeetingNote.LineTime`).
    public var meetingLineTime: String
    /// Seconds until the offer panel hides; 0 keeps it until a button is pressed.
    public var callOfferSeconds: Int
    public var callAutoStartSeconds: Int
    public var callAutoStopSeconds: Int
    /// Each app's choice; an app missing from it is Off. A file's `callModes` that doesn't name an app reads it as Offer; an old
    /// file's `callApps`, `callOffer` and `callAutoStart` are read into it, and an app not in its `callApps` is Off (settings
    /// review design §7.2, Slack calls design §2.1).
    public var callModes: [CallApp: CallMode]
    /// Each app's language; an app missing from it has the main language. Used only with `languageForEachMeeting`.
    public var callLanguages: [CallApp: String]
    /// The browsers of Google Meet's calls by bundle ID: a supported one only while it is off, an added one on or off
    /// (`browsersOn`).
    public var callBrowsers: [String: Bool]
    /// Rules by meeting name, in order (`callChoice(app:name:)`).
    public var callRules: [CallRule]
    /// Light or dark for the window, the call panels and the dialogs: "system", "light", "dark".
    public var theme: String
    /// The language Shepit speaks: "system" (Same as macOS), "en" or "uk" (`InterfaceLanguage`); it takes effect at launch.
    public var interfaceLanguage: String
    public var accentColor: AccentColor
    /// Keep a voice sample per transcript line and recognise people by voice (voices design §4); biometric, off by default.
    public var rememberVoices: Bool
    /// Starts or stops a meeting transcript; nil = no shortcut.
    public var meetingHotkey: Hotkey?

    public static let callAppNames = CallApp.allCases.map(\.rawValue)

    /// A value of a setting with a fixed list, and its title in the pickers and the menu.
    public typealias Choice = (value: String, title: String)
    /// `mode`, in the pickers' order.
    public static let modes: [Choice] = [("toggle", String(localized: "Toggle")), ("hold", String(localized: "Hold to talk"))]
    /// `language` and `meetingLanguage`.
    public static let languages: [Choice] = [("uk", String(localized: "Ukrainian")), ("en", String(localized: "English")), ("auto", String(localized: "Auto-detect"))]
    /// "English" for "en"; a value that is none of `languages` as it is.
    public static func languageTitle(_ value: String) -> String { languages.first { $0.value == value }?.title ?? value }
    public static let lineTimes: [Choice] = [("clock", String(localized: "Clock (14:05:12)")), ("start", String(localized: "From the start (00:00:12)")),
                                             ("both", String(localized: "Clock and from the start (14:05:12 · 00:00:12)"))]
    public static let themes: [Choice] = [("system", String(localized: "Same as macOS")), ("light", String(localized: "Light")), ("dark", String(localized: "Dark"))]
    /// `interfaceLanguage`: English and Українська each in its own language, so either is found in both interfaces.
    public static let interfaceLanguages: [Choice] = [("system", String(localized: "Same as macOS")), ("en", "English"), ("uk", "Українська")]

    public init(
        mode: String,
        hotkey: Hotkey,
        cancelKey: String,
        language: String,
        stylePrompt: String,
        refocusOriginalApp: Bool,
        restoreClipboard: Bool,
        sounds: Bool,
        maxRecordingSeconds: Int,
        idleUnloadMinutes: Int,
        overlay: Bool,
        livePreview: Bool,
        overlayStyle: OverlayStyle,
        historyMenuItems: Int,
        addWordHotkey: Hotkey,
        microphone: String,
        saveHistory: Bool,
        historyDays: Int,
        failedAudioHours: Int,
        engines: [EngineTask: EngineChoice],
        launchAtLogin: Bool,
        typingSpeedWpm: Int,
        collectStats: Bool,
        databasesFolder: String = "~/.local/share/dictation",
        meetingsFolder: String = "~/.local/share/dictation/meetings",
        meetingFileName: String = "{date} {time} {title}",
        meetingAskTitle: Bool = true,
        meetingBlocksDictation: Bool = false,
        meetingDictionary: Bool = true,
        meetingMyName: String = "",
        meetingLanguage: String = "auto",
        languageForEachMeeting: Bool = false,
        meetingLineTime: String = "clock",
        callOfferSeconds: Int = 15,
        callAutoStartSeconds: Int = 5,
        callAutoStopSeconds: Int = 10,
        callModes: [CallApp: CallMode] = Dictionary(uniqueKeysWithValues: CallApp.allCases.map { ($0, .offer) }),
        callLanguages: [CallApp: String] = [:],
        callBrowsers: [String: Bool] = [:],
        callRules: [CallRule] = [],
        theme: String = "system",
        interfaceLanguage: String = "system",
        accentColor: AccentColor = .system,
        rememberVoices: Bool = false,
        meetingHotkey: Hotkey? = nil
    ) {
        self.mode = mode
        self.hotkey = hotkey
        self.cancelKey = cancelKey
        self.language = language
        self.stylePrompt = stylePrompt
        self.refocusOriginalApp = refocusOriginalApp
        self.restoreClipboard = restoreClipboard
        self.sounds = sounds
        self.maxRecordingSeconds = maxRecordingSeconds
        self.idleUnloadMinutes = idleUnloadMinutes
        self.overlay = overlay
        self.livePreview = livePreview
        self.overlayStyle = overlayStyle
        self.historyMenuItems = historyMenuItems
        self.addWordHotkey = addWordHotkey
        self.microphone = microphone
        self.saveHistory = saveHistory
        self.historyDays = historyDays
        self.failedAudioHours = failedAudioHours
        self.engines = engines
        self.launchAtLogin = launchAtLogin
        self.typingSpeedWpm = typingSpeedWpm
        self.collectStats = collectStats
        self.databasesFolder = databasesFolder
        self.meetingsFolder = meetingsFolder
        self.meetingFileName = meetingFileName
        self.meetingAskTitle = meetingAskTitle
        self.meetingBlocksDictation = meetingBlocksDictation
        self.meetingDictionary = meetingDictionary
        self.meetingMyName = meetingMyName
        self.meetingLanguage = meetingLanguage
        self.languageForEachMeeting = languageForEachMeeting
        self.meetingLineTime = meetingLineTime
        self.callOfferSeconds = callOfferSeconds
        self.callAutoStartSeconds = callAutoStartSeconds
        self.callAutoStopSeconds = callAutoStopSeconds
        self.callModes = callModes
        self.callLanguages = callLanguages
        self.callBrowsers = callBrowsers
        self.callRules = callRules
        self.theme = theme
        self.interfaceLanguage = interfaceLanguage
        self.accentColor = accentColor
        self.rememberVoices = rememberVoices
        self.meetingHotkey = meetingHotkey
    }

    /// Why the hotkey `key` can't have these keys ("That is the dictation hotkey"); nil when no other hotkey has them.
    /// The cancel key counts too: it is registered while a dictation records.
    public func hotkeyClash(_ keys: Hotkey, for key: String) -> String? {
        let hotkeys: [(key: String, hotkey: Hotkey?, clash: String.LocalizationValue)] = [
            ("hotkey", hotkey, "That is the dictation hotkey"), ("addWordHotkey", addWordHotkey, "That is the add-word hotkey"),
            ("meetingHotkey", meetingHotkey, "That is the meeting transcript hotkey"),
            ("cancelKey", Hotkey(mods: [], key: cancelKey), "That is the cancel key"),
        ]
        return hotkeys.first { $0.key != key && $0.hotkey?.sameKeys(as: keys) == true }.map { String(localized: $0.clash) }
    }

    /// The engine set for a task; the default one when the file names none.
    public func engine(for task: EngineTask) -> EngineChoice {
        engines[task] ?? Settings.defaults.engines[task]!
    }

    /// `meetingsFolder` with a leading `~/` expanded.
    public func meetingsFolderURL(home: URL) -> URL {
        Self.folder(meetingsFolder, home: home)
    }

    /// `databasesFolder` with a leading `~/` expanded.
    public func databasesFolderURL(home: URL) -> URL {
        Self.folder(databasesFolder, home: home)
    }

    private static func folder(_ path: String, home: URL) -> URL {
        path.hasPrefix("~/")
            ? home.appending(path: String(path.dropFirst(2)), directoryHint: .isDirectory)
            : URL(fileURLWithPath: path, isDirectory: true)
    }

    /// A draft is made and shown: Live draft is on and the panel is the card (dictation look design §5).
    public var liveDraft: Bool { livePreview && overlayStyle.look == "card" }

    /// Label for the microphone stream: `meetingMyName`, else the macOS account full name; on one line, as the note's
    /// headers write it, so you are the same person in the note and in the store.
    public func myName(fullName: String = NSFullUserName()) -> String {
        let own = MeetingNote.oneLine(meetingMyName)
        if !own.isEmpty { return own }
        let full = MeetingNote.oneLine(fullName)
        return full.isEmpty ? Self.unnamed : full
    }

    /// The microphone's label with no name to give; notes written before 0.11 said "Я" (interface language design §6).
    public static let unnamed = "Me"

    public static let defaults = Settings(
        mode: "toggle",
        hotkey: Hotkey(mods: ["alt"], key: "space"),
        cancelKey: "escape",
        language: "uk",
        stylePrompt: "Сьогодні я відкрив pull request у GitHub, задеплоїв сервіс у Kubernetes і оновив README.",
        refocusOriginalApp: true,
        restoreClipboard: true,
        sounds: true,
        maxRecordingSeconds: 300,
        idleUnloadMinutes: 0,
        overlay: true,
        livePreview: true,
        overlayStyle: .defaults,
        historyMenuItems: 10,
        addWordHotkey: Hotkey(mods: ["ctrl", "alt"], key: "d"),
        microphone: "",
        saveHistory: true,
        historyDays: 0,
        failedAudioHours: 24,
        engines: [
            .dictation: EngineChoice(engine: .whispercpp, model: "large-v3-turbo"),
            .preview: EngineChoice(engine: .whispercpp, model: "large-v3-turbo"),
            .meetings: EngineChoice(engine: .whispercpp, model: "large-v3-turbo")
        ],
        launchAtLogin: true,
        typingSpeedWpm: 40,
        collectStats: true
    )
}
