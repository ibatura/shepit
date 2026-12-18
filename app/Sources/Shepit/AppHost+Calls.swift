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
                    case .took(let bundleID, let pid):
                        if let source = CallSource(bundleID: bundleID) { self?.callEvent(.took(source, pid: pid)) }
                    case .released(let pid):
                        self?.callEvent(.released(pid: pid))
                    }
                }
            }
        }
        watch.start()
        callWatch = watch
    }

    /// Feeds the state machine, does what it asks, and shows its panel. Returns the effects.
    @discardableResult
    func callEvent(_ event: CallOffer.Event) -> [CallOffer.Effect] {
        // A press leaves a line, so a lost one can be told from a late one (the author, 2026-12-16). No call names.
        if event == .pressedMain || event == .pressedOther {
            NSLog("Shepit call panel: %@ pressed on %@", event == .pressedMain ? "main" : "other", callOffer.panel?.text.main ?? "no panel")
        }
        let effects = callOffer.handle(event, at: Date(), settings: settings, pointerOnPanel: callPanel.hasPointer)
        // The panel first: an effect can open a dialog and stay in it.
        if let shown = callOffer.panel {
            callPanel.show(shown, language: callOffer.language(settings), onMain: { [unowned self] in self.callEvent(.pressedMain) },
                           onOther: { [unowned self] in self.callEvent(.pressedOther) },
                           onLanguage: { [unowned self] in self.callEvent(.languageChosen($0)) })
        } else {
            callPanel.hide()
        }
        // A name found after the call is gone must not land on the next call.
        if callOffer.current == nil { callNameLookup?.cancel() }
        // The timer runs only while time alone can change something.
        if callOffer.needsTick {
            // Also under a dialog or an open menu: the next call's offer and the stop countdown don't wait for it.
            callTicker = callTicker ?? TimerBox(repeating: 1, underDialogs: true) { [unowned self] in self.callEvent(.tick) }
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
        case .lookForMeet:
            Task.detached {
                // Titles of browser windows and tabs only; a Teams window must not hide a Meet tab.
                let windows = MeetingApps.scan(limit: 2, depth: .titles).windows.filter { MeetingTitle.browsers.contains($0.app) }
                let found = MeetingTitle.detect(windows).app == .meet
                await MainActor.run { _ = self.callEvent(.meetFound(found)) }
            }
        case .lookForName:
            guard let app = callOffer.current?.app else { return }
            // A repeating meeting (same time last week, or daily) is named like last time, at once.
            let names = MeetingNames.load(Paths.dataDir.appending(path: MeetingNames.fileName))
            if let remembered = MeetingNames.repeating(names, at: Date(), app: app.rawValue) { callEvent(.remembered(remembered)) }
            callNameLookup?.cancel()
            callNameLookup = Task {
                // The name the app shows wins. The call window's tree can still be building: look up to 5 times, as Start does.
                for attempt in 0..<5 {
                    if attempt > 0 { try? await Task.sleep(for: .seconds(1)) }
                    if Task.isCancelled { return }
                    let found = await Task.detached {
                        // Only the windows of the call's own kind: a Teams window must not hide the Meet call's name.
                        var scan = MeetingApps.scan(limit: 2)
                        scan.windows = scan.windows.filter { MeetingTitle.browsers.contains($0.app) == (app == .meet) }
                        return scan.detected
                    }.value
                    if Task.isCancelled { return }
                    if found.app == app, let name = found.title {
                        self.callEvent(.named(name))
                        return
                    }
                }
            }
        case .start(let title, let app, let language):
            if startingByHand {
                break // the name dialog is open: that Start decides
            } else if let missing = meetingMissing {
                panel.message("Meeting transcript not started", detail: missing, symbol: .warning)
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
}
