import AppKit
import ServiceManagement
import ShepitCore
import ShepitEngines

/// Wires the pieces together (port of init.lua): settings and dictionary stores, engines,
/// recorder, hotkeys, panel, live draft, menu — and is the controller's window to the system.
@MainActor
final class AppHost: ControllerHost {
    let settingsStore = SettingsStore(file: Paths.settingsFile)
    let dictionaryStore = DictionaryStore(file: Paths.dictionaryFile)
    let recorder = AudioRecorder()
    /// `databasesFolder` as it was at launch: the stores are opened there and stay there until the next start.
    /// First used after `start()` has read settings.json.
    private(set) lazy var databasesFolder = settings.databasesFolderURL(home: Paths.home)
    lazy var stats = StatsDatabase(file: databasesFolder.appending(path: "stats.sqlite"))
    lazy var meetingStore = MeetingStore(file: databasesFolder.appending(path: "meetings.sqlite"))
    lazy var dictations = DictationStore(file: databasesFolder.appending(path: "dictations.sqlite")) { [unowned self] in self.refreshHistory($0) }
    lazy var models = ModelHost(factory: EngineFactory.make, onLoad: { [weak self] choice, seconds in
        Task { @MainActor in self?.recordLoad(choice, seconds) }
    })
    private let hotkeys = HotkeyCenter(registrar: CarbonHotkeyRegistrar())
    lazy var panel = OverlayPanel(style: { [unowned self] in self.settings.overlayStyle },
                                          tail: { [unowned self] in self.recorder.tail($0) })
    private var preview: LivePreview!
    private(set) lazy var controller = Controller(host: self)
    var menu: MenuController?
    /// Restart Shepit was pressed: Shepit opens again once this process has gone (`AppDelegate.applicationWillTerminate`).
    var restartRequested = false
    /// The current or last meeting (AppHost+Meetings.swift).
    var meeting: MeetingSession?
    /// The last meeting is done but not yet listed and its people not yet named: a new one waits for that.
    var meetingListing = false
    var meetingTimer: TimerBox?
    var meetingMute: MuteWatch?
    /// What `meetingMute` read last; nil until it has read the call app's button.
    var meetingMuted: Bool?
    /// `meeting-names.json` as it was before this session added its name; nil when it added none.
    var meetingNamesBefore: [MeetingNames.Entry]?
    /// The call offer (AppHost+Calls.swift).
    var callOffer = CallOffer()
    var callWatch: CallWatch?
    let callPanel = CallPanel()
    var callTicker: TimerBox?
    var callNameLookup: Task<Void, Never>?
    /// The app whose call `callNameLookup` looks for, and its browser.
    var callNameApp: CallApp?
    var callNameBrowser: String?
    /// The app whose call starts once macOS's microphone prompt is answered; nil while none is up for a call.
    var waitsForMicrophone: CallApp?
    /// Start from the menu is under way (its scan, its name dialog): an automatic start stays out.
    var startingByHand = false
    lazy var settingsModel = SettingsModel(store: settingsStore, dictionaryStore: dictionaryStore)
    private lazy var windowActions = WindowActions(
        microphones: { AudioRecorder.inputDevices().map(\.name) },
        perform: { [unowned self] in self.perform($0) },
        hotkeyProblem: { [unowned self] in self.hotkeyProblem },
        openSettingsFile: { [unowned self] in self.edit(Paths.settingsFile, empty: "{}") },
        openDictionaryFile: { [unowned self] in self.edit(Paths.dictionaryFile, empty: #"{"terms": [], "replace": {}, "dropPhrases": []}"#) },
        addWord: { [unowned self] in Task { await self.addToDictionary(readSelection: false) } },
        openDataFolder: { NSWorkspace.shared.open(Paths.dataDir) },
        clearStatistics: { [unowned self] in self.clearStatistics() },
        setLaunchAtLogin: { Self.setLaunchAtLogin($0) },
        askForCallSound: { await Self.askForCallSound() },
        suspendHotkeys: { [unowned self] in self.hotkeys.suspend() },
        resumeHotkeys: { [unowned self] in self.hotkeys.apply(self.settings) },
        previewOverlay: { [unowned self] in self.previewOverlay() },
        languageNote: { choice, language in await Self.languageNote(choice, language) },
        downloads: downloads)
    lazy var mainWindow = MainWindow(
        model: settingsModel, actions: windowActions,
        sections: WindowSections(meetings: MeetingsModel(store: meetingStore, settings: { [unowned self] in self.settings },
                                                         speakers: { [unowned self] in self.speakerDetector() }, calls: Paths.failedDir,
                                                         names: Paths.dataDir.appending(path: MeetingNames.fileName)),
                                 dictations: DictationsModel(store: dictations),
                                 statistics: StatisticsModel(stats: stats, typingSpeed: { [unowned self] in self.settings.typingSpeedWpm }),
                                 people: PeopleModel(store: meetingStore, settings: { [unowned self] in self.settings })),
        snapshot: { [unowned self] in self.snapshot() }, returned: { [unowned self] in self.refreshLookups() })
    /// The snapshot's device and disk lookups (AppHost+Window.swift says when they are gathered).
    var lookups = Lookups()
    private let downloads = ModelDownloads()
    private var dictationLoad = LoadState.unloaded
    private var configErrors: [String] = []
    private var microphoneNotice: String?
    /// The settings the hotkeys and engines were last set up for.
    private var applied: ShepitCore.Settings?
    private var poller: TimerBox?
    private var audioCleaner: TimerBox?
    /// Engine, language and draft count as they were when the recording stopped (settings may change meanwhile).
    private var finishedRecording: (engine: EngineChoice?, language: String, previews: Int)?

    var settings: Settings { settingsStore.settings }

    func start() {
        try? FileManager.default.createDirectory(at: Paths.configDir, withIntermediateDirectories: true)
        try? OwnerOnly.folder(Paths.dataDir, tighten: true) // Shepit's own: the owner's only (meeting page design §7)
        // For every element Shepit reads in another app: a frozen one had 1.5 s for each (2026-12-31), and a limit set on an
        // element isn't its children's.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.3)
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: nil) { _ in
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 5) { MeetingApps.keepAccessibilityBuilt() }
        }
        settingsModel.onChange = { [unowned self] in self.reloadConfig(announce: false) }
        reloadConfig(announce: false, initial: true)
        let models = models
        preview = LivePreview(.init(
            enabled: { [unowned self] in self.draftWanted },
            every: { seconds, action in TimerBox(repeating: seconds, action) },
            tail: { [unowned self] in self.recorder.tail($0) },
            transcribe: { [unowned self] samples in try await models.transcribe(.preview, self.request(samples)) },
            process: { [unowned self] in DictionaryRules.process($0, self.dictionaryStore.dictionary).text },
            onText: { [unowned self] in self.panel.preview($0) }))
        lookUpModels() // before the icon: it shows whether there is one
        let setsUp = beginFirstSetup()
        menu = MenuController(view: { [unowned self] in self.gatherLookups(); return self.snapshot() }, icon: { [unowned self] in self.snapshot() },
                              perform: { [unowned self] in self.perform($0) })
        hotkeys.onDictationDown = { [unowned self] in self.controller.hotkeyDown() }
        hotkeys.onDictationUp = { [unowned self] in self.controller.hotkeyUp() }
        hotkeys.onCancel = { [unowned self] in self.controller.cancel() }
        hotkeys.onAddWord = { [unowned self] in Task { await self.addToDictionary() } }
        hotkeys.onMeeting = { [unowned self] in self.toggleMeeting() }
        recorder.onLost = { [unowned self] message, samples in
            if samples == nil { self.controller.recorderFailed(message) } else { self.controller.finishRecording(message) }
        }
        tidyUp()
        recoverMeeting()
        startCallWatch()
        if !setsUp { syncLoginItem() } // else when the setup ends (§7.4): not before the person knows what Shepit is
        Task { await self.models.preload(self.preloaded) }
        downloads.onChange = { [unowned self] in self.refreshStatus() }
        downloads.onDownloaded = { [unowned self] in self.lookUpModels() }
        // Settings files, model status and the Lua tool's hotkey change without an event we can rely on
        // (a directory watch misses in-place saves), so check every 2 s; the files are tiny.
        poller = TimerBox(repeating: 2) { [unowned self] in self.poll() }
        // Kept for hours, so checked by the hour and not only at launch: a call's audio goes when the window says it does.
        audioCleaner = TimerBox(repeating: 3600) { [unowned self] in self.cleanFailedAudio() }
        if setsUp { perform(.openSetup) }
    }

    // MARK: settings

    /// Re-reads settings.json and dictionary.json and applies what changed.
    func reloadConfig(announce: Bool, initial: Bool = false) {
        let settingsOK = settingsStore.load()
        let dictionaryOK = dictionaryStore.load()
        configErrors = settingsStore.errors + dictionaryStore.errors
        // Compared with what was last applied: a write from Settings or the menu has already changed the store.
        let before = applied
        let after = settings
        applied = after
        settingsModel.refresh()
        if initial || before?.hotkey != after.hotkey || before?.addWordHotkey != after.addWordHotkey || before?.cancelKey != after.cancelKey
            || before?.meetingHotkey != after.meetingHotkey {
            hotkeys.apply(after)
        }
        if initial || before?.browsersOn != after.browsersOn {
            MeetingApps.browsersOn.withLock { $0 = after.browsersOn }
            // Teams and Chrome build their accessibility tree only when asked, and slowly: ask early (MeetingApps).
            DispatchQueue.global(qos: .utility).async { MeetingApps.keepAccessibilityBuilt() }
            if !initial { callEvent(.tick) } // one that holds the microphone already is looked at, or its panel goes
        }
        if initial || before?.engines != after.engines || before?.idleUnloadMinutes != after.idleUnloadMinutes {
            let engines = after.engines
            let minutes = after.idleUnloadMinutes
            Task {
                await self.models.setChoices(engines)
                await self.models.setIdleUnload(minutes: minutes)
            }
        }
        // Minimal to Card, or Live draft turned on: the draft's model loads now rather than on the first dictation.
        if before?.liveDraft == false, after.liveDraft { Task { await self.models.preload([.preview]) } }
        if initial || before?.theme != after.theme { applyTheme(after.theme) }
        if initial || before?.accentColor != after.accentColor { applyAccentColor(after.accentColor) }
        if !initial, before?.failedAudioHours != after.failedAudioHours { // a shorter time holds at once
            cleanFailedAudio()
            mainWindow.reload(.meetings) // "kept until"
        }
        if announce, settingsOK, dictionaryOK { panel.message("Config reloaded", symbol: .reloaded) }
        refreshStatus()
    }

    func update(_ key: String, _ value: Any) {
        do {
            try settingsStore.update(key, value)
        } catch {
            showAlert(error.localizedDescription)
        }
        reloadConfig(announce: false)
    }

    /// The jobs whose models are loaded before they are needed. Minimal makes no draft.
    private var preloaded: [EngineTask] { settings.liveDraft ? [.dictation, .preview] : [.dictation] }

    /// Draft text needs the panel, the setting with the card (not Minimal), and the preview engine on disk.
    private var draftWanted: Bool {
        settings.overlay && settings.liveDraft && settings.engines[.preview].map { ModelCatalog.isDownloaded($0) } == true
    }

    func request(_ samples: [Float], language: String? = nil, segments: Bool = false) -> TranscriptionRequest {
        TranscriptionRequest(
            samples: samples,
            language: Language(rawValue: language ?? settings.language) ?? .uk,
            prompt: DictionaryRules.buildPrompt(style: settings.stylePrompt, terms: dictionaryStore.dictionary.terms),
            wantSegments: segments,
            englishPrompt: DictionaryRules.buildPrompt(style: "", terms: dictionaryStore.dictionary.terms))
    }

    private func poll() {
        reloadConfig(announce: false)
        refreshLookups()
        if !snapshot().missing.isEmpty { // a script may put one here while the window is closed
            lookUpModels()
            refreshStatus()
        }
        Task {
            let load = await self.models.loadState(.dictation)
            if load != self.dictationLoad {
                self.dictationLoad = load
                self.lookUpModels() // one loaded may have come without Shepit's download
                self.refreshStatus()
            }
        }
    }

    /// Old history entries and old failed audio (retention settings).
    private func tidyUp() {
        if settings.historyDays > 0 {
            _ = try? dictations.prune(before: Date().addingTimeInterval(-Double(settings.historyDays) * 86_400))
        }
        cleanFailedAudio()
    }

    private func cleanFailedAudio() {
        guard FailedAudio.cleanup(Paths.failedDir, olderThanHours: settings.failedAudioHours, now: Date()) else { return }
        mainWindow.reload(.meetings) // a meeting's box and mark go with its audio
    }

    private func recordLoad(_ choice: EngineChoice, _ seconds: Double) {
        guard settings.collectStats else { return }
        try? stats.insertModelLoad(engine: choice, seconds: seconds, residentMB: residentMemoryMB(), at: Date())
    }

    // MARK: snapshot

    /// What the menu, its title and the window show. Device and disk lookups come from `lookups`.
    func snapshot() -> AppSnapshot {
        var view = AppSnapshot()
        view.state = controller.state
        view.load = dictationLoad
        view.settings = settings
        view.configErrors = configErrors
        view.hotkeyProblem = hotkeyProblem
        view.dictationHotkeyRefused = hotkeys.dictationRefused
        view.now = Date()
        view.meeting = liveMeeting()
        view.call = callOffer.current
        view.call?.language = callOffer.language(settings)
        view.downloaded = lookups.downloaded
        view.meetingModels = lookups.meetingModels
        view.download = downloads.current
        view.canDownload = downloads.canDownload
        view.history = lookups.history
        view.accessibilityGranted = lookups.accessibilityGranted
        view.microphoneDenied = lookups.microphoneDenied
        view.microphoneNotAsked = lookups.microphoneNotAsked
        view.recentMeetings = lookups.recentMeetings
        return view
    }

    /// The parts of the snapshot that need a device or disk lookup.
    struct Lookups {
        var downloaded: [EngineChoice] = []
        var meetingModels: [MeetingModel] = MeetingModel.allCases
        var history: [DictationStore.Entry] = []
        var accessibilityGranted = true
        var microphoneDenied = false
        var microphoneNotAsked = false
        var recentMeetings: [MeetingStore.Meeting] = []
    }

    /// Enough history for Home and for the menu's Recent.
    var recentHistory: [DictationStore.Entry] {
        (try? dictations.page(limit: max(HomeModel.recentCount, settings.historyMenuItems))) ?? []
    }

    /// Which models are here, without a database, which a first start mustn't make. One that dictation waited for is
    /// loaded at once, whoever put it there: nobody has to restart Shepit, or fail a dictation first.
    private func lookUpModels() {
        let before = lookups.downloaded
        lookups.downloaded = ModelCatalog.downloadedChoices()
        lookups.meetingModels = MeetingModel.allCases.filter { $0.isDownloaded() }
        let new = preloaded.filter { !before.contains(settings.engine(for: $0)) && lookups.downloaded.contains(settings.engine(for: $0)) }
        guard !new.isEmpty else { return }
        if new.contains(.dictation) { dictationLoad = .loading } // not the old error until the next poll
        Task {
            await models.preload(new)
            dictationLoad = await models.loadState(.dictation)
            refreshStatus()
        }
    }

    func gatherLookups() {
        lookUpModels()
        lookups = Lookups(downloaded: lookups.downloaded, meetingModels: lookups.meetingModels,
                          history: recentHistory,
                          accessibilityGranted: Permissions.accessibilityGranted, microphoneDenied: Permissions.microphoneDenied,
                          microphoneNotAsked: Permissions.microphoneNotAsked,
                          recentMeetings: (try? meetingStore.meetings(limit: HomeModel.recentCount)) ?? [])
    }

    private var hotkeyProblem: String? {
        switch hotkeys.state {
        case .active: nil
        case .failed(let errors): errors.joined(separator: "; ")
        }
    }

    private func previewOverlay() {
        panel.recording(Date())
        panel.preview("Сьогодні я відкрив pull request у GitHub і попросив колегу зробити code review")
        _ = TimerBox(after: 3) { [unowned self] in self.panel.done("Сьогодні я відкрив pull request у GitHub.") }
    }

    /// Asks the engine itself (Apple's languages depend on the system), without loading a model.
    private static func languageNote(_ choice: EngineChoice, _ language: String) async -> String? {
        guard let language = Language(rawValue: language), let engine = try? EngineFactory.make(choice) else { return nil }
        guard await engine.capabilities.check(language) != nil else { return nil }
        let name = choice.title
        return language == .auto
            ? String(localized: "⚠ \(name) can't detect the language — choose Ukrainian or English as the Dictation language")
            : language == .uk ? String(localized: "⚠ \(name) can't be set to Ukrainian — it detects the language itself")
            : String(localized: "⚠ \(name) can't be set to English — it detects the language itself")
    }

    /// The login item follows `launchAtLogin` (default on) — set up on the first start after install.
    func syncLoginItem() {
        let registered = SMAppService.mainApp.status == .enabled || SMAppService.mainApp.status == .requiresApproval
        if settings.launchAtLogin != registered { _ = Self.setLaunchAtLogin(settings.launchAtLogin) }
    }

    /// Registers or removes the login item; returns a problem to show next to the toggle.
    private static func setLaunchAtLogin(_ on: Bool) -> String? {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("Shepit login item: %@", loggable(error))
            return String(localized: "Could not change the login item: \(error.localizedDescription)")
        }
        return SMAppService.mainApp.status == .requiresApproval ? String(localized: "Allow Shepit in System Settings → General → Login Items") : nil
    }

    private func clearStatistics() {
        askToClear("Clear statistics?", "Deletes all recorded usage statistics on this Mac. This cannot be undone.") { [unowned self] in
            do {
                try stats.clear()
                panel.message("Statistics cleared", symbol: .cleared)
            } catch {
                showAlert(error.localizedDescription)
            }
        }
    }

    /// Clear history… and Clear statistics… are pressed in the window, so they ask in a sheet on it, as every Delete…
    /// there does (the author, 2026-11-23); a dialog of its own if no window is in front.
    private func askToClear(_ title: LocalizedStringResource, _ message: LocalizedStringResource, clear: @escaping @MainActor () -> Void) {
        let alert = NSAlert()
        alert.messageText = String(localized: title)
        alert.informativeText = String(localized: message)
        alert.alertStyle = .warning
        alert.addButton(withTitle: String(localized: "Clear"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        guard let window = NSApp.keyWindow else {
            if alert.runInFront() == .alertFirstButtonReturn { clear() }
            return
        }
        alert.beginSheetModal(for: window) { response in
            if response == .alertFirstButtonReturn { MainActor.assumeIsolated { clear() } }
        }
    }

    func perform(_ action: AppAction) {
        switch action {
        case .setLanguage(let language): update("language", language)
        case .setMeetingLanguage(let language): update("meetingLanguage", language)
        case .setThisMeetingLanguage(let language):
            guard case .recording = meeting?.state else { break } // a click that lands after Stop: the item was greyed
            meeting?.language = language
            if callOffer.current?.app == meeting?.app {
                callEvent(.languageChosen(language)) // Home's Start for the same call, after a Stop, starts in it too
            }
            refreshStatus()
        case .addToDictionary: Task { await addToDictionary() }
        case .openWindow: showWindow()
        case .openSettings: showWindow(.settings)
        case .openModels:
            mainWindow.navigation.openSettings(.engines)
            showWindow()
        case .reloadConfig: reloadConfig(announce: true)
        case .clearHistory: clearHistory()
        case .copyText(let text):
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            panel.message("Copied", symbol: .copied)
        case .grantAccessibility: Permissions.requestAccessibility()
        case .grantMicrophone: Permissions.requestMicrophone()
        case .openSetup:
            mainWindow.navigation.openSetup()
            showWindow()
        case .downloadModels:
            lookUpModels()
            downloads.download(snapshot().missing)
        case .cancelDownload: downloads.cancel()
        case .startMeeting: Task { await startMeeting() }
        case .startCall: callEvent(.startCurrent)
        case .stopMeeting: Task { await meeting?.stop() }
        case .openMeetingsFolder: openMeetingsFolder()
        case .about:
            NSApp.activate()
            NSApp.orderFrontStandardAboutPanel(nil)
        case .quit: NSApp.terminate(nil)
        case .restart:
            // The button may be a moment old (a minimised window isn't refreshed): never in the middle of a dictation.
            guard InterfaceLanguage.restartBlocked(snapshot()) == nil else { return }
            restartRequested = true
            NSApp.terminate(nil)
        }
    }

    private func edit(_ file: URL, empty: String) {
        if !FileManager.default.fileExists(atPath: file.path) {
            try? empty.write(to: file, atomically: true, encoding: .utf8)
        }
        openInTextEditor(file)
    }

    private func openInTextEditor(_ file: URL) {
        let editor = NSWorkspace.shared.urlForApplication(toOpen: .plainText) ?? URL(fileURLWithPath: "/System/Applications/TextEdit.app")
        NSWorkspace.shared.open([file], withApplicationAt: editor, configuration: NSWorkspace.OpenConfiguration())
    }

    private func clearHistory() {
        askToClear("Clear dictation history?", "Deletes every kept dictation, those of older versions too, and the kept audio of failed attempts, calls included. This cannot be undone.") { [unowned self] in
            do {
                try dictations.clear()
            } catch {
                return panel.message("Could not clear history: \(error.localizedDescription)", symbol: .warning)
            }
            FailedAudio.cleanup(Paths.failedDir, olderThanHours: 0, now: Date())
            try? FileManager.default.removeItem(at: Paths.dataDir.appending(path: "history.log")) // an older version's history
            mainWindow.reload(.meetings)
            panel.message("History cleared", symbol: .cleared)
        }
    }

    /// Selected text (or nothing) → dialog → rule in dictionary.json. The window's Add word reads no selection: ⌘C
    /// would go to Shepit itself.
    private func addToDictionary(readSelection: Bool = true) async {
        guard !Dialogs.showOpen() else { return } // one question at a time
        let selected = readSelection ? await Paster.readSelection() : ""
        guard !Dialogs.showOpen() else { return } // the hotkey pressed twice
        let prompt = AddWord.prompt(selected: selected, existing: selected.isEmpty ? nil : dictionaryStore.ruleFor(selected))
        let alert = NSAlert()
        alert.messageText = prompt.title
        alert.informativeText = prompt.message
        let field = NSTextField(string: prompt.defaultValue)
        field.frame = NSRect(x: 0, y: 0, width: 300, height: 24)
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        alert.addButton(withTitle: String(localized: "Add"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        guard await alert.ask() == .alertFirstButtonReturn else { return }
        switch AddWord.parse(selected: selected, input: field.stringValue) {
        case .error(let message):
            panel.message(verbatim: message, symbol: .warning)
        case .rule(let wrong, let right):
            do {
                try dictionaryStore.addRule(wrong: wrong, right: right)
                settingsModel.refresh() // the open Dictionary section shows it at once
                panel.message(verbatim: wrong.isEmpty ? "+ \(right)" : "\(wrong) → \(right)", symbol: .dictionary)
            } catch {
                showAlert(error.localizedDescription)
            }
        }
    }

    /// Returns at once: the caller doesn't wait for OK.
    func showAlert(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Shepit"
        alert.informativeText = message
        Task { await alert.ask() }
    }

    // MARK: ControllerHost

    var mode: String { settings.mode }
    var maxRecordingSeconds: Double { Double(settings.maxRecordingSeconds) }
    var dictationBlocked: String? {
        if settings.meetingBlocksDictation && meetingActive { return String(localized: "Dictation is off while a meeting is recording (Settings → Meetings)") }
        lookUpModels() // the disk, as it is now
        return snapshot().dictationBlocked
    }

    func now() -> Date { Date() }

    func after(_ seconds: Double, _ action: @escaping @MainActor () -> Void) -> any TimerToken {
        TimerBox(after: seconds, action)
    }

    func frontApp() -> AppRef? {
        NSWorkspace.shared.frontmostApplication.map { AppRef(bundleID: $0.bundleIdentifier, name: $0.localizedName ?? "") }
    }

    func startRecording() throws {
        microphoneNotice = try recorder.start(deviceName: settings.microphone)
    }

    func stopRecording() -> [Float] { recorder.stop() }
    func cancelRecording() { recorder.cancel() }

    func transcribe(_ samples: [Float]) async throws -> Transcript {
        try await models.transcribe(.dictation, request(samples))
    }

    func process(_ text: String) -> (text: String, fired: [String]) {
        DictionaryRules.process(text, dictionaryStore.dictionary)
    }

    func appendHistory(_ text: String, app: AppRef?) {
        guard settings.saveHistory else { return }
        do {
            try dictations.add(text: text, app: app, at: Date())
        } catch {
            panel.message("Could not write history: \(error.localizedDescription)", symbol: .warning)
        }
    }

    func paste(_ text: String, into app: AppRef?) async -> PasteOutcome {
        if let field = Paster.ownField(active: NSApp.isActive, beganHere: app?.bundleID == Bundle.main.bundleIdentifier,
                                       refocus: settings.refocusOriginalApp, responder: NSApp.keyWindow?.firstResponder) {
            field.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0)) // over what is selected
            return .pasted
        }
        return await Paster.paste(text, into: app, refocus: settings.refocusOriginalApp, restoreClipboard: settings.restoreClipboard)
    }

    func keepFailed(_ samples: [Float]) -> URL? {
        try? FailedAudio.keep(samples, in: Paths.failedDir, hours: settings.failedAudioHours, now: Date())
    }

    func setState(_ state: ControllerState) { refreshStatus() }

    func overlay(_ event: OverlayEvent) {
        switch event {
        // The dictation's own notices (dictation look design §6); they show with the panel off too.
        case .message(let text): panel.message(verbatim: text, symbol: .warning, endsDictation: true)
        case .aside(let text): panel.message(verbatim: text, symbol: .warning)
        case _ where !settings.overlay: break
        case .recording(let at): panel.recording(at)
        case .transcribing: panel.transcribing()
        case .done(let text): panel.done(text)
        case .hide: panel.hide()
        }
    }

    func sound(_ sound: Sound) {
        guard settings.sounds else { return }
        let name = switch sound {
        case .start: "Tink"
        case .done: "Pop"
        case .error: "Basso"
        }
        NSSound(named: NSSound.Name(name))?.play()
    }

    func bindCancel(_ on: Bool) { hotkeys.setCancelEnabled(on) }
    func recordingStarted() {
        // "…not found — using the system default": over the recording for a while, or alone with the panel off.
        if let microphoneNotice { panel.message(verbatim: microphoneNotice, symbol: .warning) }
        preview.start()
    }
    func recordingEnded() {
        preview.stop()
        finishedRecording = (settings.engines[.dictation], settings.language, preview.requests)
    }
    /// Numbers only — DictationRecord has no text field (`05-statistics.md` §1).
    func record(_ dictation: DictationRecord) {
        let used = finishedRecording ?? (settings.engines[.dictation], settings.language, preview.requests)
        guard let engine = used.engine else { return }
        recordStats { try $0.insert(DictationRow(dictation, engine: engine, languageRequested: used.language, previewRequests: used.previews)) }
    }

    /// A row of stats.sqlite (numbers and names only), while collecting is on; an open Statistics section shows it at once.
    func recordStats(_ write: (StatsDatabase) throws -> Void) {
        guard settings.collectStats else { return }
        do {
            try write(stats)
            mainWindow.reload(.statistics)
        } catch {
            NSLog("Shepit statistics: %@", loggable(error))
        }
    }
}

/// A main-run-loop Timer as a controller TimerToken. It goes on while a dialog waits for an answer.
final class TimerBox: TimerToken {
    private var timer: Timer?

    @MainActor
    init(after seconds: Double, _ action: @escaping @MainActor () -> Void) {
        let timer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { _ in MainActor.assumeIsolated { action() } }
        RunLoop.main.add(timer, forMode: .modalPanel)
        self.timer = timer
    }

    @MainActor
    init(repeating seconds: Double, underMenus: Bool = false, _ action: @escaping @MainActor () -> Void) {
        let timer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { _ in MainActor.assumeIsolated { action() } }
        RunLoop.main.add(timer, forMode: underMenus ? .common : .modalPanel) // common: dialogs and open menus
        self.timer = timer
    }

    func cancel() {
        timer?.invalidate()
        timer = nil
    }
}
