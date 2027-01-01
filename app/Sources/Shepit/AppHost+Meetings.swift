import AppKit
import ShepitCore
import ShepitEngines

/// Meeting transcripts in the app (spec §5.4–5.7, §5.10): Start/Stop, the name dialog, Copy, Open folder,
/// launch recovery and quit. The session itself is `MeetingSession` (ShepitCore).
extension AppHost {
    /// Private session dirs live here; leftovers are deleted at launch (spec §5.10).
    static var meetingSessionsRoot: URL {
        FileManager.default.temporaryDirectory.appending(path: "dictation", directoryHint: .isDirectory)
    }

    /// nil when a meeting can start; else what the menu says is missing.
    /// As the disk is now, for a start.
    var meetingMissing: String? {
        AppSnapshot.meetingMissing(engine: ModelCatalog.isDownloaded(settings.engine(for: .meetings)), voiceDetection: MeetingModel.vad.isDownloaded())
    }

    var meetingActive: Bool { meeting?.state.isActive == true }

    /// What the meeting hotkey does at this moment. Busy also while the last transcript is being listed and its people named.
    var meetingControl: MeetingControl { meetingListing ? .busy : MeetingControl(meeting?.state ?? .idle, missing: meetingMissing) }

    /// Whether a transcript can start now; says why not.
    func canStartMeeting() -> Bool {
        switch meetingControl {
        case .start: return true
        case .stop: break // it records: nothing to say
        case .busy: panel.message("Transcript is finishing", symbol: .info)
        case .blocked(let missing): panel.message("Meeting transcript not started", detail: snapshot().meetingBlocked ?? missing, symbol: .warning)
        }
        return false
    }

    func recoverMeeting() {
        forgetOldVoices()
        if let note = MeetingSession.recover(stateDir: Paths.dataDir, sessionsRoot: Self.meetingSessionsRoot, now: Date()) {
            panel.message("The last meeting transcript was interrupted: \(note.lastPathComponent)", symbol: .warning)
            addToMeetings(note, you: settings.myName()) // after: a failure to list it is the message that stays
        }
    }

    /// Puts a note in the meetings list (Meetings design §4), with what `session` knows of its lines: talk time, and voice
    /// samples while Remember voices is still on. Its id in the list (also when it was listed already); nil, with a
    /// message, when it can't be listed: the note is kept.
    @discardableResult func addToMeetings(_ note: URL, you: String, start: Date? = nil, duration: TimeInterval? = nil,
                                          session: MeetingSession? = nil) -> Int? {
        defer { refreshStatus() }
        do {
            let samples = settings.rememberVoices ? session?.samples ?? [:] : [:]
            if let id = try meetingStore.add(note: note, you: you, start: start, duration: duration, samples: samples,
                                             seconds: session?.talk ?? [:]) {
                mainWindow.meetingAdded(id)
                forgetOldVoices()
                return id
            }
            return try meetingStore.meeting(path: note.path)?.id
        } catch {
            NSLog("Shepit meetings list: %@", loggable(error))
            mainWindow.sections.meetings.added(nil) // Name people must not open the meeting before this one
            panel.message("Transcript not added to the meetings list",
                          detail: String(localized: "\(note.lastPathComponent): \(error.localizedDescription). Add notes… in Meetings adds it."),
                          symbol: .warning)
            return nil
        }
    }


    /// Speaker detection as it is now; nil without its model. Voices are kept only while Remember voices is on (voices
    /// design §4).
    func speakerDetector() -> SpeakerDetection.Detect? {
        let windows = settings.rememberVoices
        return MeetingModel.diarization.isDownloaded() ? { @Sendable samples in try await Diarizer.run(samples, windows: windows) } : nil
    }

    /// Names the people of a listed meeting whose voices are saved (voices design §5), while Remember voices is on.
    /// Returns how many; a failure leaves the meeting as it was.
    func recognisePeople(_ id: Int) async -> Int {
        guard settings.rememberVoices else { return 0 }
        do {
            let prints = try await MeetingStore.prints(in: meetingStore.file, except: id) // every sample: off the main thread
            guard let meeting = try meetingStore.meeting(id) else { return 0 }
            let count = try meetingStore.recognise(meeting, prints: prints).named.count
            if count > 0 {
                mainWindow.reload(.meetings)
                mainWindow.reload(.people)
            }
            return count
        } catch {
            NSLog("Shepit voices: %@", loggable(error))
            return 0
        }
    }

    /// The voices of people nobody named go 30 days after their meeting (voices design §4), on a connection of their own
    /// off the main thread (query plans design §7.5). A second run meanwhile waits for the first and finds nothing.
    private func forgetOldVoices() {
        let file = meetingStore.file, before = Date().addingTimeInterval(-30 * 86_400)
        Task {
            do {
                try await MeetingStore.forgetUnnamedVoices(in: file, before: before)
            } catch {
                NSLog("Shepit voices: %@", loggable(error))
            }
        }
    }

    /// The running transcript for the window, from the session's memory; nil when none runs.
    func liveMeeting() -> LiveMeeting? {
        guard let session = meeting, session.state.isActive else { return nil }
        // The menu-bar icon asks every second; only the open window shows the entries.
        return LiveMeeting(state: session.state, title: session.title, app: session.app,
                           language: settings.languageForEachMeeting ? session.language : nil, words: session.wordCount, muted: meetingMuted,
                           entries: mainWindow.isOpen ? session.liveEntries : [], note: session.config.noteFile.path)
    }

    /// The meeting hotkey: what the menu's Start or Stop does at this moment.
    func toggleMeeting() {
        Task { if meetingControl == .stop { await meeting?.stop() } else { await startMeeting() } }
    }

    func startMeeting() async {
        guard !startingByHand else {
            Dialogs.showOpen() // its name dialog waits for an answer
            return
        }
        guard canStartMeeting() else { return }
        startingByHand = true
        defer { startingByHand = false }
        guard await Permissions.askMicrophone() else { return showAlert(Permissions.noMicrophone) }
        let settings = settings
        let front = NSWorkspace.shared.frontmostApplication
        // The call that runs now, if Shepit follows one: with another app's call open too (a huddle), only its windows name
        // this meeting (known bugs design §4.1).
        let known = callOffer.current?.app, browser = callOffer.current?.browser
        let first = await Task.detached {
            MeetingApps.keepAccessibilityBuilt()
            return MeetingApps.scan(limit: 2, only: known, browser: browser)
        }.value
        var detected = first.detected
        if detected.app == nil { detected.app = known }
        var muteButton = first.mute
        var title = detected.title
        // For what Start found and, in the dialog, for what a later look adds (meeting languages spec §5, §6).
        let language: @MainActor ((title: String?, app: CallApp?)) -> String? = { [unowned self] in
            callOffer.language(app: $0.app, name: $0.title, settings)
        }
        var picked = language(detected)
        let names = MeetingNames.load(Paths.dataDir.appending(path: MeetingNames.fileName))
        if settings.meetingAskTitle, settings.meetingFileName.contains("{title}") {
            // The call window's tree can still be building: keep looking while the dialog is open.
            let later = LaterScan()
            // Looks for what Start missed (the name, the mute button, or both); keeps the last look that found any.
            let needName = detected.title == nil, needMute = muteButton == nil
            if needName || needMute {
                later.task = Task.detached {
                    var best: MeetingApps.Scan?
                    for _ in 0..<5 {
                        try? await Task.sleep(for: .seconds(1))
                        let scan = MeetingApps.scan(limit: 2, only: known, browser: browser)
                        let named = scan.detected.title != nil, muted = scan.mute != nil
                        if (needName && named) || (needMute && muted) { best = scan }
                        if (!needName || named) && (!needMute || muted) { return scan }
                    }
                    return best
                }
            }
            // A repeating meeting (same time last week, or daily) is named like last time, unless the app named it.
            let guess = detected.title ?? MeetingNames.repeating(names, at: Date(), app: detected.app?.rawValue) ?? ""
            let found = detected
            guard let answer = await askMeetingName(guess, recent: MeetingNames.recent(names), later: later, language: picked,
                                              follow: { language(Self.kept(found, $0.detected)) }) else { return } // Cancel: no session, no file
            if let scan = later.result {
                detected = Self.kept(detected, scan.detected)
                muteButton = muteButton ?? scan.mute
            }
            title = answer.name.isEmpty ? nil : answer.name
            picked = answer.language
        }
        front?.activate()
        startMeeting(title: title, app: detected.app, mute: muteButton, language: picked)
    }

    /// What Start keeps of a later look: all of it when Start found no app, or the same app without a name.
    private static func kept(_ detected: (title: String?, app: CallApp?), _ found: (title: String?, app: CallApp?)) -> (title: String?, app: CallApp?) {
        detected.app == nil || (detected.title == nil && found.app == detected.app) ? found : detected
    }

    /// Starts a transcript with the name and app as given, without asking (call offer design §5.4).
    /// Without `mute`, `MuteWatch` looks for the button itself. `fromCall`: started by the call panel. `language`: one
    /// picked for this meeting; without it, the call's (meeting languages spec §5).
    func startMeeting(title: String?, app: CallApp?, mute muteButton: MuteButton? = nil, fromCall: Bool = false, language: String? = nil) {
        guard canStartMeeting() else { return }
        let title = title.flatMap(MeetingPage.name) // one line, as a window title may not be: the note, Home and the names agree
        let settings = settings
        let start = Date()
        meetingNamesBefore = nil
        if let title {
            let namesFile = Paths.dataDir.appending(path: MeetingNames.fileName)
            let names = MeetingNames.load(namesFile)
            do {
                try MeetingNames.save(MeetingNames.adding(names, title: title, app: app?.rawValue, start: start), to: namesFile)
                meetingNamesBefore = names
            } catch {
                NSLog("Shepit meeting names: %@", loggable(error))
            }
        }
        let folder = settings.meetingsFolderURL(home: Paths.home)
        let relative = MeetingFileName.relativePath(settings.meetingFileName, start: start, title: title, app: app?.rawValue)
        let note = MeetingFileName.unique(relative, in: folder) { FileManager.default.fileExists(atPath: $0.path) }
        let engine = settings.engine(for: .meetings)
        let language = language ?? settings.callLanguage(app: app, name: title)
        // The note names its language only while the switch is on (meeting languages spec §7).
        let named = settings.languageForEachMeeting ? language : nil
        var config = MeetingConfig(noteFile: note, frontMatter: MeetingNote.frontMatter(start: start, title: title, app: app?.rawValue, language: named),
                                   myName: settings.myName(),
                                   sessionDir: Self.meetingSessionsRoot.appending(path: "meeting-\(UUID().uuidString)", directoryHint: .isDirectory),
                                   stateDir: Paths.dataDir, engine: engine)
        config.title = title
        config.app = app
        config.language = language
        config.rememberVoices = settings.rememberVoices
        if settings.meetingDictionary { // those the engine is told, which it can read back
            let terms = dictionaryStore.dictionary.terms
            config.terms = Array(terms.prefix(DictionaryRules.fittingTerms(style: settings.stylePrompt, terms: terms)))
        }
        config.lineTime = MeetingNote.LineTime(rawValue: settings.meetingLineTime) ?? .clock
        let session = MeetingSession(config: config, mic: MicSource(recorder: recorder, device: settings.microphone),
                                     call: CallTapSource(), services: meetingServices())
        session.onState = { [weak self] state in
            self?.refreshStatus() // every second while it records: the clock
            switch state {
            case .finishing, .detectingSpeakers: self?.callEvent(.sessionStopping)
            default: break
            }
        }
        // Notices from start() (no speaker model, microphone fallback) go with the "started" message:
        // shown on their own, the next message replaced them at once.
        final class Box { var items: [String] = [] }
        let startNotices = Box()
        session.onNotice = { startNotices.items.append($0) }
        session.onFinished = { [weak self, weak session] record in
            guard let self, let session else { return }
            self.meetingListing = true
            self.meetingTimer?.cancel()
            self.meetingTimer = nil
            self.meetingMute?.cancel()
            self.meetingMute = nil
            // A transcript with entries is listed, and its people recognised, before the ready panel says how many were.
            // An empty one waits for the call offer, which removes it (no list, no statistics row) when it was a call's.
            let list = { self.addToMeetings(note, you: config.myName, start: record.start, duration: record.duration, session: session) }
            var id = session.entries > 0 ? list() : nil

            defer { self.mainWindow.navigation.finished(running: id) } // every way out; a meeting just added has done it
            let recognised = if let id { await self.recognisePeople(id) } else { 0 }
            let detail = CallOffer.readyDetail(title: title, duration: record.duration, speakers: record.speakers, recognised: recognised)
            let problem = session.undetected.map { _ in String(localized: "People not told apart") }
            self.meetingListing = false // before the event, which can start the next call's
            let effects = self.callEvent(.sessionFinished(entries: session.entries, detail: detail, problem: problem))
            guard !effects.contains(.removeEmptyNote) else { return }
            if session.entries == 0 { id = list() }
            self.recordMeeting(record)
            guard id != nil else { return } // its warning stays on screen
            // The call panel says "Transcript ready", unless an offer or a stop countdown is in its place.
            if case .ready = self.callOffer.panel { return }
            self.panel.message("Transcript ready", detail: [problem, detail].compactMap { $0 }.joined(separator: " · "),
                               symbol: problem == nil ? .ready : .warning)
        }
        recorder.onDictationStart = { [weak session] in session?.dictationStarted(at: $0) }
        recorder.onDictationEnd = { [weak session] in session?.dictationEnded(at: $0) }
        do {
            try session.start()
        } catch {
            restoreMeetingNames() // a transcript that never started leaves no name behind
            showAlert(error.localizedDescription)
            if fromCall { callEvent(.startRefused) }
            return
        }
        session.onNotice = { [weak self] in self?.panel.message(verbatim: $0, symbol: .warning) }
        meeting = session
        meetingTimer = TimerBox(repeating: 1) { [weak session] in session?.tick() }
        let recorder = recorder
        meetingMuted = nil
        // The call panel knows the app, and so does a Start by hand during a call Shepit follows; otherwise it was only
        // guessed from window titles, and the later looks walk every app.
        meetingMute = MuteWatch(muteButton, app: fromCall || callOffer.current?.app == app ? app : nil, browser: callOffer.current?.browser) { [weak self, weak session] event in
            switch event {
            case .muted(let muted):
                session?.micMuted(muted, at: recorder.streamPosition)
                self?.meetingMuted = muted
            case .leftBeforeJoining(let app):
                if let self, let session, self.meeting === session { self.callEvent(.leftBeforeJoining(app)) }
            }
        }
        // With Language for each meeting on, the language before any notice (meeting languages spec §7).
        let shown = named.map { String(localized: "Language: \(ShepitCore.Settings.languageTitle($0))") } ?? ""
        panel.message("Meeting transcript started", detail: [shown, startNotices.items.joined(separator: " ")].filter { !$0.isEmpty }.joined(separator: " · "),
                      symbol: .started)
        refreshStatus()
        callEvent(.sessionStarted(byPanel: fromCall))
    }

    /// A finished transcript of a call without a single entry leaves nothing behind (call offer design §5.4):
    /// no note, no name in `meeting-names.json`, the earlier `last-meeting`. Called in place of `recordMeeting`.
    func removeEmptyMeeting() {
        guard let meeting, meeting.removeEmptyNote() else { return }
        panel.message("Empty meeting transcript removed", symbol: .info)
        restoreMeetingNames()
    }

    /// Puts `meeting-names.json` back as it was before this transcript's name was added.
    private func restoreMeetingNames() {
        if let names = meetingNamesBefore {
            do {
                try MeetingNames.save(names, to: Paths.dataDir.appending(path: MeetingNames.fileName))
            } catch {
                NSLog("Shepit meeting names: %@", loggable(error))
            }
        }
        meetingNamesBefore = nil
    }

    /// One stats row per meeting: numbers and the engine only (`05-statistics.md` §1).
    func recordMeeting(_ record: MeetingRecord) {
        recordStats { try $0.insertMeeting(record) }
    }

    /// Recognition for meetings: the `meetings` engine, segment times, and what `MeetingDictionary` gives (dictation's prompt
    /// and the replace rules while `meetingDictionary` is on). Taken at Start, like the engine (spec §6: changes apply to the next
    /// session); the language is the session's, for each phrase.
    private func meetingServices() -> MeetingServices {
        let models = models
        let meeting = MeetingDictionary(dictionaryStore.dictionary, on: settings.meetingDictionary)
        // Never dictation's `language`: each phrase sets the session's below.
        let template = meeting.apply(to: request([], language: settings.meetingLanguage, segments: true))
        return MeetingServices(
            makeVAD: { SileroDetector(vad: try SileroVAD()) },
            transcribe: { samples, leaning, language in
                var request = template
                request.samples = samples
                request.leaning = leaning
                request.language = Language(rawValue: language) ?? .auto
                return try await meeting.finish(MeetingLanguage.transcribe(request) { try await models.transcribe(.meetings, $0) })
            },
            speakers: speakerDetector(), keptCalls: { [unowned self] in self.settings.failedAudioHours > 0 ? Paths.failedDir : nil })
    }

    /// The meeting-name dialog: prefilled with the detected name; Enter accepts, Cancel returns nil. A name
    /// found by `later` while the dialog is open fills the field, unless something was typed already. With a `language`,
    /// a Language row under the name (meeting languages spec §6), which `follow` moves with the later look until it is
    /// picked by hand.
    private func askMeetingName(_ detected: String, recent: [String], later: LaterScan, language: String?,
                                follow: @escaping @MainActor (MeetingApps.Scan) -> String?) async -> (name: String, language: String?)? {
        let alert = NSAlert()
        alert.messageText = String(localized: "Meeting name")
        alert.informativeText = recent.isEmpty ? String(localized: "Used in the note's file name. Leave empty for none.")
            : String(localized: "Used in the note's file name. Leave empty for none. ▾ lists recent names.")
        // A combo box: type a name or pick one used before (kept locally in meeting-names.json).
        let field = NSComboBox(frame: NSRect(x: 0, y: 0, width: 320, height: 26))
        field.stringValue = detected
        field.addItems(withObjectValues: recent)
        field.numberOfVisibleItems = 12
        field.completes = true
        let languages = ShepitCore.Settings.languages
        let popup = language.map { language in
            let popup = NSPopUpButton(frame: .zero, pullsDown: false)
            popup.addItems(withTitles: languages.map(\.title))
            popup.selectItem(at: languages.firstIndex { $0.value == language } ?? 0)
            popup.setAccessibilityLabel(String(localized: "Language"))
            return popup
        }
        let firstLanguage = popup?.indexOfSelectedItem
        if let popup {
            let label = NSTextField(labelWithString: String(localized: "Language"))
            label.sizeToFit()
            popup.sizeToFit()
            label.setFrameOrigin(NSPoint(x: 0, y: (popup.frame.height - label.frame.height) / 2))
            popup.setFrameOrigin(NSPoint(x: label.frame.maxX + 8, y: 0))
            field.setFrameOrigin(NSPoint(x: 0, y: popup.frame.height + 8))
            let rows = NSView(frame: NSRect(x: 0, y: 0, width: field.frame.width, height: field.frame.maxY))
            [field, label, popup].forEach(rows.addSubview)
            alert.accessoryView = rows
        } else {
            alert.accessoryView = field
        }
        alert.window.initialFirstResponder = field
        alert.addButton(withTitle: String(localized: "Start"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        let filler = later.task.map { task in
            Task { @MainActor in
                guard let scan = await task.value else { return }
                later.result = scan
                if field.stringValue == detected, let name = scan.detected.title {
                    field.stringValue = name
                    field.currentEditor()?.selectAll(nil)
                }
                // Unless picked by hand, as the name above.
                if let popup, popup.indexOfSelectedItem == firstLanguage, let language = follow(scan),
                   let index = languages.firstIndex(where: { $0.value == language }) {
                    popup.selectItem(at: index)
                }
            }
        }
        let response = await alert.ask()
        filler?.cancel()
        guard response == .alertFirstButtonReturn else { return nil }
        return (field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines), popup.map { languages[$0.indexOfSelectedItem].value })
    }

    func openMeetingsFolder() {
        let folder = settings.meetingsFolderURL(home: Paths.home)
        do {
            try OwnerOnly.folder(folder)
        } catch {
            showAlert(String(localized: "Can't create \(folder.path): \(error.localizedDescription)"))
            return
        }
        NSWorkspace.shared.open(folder)
    }

    /// Quit mid-session: ask first (spec §5.10). Returns false when the user keeps the app running.
    func confirmQuitDuringMeeting() -> Bool {
        guard meetingActive else { return true }
        let alert = NSAlert()
        alert.messageText = String(localized: "A meeting transcript is recording")
        alert.informativeText = String(localized: "Quitting stops it. What was written stays in the note, marked as interrupted.")
        alert.alertStyle = .warning
        alert.addButton(withTitle: String(localized: "Quit"))
        alert.addButton(withTitle: String(localized: "Keep recording"))
        return alert.runInFront() == .alertFirstButtonReturn
    }

    func interruptMeeting() {
        if let session = meeting, session.state.isActive {
            session.interrupt()
            addToMeetings(session.config.noteFile, you: session.config.myName, start: session.startedAt,
                          duration: Date().timeIntervalSince(session.startedAt), session: session)
        }
        meetingTimer?.cancel()
        meetingTimer = nil
        meetingMute?.cancel()
        meetingMute = nil
    }

    /// whisper.cpp's Metal device asserts in its static destructor if a context is still alive at exit():
    /// unload every engine before quitting.
    func prepareToQuit() async {
        interruptMeeting()
        if let page = mainWindow.navigation.setup { mainWindow.navigation.onSetupLeft(page) } // macOS's Quit & Reopen after a permission
        await models.setChoices([:])
    }
}

struct SileroDetector: VoiceDetector {
    let vad: SileroVAD
    func probability(_ frame: [Float]) async throws -> Float { try await vad.probability(frame) }
}

/// The shared microphone as a meeting stream.
@MainActor
final class MicSource: MeetingAudioSource {
    private let recorder: AudioRecorder
    private let device: String

    init(recorder: AudioRecorder, device: String) {
        self.recorder = recorder
        self.device = device
    }

    func start(onSamples: @escaping @Sendable ([Float], Int) -> Void, onFailure: @escaping @MainActor (String) -> Void) throws -> String? {
        recorder.onStreamLost = onFailure
        return try recorder.startStream(deviceName: device, onSamples: onSamples)
    }

    func stop() {
        recorder.stopStream()
        recorder.onStreamLost = nil
    }
}

/// The call tap as a meeting stream.
@MainActor
final class CallTapSource: MeetingAudioSource {
    private let tap = CallTap()

    func start(onSamples: @escaping @Sendable ([Float], Int) -> Void, onFailure: @escaping @MainActor (String) -> Void) throws -> String? {
        tap.onSamples = onSamples
        tap.onFailure = onFailure
        try tap.start()
        return nil
    }

    func stop() { tap.stop() }
}

/// A look at the meeting apps still running while the name dialog is open.
@MainActor
final class LaterScan {
    var task: Task<MeetingApps.Scan?, Never>?
    var result: MeetingApps.Scan?
}
