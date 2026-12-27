import Foundation

/// What the app can be asked to do: from the menu, the window and the meeting hotkey.
public enum AppAction: Equatable, Sendable {
    /// The dictation language.
    case setLanguage(String)
    case setMeetingLanguage(String)
    /// The running transcript's language, from now on, and its call's (meeting languages spec §6).
    case setThisMeetingLanguage(String)
    case addToDictionary
    case openWindow
    case openSettings
    /// Settings → Engines and models, where a missing model is downloaded.
    case openModels
    /// The first-run setup, on its first page (first-run wizard design §7.2).
    case openSetup
    /// Every model the settings need and this Mac lacks (`AppSnapshot.missing`); after a break it goes on.
    case downloadModels
    case cancelDownload
    case reloadConfig
    case clearHistory
    case copyText(String)
    case grantAccessibility
    case grantMicrophone
    case startMeeting
    /// Start for the call the app has noticed (`CallOffer.current`): with its name, no dialog, as its offer does.
    case startCall
    case stopMeeting
    case openMeetingsFolder
    /// About Shepit: macOS's About panel with the version and the build's commit.
    case about
    case quit
    /// Restart Shepit, to speak the interface language just chosen (interface language design §4.3).
    case restart
}

/// The app's state as the menu, its title and the window show it, gathered by the app (`AppHost.snapshot`).
public struct AppSnapshot: Sendable {
    public var state: ControllerState = .idle
    public var load: LoadState = .loaded
    public var settings: Settings = .defaults
    public var downloaded: [EngineChoice] = []
    public var configErrors: [String] = []
    /// What is wrong with any of the hotkeys.
    public var hotkeyProblem: String?
    public var dictationHotkeyRefused = false
    public var now = Date()
    /// The meetings' voice and speaker detection models on this Mac.
    public var meetingModels: [MeetingModel] = MeetingModel.allCases
    /// The download that runs, or why the last one stopped.
    public var download: ModelDownload?
    /// False in a developer's build without the models' list.
    public var canDownload = true
    public var accessibilityGranted = true
    public var microphoneDenied = false
    /// macOS lists Shepit under Microphone only once it has asked (known bugs design §7).
    public var microphoneNotAsked = false
    /// The transcript being recorded or finished; nil when none runs.
    public var meeting: LiveMeeting?
    /// A call that runs now and is not recorded.
    public var call: CallOffer.Current?
    /// The newest history entries, newest first: enough for Home and for Recent (`historyMenuItems`).
    public var history: [DictationStore.Entry] = []
    /// The newest listed meetings, newest first: enough for Home.
    public var recentMeetings: [MeetingStore.Meeting] = []

    public init() {}

    /// The jobs whose models are needed. The live draft's counts only while a draft is made: Live draft on, with the card
    /// (dictation look design §5).
    var jobs: [EngineTask] { EngineTask.allCases.filter { $0 != .preview || settings.liveDraft } }

    /// The models the settings need and this Mac lacks, each once (first-run wizard design §6). Without Apple Speech on a
    /// macOS that has none: there is nothing to download.
    public var missing: [DownloadItem] {
        var items: [DownloadItem] = []
        for engine in jobs.map(settings.engine(for:)) where engine.engine != .apple && !downloaded.contains(engine) && !items.contains(.engine(engine)) {
            items.append(.engine(engine))
        }
        return items + MeetingModel.allCases.filter { !meetingModels.contains($0) }.map(DownloadItem.meeting)
    }

    public var dictationModelMissing: Bool { missing.contains(.engine(settings.engine(for: .dictation))) }

    /// Dictation can't work yet: the setup says what is missing (first-run wizard design §6).
    public var setupUnfinished: Bool { dictationModelMissing || microphoneNotAsked }

    /// "40%" while dictation's model is on its way, the models downloaded with it counted in.
    var dictationModelPercent: String? { isDownloading(.engine(settings.engine(for: .dictation))) ? download?.percent : nil }

    func isDownloading(_ item: DownloadItem) -> Bool { download?.isRunning == true && download?.items.contains(item) == true }

    /// What the dictation hotkey says in place of recording without a model; nil when there is one.
    public var dictationBlocked: String? {
        guard dictationModelMissing else { return nil }
        return dictationModelPercent.map { String(localized: "The speech model is still downloading: \($0)") }
            ?? String(localized: "The speech model isn't downloaded yet: open Shepit to finish setting up")
    }

    /// nil when a meeting can start; else what to download first.
    public var meetingMissing: String? {
        Self.meetingMissing(engine: downloaded.contains(settings.engine(for: .meetings)), voiceDetection: meetingModels.contains(.vad))
    }

    /// The models a transcript waits for are all on their way.
    var meetingModelsComing: Bool {
        let engine = settings.engine(for: .meetings)
        let needed = [downloaded.contains(engine) ? nil : DownloadItem.engine(engine), meetingModels.contains(.vad) ? nil : .meeting(.vad)].compactMap { $0 }
        return !needed.isEmpty && needed.allSatisfy(isDownloading)
    }

    /// Why a transcript didn't start, where no button is at hand (the panel); nil when it can.
    public var meetingBlocked: String? {
        guard let missing = meetingMissing else { return nil }
        if meetingModelsComing { return String(localized: "wait until the model is downloaded") }
        return setupUnfinished ? String(localized: "open Shepit to finish setting up") : missing
    }

    /// A meeting needs its engine's model and voice detection; speaker detection only names the voices.
    public static func meetingMissing(engine: Bool, voiceDetection: Bool) -> String? {
        engine && voiceDetection ? nil : String(localized: "download the model in Settings")
    }
}

/// The transcript being recorded, as the menu, Home and the Meetings section show it (Meetings design §7), from the session's memory.
public struct LiveMeeting: Equatable, Sendable {
    public var state: MeetingState
    /// Its name; nil when it has none.
    public var title: String?
    /// The app it was started for; nil when unknown.
    public var app: CallApp?
    /// The language its phrases are recognised in; nil with Language for each meeting off.
    public var language: String?
    /// Words recognized so far on both sides.
    public var words: Int
    /// nil while the call app's mute button can't be read.
    public var muted: Bool?
    /// The entries written so far, with their live labels; `line` is the entry's index. Empty unless the window shows them.
    public var entries: [MeetingNote.Entry]
    /// The note being written: Add notes… and Locate note… leave it alone until it is finished.
    public var note: String?

    public init(state: MeetingState, title: String? = nil, app: CallApp? = nil, language: String? = nil, words: Int = 0, muted: Bool? = nil,
                entries: [MeetingNote.Entry] = [], note: String? = nil) {
        self.state = state
        self.title = title
        self.app = app
        self.language = language
        self.words = words
        self.muted = muted
        self.entries = entries
        self.note = note
    }
}
