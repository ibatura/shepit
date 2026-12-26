import Foundation

/// The setup's pages, in order (first-run wizard design §4). A new topic is a case here and a view in the app.
public enum SetupPage: CaseIterable, Sendable {
    case dictation, calls, privacy

    public var title: String {
        switch self {
        case .dictation: String(localized: "Dictation")
        case .calls: String(localized: "Calls")
        case .privacy: String(localized: "Privacy")
        }
    }

    /// The page after this one; nil after the last.
    public var next: SetupPage? { Self.allCases[(place + 1)...].first }
    public var previous: SetupPage? { Self.allCases[..<place].last }
    private var place: Int { Self.allCases.firstIndex(of: self)! }
}

/// The setup's first page as data: what dictation needs, and whether it can be tried (first-run wizard design §4.1, §5).
public struct Setup: Equatable, Sendable {
    public enum Mark: Sendable { case done, toDo, problem }

    public struct Row: Equatable, Sendable {
        public var mark: Mark
        public var title, detail: String
        /// 0…1: how much of the download is here.
        public var bar: Double?
        public var button: Home.Button?
        /// Its button waits for the person; Cancel doesn't.
        public var waits = false
    }

    /// The speech model, the microphone, Accessibility. The language, above them, is always chosen.
    public var rows: [Row]
    /// "Press ⌥Space, say something, and press it again…"
    public var howToTry: String
    /// Why there is nothing to try yet; nil when there is.
    public var tryBlocked: String?
    public var hotkeyProblem: String?

    /// The one row with the blue button; nil when nothing waits, and Next is blue.
    public var next: Int? { rows.firstIndex(where: \.waits) }

    public static func build(_ view: AppSnapshot) -> Setup {
        let hotkey = KeyNames.symbols(view.settings.hotkey)
        return Setup(
            rows: [model(view), microphone(view), accessibility(view)],
            howToTry: view.settings.mode == "hold"
                ? String(localized: "Hold \(hotkey), say something, and let it go. It works the same in any app.")
                : String(localized: "Press \(hotkey), say something, and press it again. It works the same in any app."),
            tryBlocked: view.dictationModelMissing ? String(localized: "You can try it as soon as the model is downloaded")
                : view.microphoneDenied || view.microphoneNotAsked ? String(localized: "You can try it as soon as the microphone is allowed") : nil,
            hotkeyProblem: view.dictationHotkeyRefused ? String(localized: "These keys can't be used: choose others here") : nil)
    }

    /// All the models the settings need, as one: nobody new has to know their names (§5).
    private static func model(_ view: AppSnapshot) -> Row {
        let title = String(localized: "Speech model"), missing = view.missing
        if missing.isEmpty { return Row(mark: .done, title: title, detail: String(localized: "Downloaded")) }
        // One that runs from Engines and models is shown as this one: there is one at a time.
        if let download = view.download, download.isRunning {
            return Row(mark: .toDo, title: title, detail: download.text, bar: download.fraction,
                       button: Home.Button(title: String(localized: "Cancel"), action: .cancelDownload))
        }
        guard view.canDownload else { return Row(mark: .problem, title: title, detail: String(localized: "This build can't download models")) }
        if let download = view.download, let problem = download.problem, let stopped = download.items.first, missing.contains(stopped) {
            return Row(mark: .problem, title: title, detail: download.text,
                       bar: problem.keepsWhatCame && download.received > 0 ? download.fraction : nil,
                       button: Home.Button(title: download.again, action: .downloadModels), waits: true)
        }
        let size = ModelDownload.size(missing.reduce(0) { $0 + $1.bytes })
        return Row(mark: .toDo, title: title, detail: String(localized: "Turns speech into text on this Mac. \(size), once"),
                   button: Home.Button(title: String(localized: "Download"), action: .downloadModels), waits: true)
    }

    private static func microphone(_ view: AppSnapshot) -> Row {
        let title = String(localized: "Microphone")
        if view.microphoneDenied {
            return Row(mark: .problem, title: title, detail: String(localized: "Refused. Turn Shepit on in System Settings"),
                       button: Home.Button(title: String(localized: "Open…"), action: .grantMicrophone), waits: true)
        }
        return allow(title, String(localized: "So Shepit can hear you"), done: !view.microphoneNotAsked, .grantMicrophone)
    }

    private static func accessibility(_ view: AppSnapshot) -> Row {
        allow(String(localized: "Accessibility"), String(localized: "To put the text where the cursor is. Without it the text waits on the clipboard"),
              done: view.accessibilityGranted, .grantAccessibility)
    }

    private static func allow(_ title: String, _ why: String, done: Bool, _ action: AppAction) -> Row {
        done ? Row(mark: .done, title: title, detail: String(localized: "Allowed"))
            : Row(mark: .toDo, title: title, detail: why, button: Home.Button(title: String(localized: "Allow…"), action: action), waits: true)
    }

    /// What a new person most likely dictates in, by macOS's languages (§7.3).
    public static func language(macOS: [String]) -> String {
        macOS.contains { Locale(identifier: $0).language.languageCode?.identifier == "uk" } ? "uk" : "en"
    }
}

/// Whether the setup opens by itself, which it does once (first-run wizard design §7.1): the file `first-setup` in the
/// data folder says `open` from then on, and `closed` when the person has ended it.
public struct FirstSetup: Sendable {
    private let file: URL

    public init(dataDir: URL = Paths.dataDir) {
        file = dataDir.appending(path: "first-setup")
    }

    /// `databases`: their folder. One there means that someone uses Shepit already; not so after `open`, as Shepit
    /// itself makes one when the model loads. `unfinished`: `AppSnapshot.setupUnfinished`.
    public func opensByItself(databases: URL, unfinished: Bool) -> Bool {
        let manager = FileManager.default
        if manager.fileExists(atPath: file.path) { return isOpen }
        return unfinished && !["dictations", "stats", "meetings"].contains { manager.fileExists(atPath: databases.appending(path: "\($0).sqlite").path) }
    }

    /// It opened by itself once, and nobody has ended it.
    public var isOpen: Bool { (try? Data(contentsOf: file)) == Data("open".utf8) }

    public func write(open: Bool) throws {
        try OwnerOnly.create(file, Data((open ? "open" : "closed").utf8))
    }
}
