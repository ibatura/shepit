import Foundation

/// What the window's Home section shows (window shell design §5, settings review design §5), as data: a status page.
public struct Home: Equatable, Sendable {
    public struct Button: Equatable, Sendable {
        public var title: String
        /// nil: the button is off.
        public var action: AppAction?
    }

    public struct Warning: Equatable, Sendable {
        public var text: String
        public var detail: String?
        /// nil: nothing to press.
        public var button: Button?
    }

    public struct MeetingRow: Equatable, Sendable {
        /// A transcript is being recorded: the red dot and a red button.
        public var recording = false
        public var title: String
        public var hint: String?
        public var button: Button?
    }

    /// The sidebar's card while a transcript runs: "Recording 12:34" over "Weekly sync · Teams".
    public struct Card: Equatable, Sendable {
        public var headline, detail: String
    }

    public struct Dictation: Equatable, Sendable {
        /// "14:02 · Slack".
        public var text, detail: String
        /// For its icon.
        public var appBundleID: String?
    }

    /// A listed meeting; a click opens it in Meetings.
    public struct Meeting: Equatable, Sendable, Identifiable {
        public var id: Int
        /// "Teams · 45 min".
        public var title, detail: String
    }

    public var status: String
    /// Needs attention: shown only while something is wrong.
    public var warnings: [Warning]
    public var meeting: MeetingRow
    public var card: Card?
    public var dictations: [Dictation]
    /// Shown in place of the list when it is empty.
    public var noDictations: String
    /// Empty: no Recent meetings at all.
    public var meetings: [Meeting]
}

public enum HomeModel {
    /// How many of the last dictations, and of the last meetings, Home lists.
    public static let recentCount = 10

    public static func build(_ view: AppSnapshot) -> Home {
        Home(status: view.statusLine, warnings: warnings(view), meeting: meeting(view), card: card(view),
             dictations: view.history.prefix(recentCount).map {
                 Home.Dictation(text: $0.text, detail: [DictationPage.when($0.time, now: view.now), $0.appName].compactMap { $0 }.joined(separator: " · "),
                                appBundleID: $0.appBundleID)
             },
             noDictations: view.settings.saveHistory ? String(localized: "No dictations yet") : String(localized: "History is off (Settings → History and privacy)"),
             meetings: view.recentMeetings.prefix(recentCount).map {
                 Home.Meeting(id: $0.id, title: MeetingPage.title($0.title, $0.app),
                              detail: [$0.app.map(CallApp.title(of:)), MeetingPage.minutes($0.duration)].compactMap { $0 }.joined(separator: " · "))
             })
    }

    private static func warnings(_ view: AppSnapshot) -> [Home.Warning] {
        var warnings = view.hotkeyProblem.map { [Home.Warning(text: $0)] } ?? []
        let missing = missingModels(view)
        if view.setupUnfinished {
            warnings.append(Home.Warning(text: String(localized: "Shepit isn't ready yet"), detail: unfinished(view),
                                         button: Home.Button(title: String(localized: "Finish setting up"), action: .openSetup)))
        } else {
            if !view.accessibilityGranted {
                warnings.append(Home.Warning(text: String(localized: "Accessibility not granted (needed to paste)"),
                                             button: Home.Button(title: String(localized: "Allow…"), action: .grantAccessibility)))
            }
            if view.microphoneDenied {
                warnings.append(Home.Warning(text: String(localized: "Microphone access denied"),
                                             button: Home.Button(title: String(localized: "Open System Settings"), action: .grantMicrophone)))
            }
            if !missing.models.isEmpty {
                warnings.append(Home.Warning(text: String(localized: "Not downloaded: \(missing.models.joined(separator: ", "))"),
                                             button: Home.Button(title: String(localized: "Download…"), action: .openModels)))
            }
        }
        if !missing.apple.isEmpty {
            warnings.append(Home.Warning(text: String(localized: "Apple Speech needs macOS 26 (\(missing.apple.joined(separator: ", ")))"),
                                         button: Home.Button(title: String(localized: "Choose another…"), action: .openModels)))
        }
        return warnings
    }

    /// What the setup's first page still waits for: its rows without a tick, in a line.
    private static func unfinished(_ view: AppSnapshot) -> String {
        let percent = view.missing.contains(where: view.isDownloading) ? view.download?.percent : nil
        return [
            view.missing.isEmpty ? nil : percent.map { String(localized: "The speech model is downloading: \($0)") } ?? String(localized: "The speech model isn't downloaded"),
            view.microphoneNotAsked || view.microphoneDenied ? String(localized: "The microphone isn't allowed") : nil,
            view.accessibilityGranted ? nil : String(localized: "Accessibility isn't allowed"),
        ].compactMap { $0 }.joined(separator: " · ")
    }

    /// Each missing model once with its jobs ("whisper.cpp large-v3 (Dictation, Live draft)", "Silero VAD (Voice detection)"),
    /// and the jobs given to Apple Speech on a macOS without it, which has nothing to download.
    private static func missingModels(_ view: AppSnapshot) -> (models: [String], apple: [String]) {
        func titles(_ engine: EngineChoice) -> [String] { view.jobs.filter { view.settings.engine(for: $0) == engine }.map(\.title) }
        let models = view.missing.map { item in
            switch item {
            case .engine(let choice): "\(item.title) (\(titles(choice).joined(separator: ", ")))"
            case .meeting(let model): "\(item.title) (\(model.job))"
            }
        }
        let apple = view.jobs.filter { view.settings.engine(for: $0).engine == .apple && !view.downloaded.contains(view.settings.engine(for: $0)) }
        return (models, apple.map(\.title))
    }

    /// Why Start transcript is off, by the button that is above it on the page; nil when it is on.
    private static func startMissing(_ view: AppSnapshot) -> String? {
        guard let missing = view.meetingMissing else { return nil }
        let engine = view.settings.engine(for: .meetings)
        if engine.engine == .apple, !view.downloaded.contains(engine) { return String(localized: "To start a transcript, \(missing)") } // no Download… cures it
        let models = view.missing.filter { [.engine(engine), .meeting(.vad)].contains($0) }
        if models.allSatisfy(view.isDownloading) { return String(localized: "To start a transcript, wait until the model is downloaded") }
        return view.setupUnfinished ? String(localized: "To start a transcript, finish setting up: the button above")
            : String(localized: "To start a transcript, download the model: Download… above")
    }

    /// What happens when a call starts, by the apps' choices; rules by name can change it for some calls.
    private static func callHint(_ settings: Settings) -> String {
        let rules = CallApp.allCases.contains { settings.callMode(for: $0) != .off && settings.hasCallRules(for: $0) }
        return switch Set(CallApp.allCases.map(settings.callMode)).subtracting([.off]) {
        case []: String(localized: "Call offers are off")
        case [.auto]: rules ? String(localized: "Shepit starts a transcript when a call starts, or as a rule by its name says")
            : String(localized: "Shepit starts a transcript when a call starts")
        default: rules ? String(localized: "Shepit offers a transcript when a call starts, or as a rule by its name says")
            : String(localized: "Shepit offers a transcript when a call starts")
        }
    }

    private static func card(_ view: AppSnapshot) -> Home.Card? {
        let headline: String
        switch view.meeting?.state ?? .idle {
        case .recording(let elapsed, _): headline = String(localized: "Recording \(StatusText.clock(elapsed))")
        case .finishing: headline = String(localized: "Finishing")
        case .detectingSpeakers: headline = String(localized: "Detecting speakers")
        case .idle, .done, .interrupted: return nil
        }
        let language = view.meeting?.language.map(Settings.languageTitle)
        return Home.Card(headline: headline, detail: [view.meeting?.title, view.meeting?.app?.title, language].compactMap { $0 }.joined(separator: " · "))
    }

    private static func meeting(_ view: AppSnapshot) -> Home.MeetingRow {
        switch view.meeting?.state ?? .idle {
        case .recording(let elapsed, let waiting):
            let parts = [view.meeting?.app?.title, StatusText.clock(elapsed), StatusText.phrasesWaiting(waiting)]
            return Home.MeetingRow(recording: true, title: view.meeting?.title ?? String(localized: "Meeting transcript"),
                                   hint: parts.compactMap { $0 }.joined(separator: " · "),
                                   button: Home.Button(title: String(localized: "Stop"), action: .stopMeeting))
        case .finishing(let left):
            return Home.MeetingRow(title: counted(left, one: "Finishing the transcript (1 left)", other: "Finishing the transcript (\(left) left)"))
        case .detectingSpeakers: return Home.MeetingRow(title: String(localized: "Detecting speakers…"))
        case .idle, .done, .interrupted: break
        }
        // Without the model Start is off, but the row still names the call that runs (spec §10).
        let missing = startMissing(view)
        if let call = view.call {
            let hint = [call.name == nil ? nil : call.app.title, call.language.map(Settings.languageTitle), missing].compactMap { $0 }.joined(separator: " · ")
            return Home.MeetingRow(title: call.name ?? call.app.callName, hint: hint.isEmpty ? nil : hint,
                                   button: Home.Button(title: String(localized: "Start transcript"), action: missing == nil ? .startCall : nil))
        }
        return Home.MeetingRow(title: String(localized: "No call right now"),
                               hint: missing ?? callHint(view.settings),
                               button: Home.Button(title: String(localized: "Start transcript"), action: missing == nil ? .startMeeting : nil))
    }
}
