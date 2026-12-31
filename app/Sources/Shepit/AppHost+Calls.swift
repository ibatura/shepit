import AppKit
import ShepitCore

/// Offers a meeting transcript when a call starts (call offer design §5): `CallWatch` says which app holds
/// the microphone, `CallOffer` decides, `CallPanel` shows it.
extension AppHost {
    func startCallWatch() {
        let watch = CallWatch { [weak self] change in
            // The main queue keeps the changes in order; separate Tasks would not.
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    switch change {
                    case .took(let bundleID, let app, let pid):
                        if let source = CallSource(bundleID: bundleID, app: app, safariRuns: MeetingApps.safariRuns) { self?.callEvent(.took(source, pid: pid)) }
                    case .released(let pid):
                        self?.callEvent(.released(pid: pid))
                    }
                }
            }
        }
        watch.start()
        callWatch = watch
        callPanel.onPointer = { [unowned self] in Task { self.callEvent(.tick) } } // after the event that moved or hid the panel
    }

    /// Feeds the state machine, does what it asks, and shows its panel. Returns the effects.
    @discardableResult
    func callEvent(_ event: CallOffer.Event) -> [CallOffer.Effect] {
        // A press leaves a line, so a lost one can be told from a late one (the author, 2026-12-16). No call names.
        if event == .pressedMain || event == .pressedOther {
            NSLog("Shepit call panel: %@ pressed on %@", event == .pressedMain ? "main" : "other", callOffer.panel?.text.main ?? "no panel")
        }
        let effects = callOffer.handle(event, at: Date(), settings: settings, pointerOnPanel: callPanel.hasPointer())
        // The panel first: an effect can open a dialog and stay in it.
        if let shown = callOffer.panel {
            callPanel.show(shown, language: callOffer.language(settings), onMain: { [unowned self] in self.callEvent(.pressedMain) },
                           onOther: { [unowned self] in self.callEvent(.pressedOther) },
                           onLanguage: { [unowned self] in self.callEvent(.languageChosen($0)) })
        } else {
            callPanel.hide()
        }
        // A name found after its call is gone, or after another took its place, must not land on that one.
        let current = callOffer.current
        if current?.app != callNameApp || current?.browser != callNameBrowser { callNameLookup?.cancel() }
        if let browser = current?.browser { meetingMute?.look(in: browser) } // joined again in another browser, the transcript goes on
        // Over, or another app's call goes on in its transcript.
        let ended = if case .ended = callOffer.panel { true } else { false }
        if ended || (current != nil && current?.app != .meet) { meetingMute?.callEnded() }
        // The timer runs only while time alone can change something.
        if callOffer.needsTick {
            // Also under a dialog or an open menu: the next call's offer and the stop countdown don't wait for it.
            callTicker = callTicker ?? TimerBox(repeating: 1, underMenus: true) { [unowned self] in self.callEvent(.tick) }
        } else {
            callTicker?.cancel()
            callTicker = nil
        }
        for effect in effects { run(effect) }
        refreshStatus() // Home shows the call that runs now
        return effects
    }

    private func run(_ effect: CallOffer.Effect) {
        switch effect {
        case .lookFor(let app, let browser):
            Task.detached {
                let found = MeetingApps.sees(app, browser: browser)
                await MainActor.run { _ = self.callEvent(.found(app, found, browser: browser)) }
            }
        case .lookForName:
            guard let app = callOffer.current?.app else { return }
            let browser = callOffer.current?.browser
            // A repeating meeting (same time last week, or daily) is named like last time, at once.
            let names = MeetingNames.load(Paths.dataDir.appending(path: MeetingNames.fileName))
            if let remembered = MeetingNames.repeating(names, at: Date(), app: app.rawValue) { callEvent(.remembered(remembered)) }
            callNameLookup?.cancel()
            callNameApp = app
            callNameBrowser = browser
            callNameLookup = Task {
                // The name the app shows wins. The call window's tree can still be building: look up to 5 times, as Start does.
                for attempt in 0..<5 {
                    if attempt > 0 { try? await Task.sleep(for: .seconds(1)) }
                    if Task.isCancelled { return }
                    // Only the call's own app: a Teams window must not hide the Meet call's name.
                    let found = await Task.detached { MeetingApps.scan(limit: 2, only: app, browser: browser).detected }.value
                    if Task.isCancelled { return }
                    if found.app == app, let name = found.title {
                        self.callEvent(.named(name))
                        return
                    }
                }
            }
        case .start(let title, let app, let language):
            // A start that can't happen says why, and the offer comes back (known bugs design §4.4).
            if startingByHand {
                Dialogs.showOpen() // that Start's name dialog, if it is open: it decides
                callEvent(.startRefused)
            } else if !canStartMeeting() {
                callEvent(.startRefused)
            } else if Permissions.microphoneNotAsked {
                startOnceAllowed(app)
            } else {
                startMeeting(title: title, app: app, fromCall: true, language: language)
            }
        case .stop:
            Task { await meeting?.stop() }
        case .removeEmptyNote:
            removeEmptyMeeting()
        case .namePeople:
            mainWindow.sections.meetings.chooseLastAdded()
            showWindow(.meetings)
        case .record(let outcome, let app):
            recordStats { try $0.insertOffer(OfferRow(time: Date(), app: app, outcome: outcome)) }
        }
    }

    /// The first meeting on a new Mac (known bugs design §7): the start waits for macOS's microphone prompt, then goes on
    /// with the call as it is by then. Refused, it fails as any other and says where to allow it.
    private func startOnceAllowed(_ app: CallApp) {
        let asking = waitsForMicrophone != nil
        waitsForMicrophone = app
        guard !asking else { return } // a second Start while the prompt is up: its answer starts the latest one
        panel.message("Allow the microphone", detail: String(localized: "The transcript starts once it is allowed."), symbol: .info)
        Task {
            _ = await Permissions.askMicrophone()
            let app = waitsForMicrophone
            waitsForMicrophone = nil
            // Forgotten when its call is over, or when macOS gave no answer (it would only be asked again).
            callEvent(callOffer.current?.app == app && !Permissions.microphoneNotAsked ? .startCurrent : .startRefused)
        }
    }
}
