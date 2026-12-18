import Foundation
import Testing
@testable import ShepitCore

struct CallOfferTests {
    /// A state machine with a clock in seconds.
    private struct Machine {
        var offer = CallOffer()
        var settings = Settings.defaults
        var log: [CallOffer.Effect] = []

        @discardableResult mutating func send(_ event: CallOffer.Event, at seconds: Double, pointer: Bool = false) -> [CallOffer.Effect] {
            let effects = offer.handle(event, at: Date(timeIntervalSinceReferenceDate: seconds), settings: settings, pointerOnPanel: pointer)
            log += effects
            return effects
        }

        /// Teams takes the microphone at 0 and the offer is up at 3.
        mutating func teamsCall() {
            send(.took(.app(.teams), pid: 1), at: 0)
            send(.tick, at: 3)
        }

        var panel: CallOffer.Panel? { offer.panel }
    }

    @Test func bundleIDsOfTheProbedProcesses() {
        #expect(CallSource(bundleID: "com.microsoft.teams2.modulehost") == .app(.teams))
        #expect(CallSource(bundleID: "us.zoom.xos") == .app(.zoom))
        #expect(CallSource(bundleID: "com.google.Chrome.helper") == .checked(.meet))
        #expect(CallSource(bundleID: "com.microsoft.edgemac") == .checked(.meet))
        // Slack's helper holds the microphone in a huddle (Slack calls design §4, probe of 2026-12-11).
        #expect(CallSource(bundleID: "com.tinyspeck.slackmacgap.helper") == .checked(.slack))
        #expect(CallSource(bundleID: "com.tinyspeck.slackmacgap") == .checked(.slack))
        #expect(CallSource(bundleID: "com.anthropic.claudefordesktop.helper") == nil)
        #expect(CallSource(bundleID: "dev.shepit.Shepit") == nil)
        #expect(CallSource(bundleID: "") == nil)
    }

    @Test func theCurrentCallIsKnownFromTheOfferUntilTheRelease() {
        var m = Machine()
        m.send(.took(.app(.teams), pid: 1), at: 0)
        #expect(m.offer.current == nil) // not a call before the hold
        m.send(.tick, at: 3)
        #expect(m.offer.current == CallOffer.Current(name: nil, app: .teams))
        m.send(.named("Weekly sync"), at: 4)
        m.send(.pressedOther, at: 5) // "Not this call": Start in the window still works
        #expect(m.offer.current == CallOffer.Current(name: "Weekly sync", app: .teams))
        m.send(.released(pid: 1), at: 6)
        #expect(m.offer.current == nil)
    }

    @Test func underThreeSecondsOfMicrophoneIsNoCall() {
        var m = Machine()
        m.send(.took(.app(.zoom), pid: 1), at: 0)
        m.send(.tick, at: 2)
        #expect(m.panel == nil)
        m.send(.released(pid: 1), at: 2.5)
        m.send(.tick, at: 6)
        #expect(m.panel == nil && m.log.isEmpty)
        #expect(!m.offer.needsTick)
    }

    @Test func teamsAndZoomGetAnOfferAtThreeSeconds() {
        var m = Machine()
        m.send(.took(.app(.zoom), pid: 1), at: 0)
        #expect(m.offer.needsTick)
        #expect(m.send(.tick, at: 3) == [.lookForName])
        #expect(m.panel == .offer(title: "Zoom call", app: .zoom, hidesIn: 15))
    }

    @Test func theNameFillsInWhenFound() {
        var m = Machine()
        m.teamsCall()
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
        m.send(.named("Weekly sync"), at: 4)
        #expect(m.panel == .offer(title: "Weekly sync", app: .teams, hidesIn: 14))
        #expect(m.send(.pressedMain, at: 5) == [.start(title: "Weekly sync", app: .teams)])
        #expect(m.send(.sessionStarted(byPanel: true), at: 5) == [.record(.started, app: .teams)])
        #expect(m.panel == nil)
    }

    @Test func homesStartCountsAsTheOffersStartOnlyWhileTheOfferIsUp() {
        var m = Machine()
        #expect(m.send(.startCurrent, at: 0) == []) // no call
        m.teamsCall()
        m.send(.named("Weekly sync"), at: 4)
        #expect(m.send(.startCurrent, at: 5) == [.start(title: "Weekly sync", app: .teams)])
        #expect(m.send(.sessionStarted(byPanel: true), at: 5) == [.record(.started, app: .teams)])
        #expect(m.send(.startCurrent, at: 6) == []) // a transcript runs

        var n = Machine()
        n.teamsCall()
        n.send(.pressedOther, at: 4) // Not this call: counted as dismissed
        #expect(n.send(.startCurrent, at: 10) == [.start(title: nil, app: .teams)])
        #expect(n.send(.sessionStarted(byPanel: true), at: 10) == []) // not counted a second time
    }

    @Test func aStartThatFailedIsNotCounted() {
        var m = Machine()
        m.teamsCall()
        #expect(m.send(.pressedMain, at: 5) == [.start(title: nil, app: .teams)])
        // The host could not start; a transcript started by hand later is not the panel's.
        #expect(m.send(.sessionStarted(byPanel: false), at: 20) == [])
        #expect(m.send(.sessionStarted(byPanel: true), at: 30) == [])
    }

    /// A start the host refuses (the name dialog is open, no model, no microphone) gives the offer back (known bugs design
    /// §4.4), after an automatic one too, as an offer: a countdown would only run into the same refusal.
    @Test(arguments: [CallMode.offer, .auto]) func aRefusedStartGivesTheOfferBack(mode: CallMode) {
        var m = Machine()
        m.settings.callModes[.teams] = mode
        m.teamsCall()
        if mode == .auto { m.send(.tick, at: 8) } else { m.send(.pressedMain, at: 8) }
        #expect(m.log.contains(.start(title: nil, app: .teams)) && m.panel == nil)
        m.send(.startRefused, at: 9)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
        #expect(m.send(.pressedMain, at: 10) == [.start(title: nil, app: .teams)])
        #expect(m.send(.sessionStarted(byPanel: true), at: 11) == [.record(.started, app: .teams)])
    }

    @Test func aRefusedStartFromHomeBringsNoOfferForAnAnsweredCall() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedOther, at: 4)
        #expect(m.send(.startCurrent, at: 10) == [.start(title: nil, app: .teams)])
        m.send(.startRefused, at: 11)
        #expect(m.panel == nil && m.offer.current?.app == .teams)
    }

    /// macOS's microphone prompt can stay up for long: the call may be over when it is answered.
    @Test func aStartWhoseCallEndedIsForgotten() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.released(pid: 1), at: 20)
        m.send(.tick, at: 23)
        m.send(.startRefused, at: 30)
        #expect(m.panel == nil && m.offer.current == nil)
        m.send(.took(.app(.zoom), pid: 2), at: 100)
        m.send(.tick, at: 103)
        m.send(.pressedOther, at: 104)
        m.send(.startCurrent, at: 105)
        #expect(m.send(.sessionStarted(byPanel: true), at: 105) == []) // not counted as the Teams offer's
    }

    /// The prompt answered: the host asks for the call that runs, and it still counts as its offer's start.
    @Test func aStartThatWaitedForThePromptIsCountedOnce() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.named("Weekly sync"), at: 6)
        #expect(m.send(.startCurrent, at: 20) == [.start(title: "Weekly sync", app: .teams)])
        #expect(m.send(.sessionStarted(byPanel: true), at: 20) == [.record(.started, app: .teams)])
    }

    /// A browser counts with a Meet tab, Slack with a huddle window (Slack calls design §4).
    @Test(arguments: [CallApp.meet, .slack]) func aCheckedHolderCountsOnceItsCallIsSeen(app: CallApp) {
        var m = Machine()
        m.send(.took(.checked(app), pid: 7), at: 0)
        #expect(m.send(.tick, at: 3) == [.lookFor(app)])
        #expect(m.send(.found(app, false), at: 3.5) == [])
        #expect(m.send(.tick, at: 13) == [])
        #expect(m.send(.tick, at: 13.5) == [.lookFor(app)])
        #expect(m.send(.found(app, true), at: 14) == [.lookForName])
        #expect(m.panel == .offer(title: "\(app.title) call", app: app, hidesIn: 15))
    }

    /// Slack takes the microphone, lets it go about 3 s later and takes it again (Slack calls design §4.1). A name lookup
    /// is dropped while the microphone is released, so the call asks for its name again.
    @Test func slackTakenAgainAfterTheLookIsAskedItsNameAgain() {
        var m = Machine()
        m.send(.took(.checked(.slack), pid: 7), at: 0)
        #expect(m.send(.tick, at: 3) == [.lookFor(.slack)])
        #expect(m.send(.found(.slack, true), at: 3.2) == [.lookForName])
        m.send(.released(pid: 7), at: 3.3)
        #expect(m.offer.current == nil)
        #expect(m.send(.took(.checked(.slack), pid: 7), at: 4.3) == [.lookForName])
        m.send(.named("Olena"), at: 5)
        #expect(m.panel == .offer(title: "Olena", app: .slack, hidesIn: 14))
        #expect(m.offer.current == .init(name: "Olena", app: .slack))
    }

    @Test func slackTakenAgainBeforeTheLookIsLookedAtOnce() {
        var m = Machine()
        m.send(.took(.checked(.slack), pid: 7), at: 0)
        m.send(.released(pid: 7), at: 2.9)
        m.send(.tick, at: 3)
        #expect(m.send(.took(.checked(.slack), pid: 7), at: 3.9) == [])
        for second in 4...6 { #expect(m.send(.tick, at: Double(second)) == []) }
        #expect(m.send(.tick, at: 7) == [.lookFor(.slack)])
        #expect(m.send(.found(.slack, true), at: 7.2) == [.lookForName])
        #expect(m.log == [.lookFor(.slack), .lookForName])
    }

    @Test func slackTakenAgainWhileTheChoiceWaitsForTheNameIsAskedItsNameAgain() {
        var m = Machine()
        m.settings.callRules = [CallRule(app: .slack, match: .contains, text: "Olena", then: .auto)]
        m.send(.took(.checked(.slack), pid: 7), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(.slack, true), at: 3.2)
        m.send(.released(pid: 7), at: 3.3)
        #expect(m.send(.took(.checked(.slack), pid: 7), at: 4.3) == [.lookForName])
        m.send(.named("Olena"), at: 5)
        #expect(m.panel == .autoStart(title: "Olena", app: .slack, startsIn: 5))
    }

    /// The look's answer came while the microphone was released: the host drops that `.lookForName`, the retake asks again.
    @Test func slackSeenWhileReleasedIsAskedItsNameOnTheRetake() {
        var m = Machine()
        m.send(.took(.checked(.slack), pid: 7), at: 0)
        m.send(.tick, at: 3)
        m.send(.released(pid: 7), at: 3.1)
        #expect(m.send(.found(.slack, true), at: 3.2) == [.lookForName])
        #expect(m.offer.current == nil)
        #expect(m.send(.took(.checked(.slack), pid: 7), at: 4.1) == [.lookForName])
    }

    @Test func aCallWithItsNameOrDismissedTakenAgainAsksNothing() {
        var m = Machine()
        m.send(.took(.checked(.slack), pid: 7), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(.slack, true), at: 3.2)
        m.send(.named("Olena"), at: 3.5)
        m.send(.released(pid: 7), at: 4)
        #expect(m.send(.took(.checked(.slack), pid: 7), at: 5) == [])
        #expect(m.panel == .offer(title: "Olena", app: .slack, hidesIn: 14))
        var dismissed = Machine()
        dismissed.send(.took(.checked(.slack), pid: 7), at: 0)
        dismissed.send(.tick, at: 3)
        dismissed.send(.found(.slack, true), at: 3.2)
        dismissed.send(.pressedOther, at: 3.5)
        dismissed.send(.released(pid: 7), at: 4)
        #expect(dismissed.send(.took(.checked(.slack), pid: 7), at: 5) == [])
    }

    /// Chrome holds the microphone for a page that isn't Meet, and a Slack huddle starts meanwhile; or the reverse. The
    /// new one is looked at in its 3 s, not after the first one's 10 s wait.
    @Test(arguments: zip([CallApp.meet, .slack], [CallApp.slack, .meet]))
    func anUnseenCheckedHolderGivesWayToAnotherKind(first: CallApp, second: CallApp) {
        var m = Machine()
        m.send(.took(.checked(first), pid: 7), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(first, false), at: 3.5)
        #expect(m.send(.took(.checked(second), pid: 8), at: 5) == [])
        #expect(m.send(.tick, at: 8) == [.lookFor(second)])
        #expect(m.send(.found(second, true), at: 8.5) == [.lookForName])
        #expect(m.panel == .offer(title: "\(second.title) call", app: second, hidesIn: 15))
    }

    /// Two unseen holders of different kinds pass the call between them, and each is still looked at every 10 s at most.
    @Test func twoUnseenHoldersAreEachLookedAtEveryTenSeconds() {
        var m = Machine()
        m.send(.took(.checked(.meet), pid: 7), at: 0)
        #expect(m.send(.tick, at: 3) == [.lookFor(.meet)])
        m.send(.found(.meet, false), at: 3.5)
        m.send(.took(.checked(.slack), pid: 8), at: 5)
        #expect(m.send(.tick, at: 8) == [.lookFor(.slack)])
        #expect(m.send(.found(.slack, false), at: 8.5) == []) // Meet's turn again, but it was looked at 5.5 s ago
        for second in 9...12 { #expect(m.send(.tick, at: Double(second)) == []) }
        #expect(m.send(.tick, at: 13) == [.lookFor(.meet)])
        m.send(.found(.meet, false), at: 13.5)
        for second in 14...17 { #expect(m.send(.tick, at: Double(second)) == []) }
        #expect(m.send(.tick, at: 18) == [.lookFor(.slack)])
        #expect(m.send(.found(.slack, true), at: 18.5) == [.lookForName])
        #expect(m.panel == .offer(title: "Slack call", app: .slack, hidesIn: 15))
    }

    /// While the first one's look runs, the other kind waits for its answer, then is looked at in its turn.
    @Test(arguments: zip([CallApp.meet, .slack], [CallApp.slack, .meet]))
    func anotherKindWaitsForALookThatRuns(first: CallApp, second: CallApp) {
        var m = Machine()
        m.send(.took(.checked(first), pid: 7), at: 0)
        m.send(.tick, at: 3)
        #expect(m.send(.took(.checked(second), pid: 8), at: 3.2) == [])
        #expect(m.send(.found(first, false), at: 3.5) == [])
        #expect(m.send(.tick, at: 6.5) == [.lookFor(second)])
        #expect(m.send(.found(second, true), at: 7) == [.lookForName])
        #expect(m.panel == .offer(title: "\(second.title) call", app: second, hidesIn: 15))
    }

    /// A look's answer for another app (a slow look that outlived its call) changes nothing.
    @Test func anAnswerForAnotherAppChangesNothing() {
        var m = Machine()
        m.send(.took(.checked(.meet), pid: 7), at: 0)
        m.send(.tick, at: 3)
        #expect(m.send(.found(.slack, true), at: 3.5) == [])
        #expect(m.panel == nil)
        #expect(m.send(.found(.meet, true), at: 4) == [.lookForName])
        #expect(m.panel == .offer(title: "\(CallApp.meet.title) call", app: .meet, hidesIn: 15))
    }

    @Test(arguments: [CallApp.meet, .slack]) func offersOffOrAppOffGivesNothing(app: CallApp) {
        // An app set to Off is not watched (settings review design §7.1).
        var m = Machine()
        m.settings.callModes = [:]
        m.teamsCall()
        #expect(m.panel == nil && m.log.isEmpty && m.offer.current == nil && !m.offer.needsTick)

        var n = Machine()
        n.settings.callModes = [.zoom: .offer, app == .meet ? .slack : .meet: .offer] // the other checked kind is on
        n.teamsCall()
        n.send(.took(.checked(app), pid: 2), at: 4)
        n.send(.tick, at: 8)
        #expect(n.panel == nil && n.log.isEmpty && !n.offer.needsTick)
    }

    @Test func theOfferHidesByTime() {
        var m = Machine()
        m.teamsCall()
        m.send(.tick, at: 10)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 8))
        #expect(m.send(.tick, at: 18) == [.record(.hidden, app: .teams)])
        #expect(m.panel == nil && !m.offer.needsTick)
    }

    /// A Start pressed in the offer's last second was lost: the tick hid it between the mouse going down and up
    /// (the author, 2026-12-16).
    @Test func anOfferWaitsWhileThePointerIsOnIt() {
        var m = Machine()
        m.teamsCall() // offered at 3: hides at 18
        m.send(.tick, at: 17)
        #expect(m.send(.tick, at: 18, pointer: true) == []) // first seen now, so on since the tick before
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 1))
        m.send(.tick, at: 19, pointer: true)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 1))
        #expect(m.send(.tick, at: 20) == []) // the pointer left: the count goes on from where it stood
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 1))
        #expect(m.send(.tick, at: 21) == [.record(.hidden, app: .teams)])

        var pressed = Machine()
        pressed.teamsCall()
        pressed.send(.tick, at: 17)
        pressed.send(.tick, at: 18, pointer: true)
        #expect(pressed.send(.pressedMain, at: 18.4, pointer: true) == [.start(title: nil, app: .teams)])
    }

    @Test func thePointerHoldsAnOfferUpForTenSecondsAtMost() {
        var m = Machine()
        m.teamsCall()
        m.send(.tick, at: 17)
        m.send(.tick, at: 18, pointer: true) // on since 17
        m.send(.tick, at: 27, pointer: true)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 1))
        #expect(m.send(.tick, at: 28, pointer: true) == [.record(.hidden, app: .teams)])
    }

    @Test func theStartAndStopCountdownsWaitForThePointerToo() {
        var m = Machine()
        m.settings.callModes[.teams] = .auto
        m.teamsCall() // starts at 8
        m.send(.tick, at: 7)
        #expect(m.send(.tick, at: 8, pointer: true) == [])
        #expect(m.panel == .autoStart(title: "Teams call", app: .teams, startsIn: 1))
        #expect(m.send(.tick, at: 9) == []) // on from 7 to 9
        #expect(m.send(.tick, at: 10) == [.start(title: nil, app: .teams)])
        m.send(.sessionStarted(byPanel: true), at: 10)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        #expect(m.panel == .ended(stopsIn: 10))
        m.send(.tick, at: 112)
        #expect(m.send(.tick, at: 113, pointer: true) == [])
        #expect(m.panel == .ended(stopsIn: 1))
        #expect(m.send(.tick, at: 114) == [])
        #expect(m.send(.tick, at: 115) == [.stop])
    }

    @Test func zeroSecondsKeepsTheOfferUntilAButton() {
        var m = Machine()
        m.settings.callOfferSeconds = 0
        m.teamsCall()
        m.send(.tick, at: 600)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: nil))
    }

    @Test func aDismissedCallGetsNoSecondOfferButTheNextCallDoes() {
        var m = Machine()
        m.teamsCall()
        #expect(m.send(.pressedOther, at: 4) == [.record(.dismissed, app: .teams)])
        m.send(.tick, at: 60)
        #expect(m.panel == nil)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        m.send(.took(.app(.teams), pid: 1), at: 200)
        m.send(.tick, at: 203)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
    }

    @Test func automaticStartCountsDownAndStarts() {
        var m = Machine()
        m.settings.callModes[.teams] = .auto
        m.teamsCall()
        #expect(m.panel == .autoStart(title: "Teams call", app: .teams, startsIn: 5))
        m.send(.tick, at: 6)
        #expect(m.panel == .autoStart(title: "Teams call", app: .teams, startsIn: 2))
        #expect(m.send(.tick, at: 8) == [.start(title: nil, app: .teams)])
        #expect(m.send(.sessionStarted(byPanel: true), at: 8) == [.record(.startedAutomatically, app: .teams)])
        #expect(m.panel == nil)
    }

    @Test func dontRecordCancelsAutomaticStart() {
        var m = Machine()
        m.settings.callModes[.teams] = .auto
        m.teamsCall()
        m.send(.pressedOther, at: 4)
        m.send(.tick, at: 20)
        #expect(m.log == [.lookForName, .record(.dismissed, app: .teams)])
    }

    @Test func nothingStartsWithoutAClickWhenAutomaticStartIsOff() {
        var m = Machine()
        m.teamsCall()
        for second in stride(from: 4.0, to: 300, by: 1) { m.send(.tick, at: second) }
        #expect(!m.log.contains { if case .start = $0 { true } else { false } })
    }

    @Test func noOfferWhileATranscriptRunsAndNoneLaterForThatCall() {
        var m = Machine()
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.took(.app(.teams), pid: 1), at: 10)
        m.send(.tick, at: 13)
        #expect(m.panel == nil)
        m.send(.sessionStopping, at: 20)
        m.send(.sessionFinished(entries: 4, detail: "x"), at: 25)
        m.send(.pressedOther, at: 26)
        m.send(.tick, at: 40)
        #expect(m.panel == nil)
    }

    @Test func aCallThatStartsWhileTheLastTranscriptIsFinishingIsOfferedOnceItHas() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.sessionStopping, at: 100)
        m.send(.released(pid: 1), at: 101)
        m.send(.took(.app(.teams), pid: 2), at: 110)
        m.send(.tick, at: 113)
        #expect(m.panel == nil && m.offer.current == nil && !m.offer.needsTick) // nothing to count while it waits
        #expect(m.send(.sessionFinished(entries: 4, detail: "d"), at: 150) == [.lookForName])
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
        #expect(m.send(.pressedMain, at: 151) == [.start(title: nil, app: .teams)])
    }

    @Test func aCallThatEndsBeforeTheLastTranscriptHasFinishedGetsNoOffer() {
        var m = Machine()
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.sessionStopping, at: 100)
        m.send(.took(.app(.teams), pid: 2), at: 110)
        m.send(.tick, at: 113)
        m.send(.released(pid: 2), at: 120)
        m.send(.tick, at: 123)
        m.send(.sessionFinished(entries: 4, detail: "d"), at: 150)
        #expect(m.panel == .ready(detail: "d"))
    }

    @Test func aShortGapIsTheSameCall() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedOther, at: 4)
        m.send(.released(pid: 1), at: 50)
        m.send(.took(.app(.teams), pid: 1), at: 52)
        m.send(.tick, at: 60)
        #expect(m.panel == nil) // still the dismissed call
    }

    @Test func theOfferClosesWhenTheCallEnds() {
        var m = Machine()
        m.teamsCall()
        m.send(.released(pid: 1), at: 5)
        #expect(m.send(.tick, at: 8) == [.record(.hidden, app: .teams)])
        #expect(m.panel == nil && !m.offer.needsTick)
    }

    @Test func theTranscriptStopsWhenItsCallEnds() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 102)
        #expect(m.panel == nil)
        m.send(.tick, at: 103)
        #expect(m.panel == .ended(stopsIn: 10))
        #expect(m.send(.tick, at: 112) == [])
        #expect(m.send(.tick, at: 113) == [.stop])
        #expect(m.panel == nil)
    }

    /// Keep recording answers one end (known bugs design §4.1): pressed at a drop in the middle of a call, it must not
    /// silence the call's real end.
    @Test func keepRecordingKeepsItUntilTheNextCallEnds() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        m.send(.pressedMain, at: 105)
        #expect(m.panel == nil)
        // A holder that never counts as a call is no end.
        m.send(.took(.app(.zoom), pid: 2), at: 110)
        m.send(.released(pid: 2), at: 112)
        m.send(.tick, at: 116)
        #expect(m.panel == nil && !m.offer.needsTick)
        m.send(.took(.app(.teams), pid: 1), at: 200)
        m.send(.tick, at: 203)
        m.send(.released(pid: 1), at: 300)
        m.send(.tick, at: 303)
        #expect(m.panel == .ended(stopsIn: 10))
        #expect(m.send(.tick, at: 313) == [.stop])
    }

    @Test func keepRecordingWhileTheCallIsBeingTakenAgainAsksAtItsEnd() {
        var m = Machine()
        m.teamsCall()
        m.send(.sessionStarted(byPanel: false), at: 4)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        m.send(.took(.app(.teams), pid: 1), at: 104)
        m.send(.pressedMain, at: 105)
        m.send(.tick, at: 107)
        #expect(m.panel == nil)
        m.send(.released(pid: 1), at: 300)
        m.send(.tick, at: 303)
        #expect(m.panel == .ended(stopsIn: 10))
    }

    @Test func stopNowStopsAtOnce() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        #expect(m.send(.pressedOther, at: 104) == [.stop])
        #expect(m.panel == nil)
    }

    @Test func aTranscriptStartedByHandDuringACallBelongsToIt() {
        var m = Machine()
        m.teamsCall()
        m.send(.sessionStarted(byPanel: false), at: 5)
        #expect(m.panel == nil) // the offer closes
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        #expect(m.panel == .ended(stopsIn: 10))
    }

    /// Started before joining (known bugs design §4.1): the first call that starts while it records is its call.
    @Test func aTranscriptStartedByHandTakesTheFirstCallThatStartsWhileItRecords() {
        var m = Machine()
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.took(.app(.teams), pid: 1), at: 20)
        m.send(.tick, at: 23)
        #expect(m.panel == nil && m.log.isEmpty) // no offer: it records already
        m.send(.released(pid: 1), at: 600)
        m.send(.tick, at: 603)
        #expect(m.panel == .ended(stopsIn: 10))
        #expect(m.send(.tick, at: 613) == [.stop])
    }

    @Test(arguments: [CallApp.meet, .slack]) func aTranscriptStartedByHandTakesACheckedHoldersCallOnceSeen(app: CallApp) {
        var m = Machine()
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.took(.checked(app), pid: 7), at: 20)
        #expect(m.send(.tick, at: 23) == [.lookFor(app)])
        m.send(.found(app, true), at: 24)
        m.send(.released(pid: 7), at: 600)
        m.send(.tick, at: 603)
        #expect(m.panel == .ended(stopsIn: 10))
    }

    @Test func aTranscriptWithoutACallIsNeverStopped() {
        var m = Machine()
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.took(.app(.zoom), pid: 1), at: 10)
        m.send(.released(pid: 1), at: 12) // under 3 s: no call
        m.send(.tick, at: 200)
        #expect(m.panel == nil && m.log.isEmpty)
    }

    @Test func noStopPanelWhileTheSessionIsFinishing() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.sessionStopping, at: 50)
        m.send(.released(pid: 1), at: 51)
        m.send(.tick, at: 60)
        #expect(m.panel == nil && !m.log.contains(.stop))
    }

    @Test func aNewCallCancelsTheStopCountdown() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        m.send(.took(.app(.teams), pid: 1), at: 104)
        m.send(.tick, at: 107)
        #expect(m.panel == nil)
        m.send(.tick, at: 120)
        #expect(!m.log.contains(.stop))
    }

    // MARK: Two calls open (known bugs design §4.1)

    private let huddle = Int32(7), teams = Int32(1)

    /// A huddle seen at 4 and its offer dismissed at 5.
    private func huddleOpen(dismissed: Bool = true) -> Machine {
        var m = Machine()
        m.send(.took(.checked(.slack), pid: huddle), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(.slack, true), at: 4)
        m.send(.named("Olena"), at: 4.5)
        if dismissed { m.send(.pressedOther, at: 5) }
        m.log = []
        return m
    }

    @Test func aCallJoinedDuringAnOpenHuddleTakesItsPlaceAndGivesItBack() {
        var m = huddleOpen()
        m.settings.languageForEachMeeting = true
        m.send(.languageChosen("en"), at: 6)
        m.send(.took(.app(.teams), pid: teams), at: 100)
        m.send(.tick, at: 102)
        #expect(m.offer.current == .init(name: "Olena", app: .slack) && m.panel == nil)
        #expect(m.send(.tick, at: 103) == [.lookForName])
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
        #expect(m.offer.current == .init(name: nil, app: .teams))
        m.send(.pressedOther, at: 105)
        m.send(.released(pid: teams), at: 200)
        m.send(.tick, at: 203)
        #expect(m.offer.current == .init(name: "Olena", app: .slack) && m.panel == nil && !m.offer.needsTick)
        #expect(m.send(.startCurrent, at: 204) == [.start(title: "Olena", app: .slack, language: "en")])
        var n = m
        n.send(.released(pid: huddle), at: 210)
        n.send(.tick, at: 213)
        #expect(n.offer.current == nil && !n.offer.needsTick)
    }

    @Test func theFirstCallKeepsItsOfferUntilTheNewerOneCounts() {
        var m = huddleOpen(dismissed: false)
        m.settings.callOfferSeconds = 0
        m.send(.took(.app(.teams), pid: teams), at: 10)
        m.send(.tick, at: 12)
        #expect(m.panel == .offer(title: "Olena", app: .slack, hidesIn: nil))
        #expect(m.send(.tick, at: 13) == [.record(.hidden, app: .slack), .lookForName])
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: nil))
        m.send(.released(pid: teams), at: 20)
        m.send(.tick, at: 23)
        #expect(m.panel == nil && m.offer.current?.app == .slack) // comes back as answered
    }

    @Test func theNewerCallStartsOnItsOwnWhenItsAppIsAuto() {
        var m = huddleOpen()
        m.settings.callModes[.teams] = .auto
        m.send(.took(.app(.teams), pid: teams), at: 100)
        m.send(.tick, at: 103)
        #expect(m.panel == .autoStart(title: "Teams call", app: .teams, startsIn: 5))
        #expect(m.send(.tick, at: 108) == [.start(title: nil, app: .teams)])
    }

    @Test func anotherAppLettingTheMicrophoneGoInItsThreeSecondsChangesNothing() {
        var m = huddleOpen()
        m.send(.took(.app(.teams), pid: teams), at: 100)
        m.send(.released(pid: teams), at: 102)
        for t in 103...110 { m.send(.tick, at: Double(t)) }
        #expect(m.log.isEmpty && m.offer.current?.app == .slack && !m.offer.needsTick)
    }

    /// Chrome on a page that isn't Meet is looked at every 10 s; the huddle stays the call meanwhile.
    @Test func aBrowserBesideAnOpenHuddleTakesItsPlaceOnlyOnceItsMeetIsSeen() {
        var m = huddleOpen()
        m.send(.took(.checked(.meet), pid: 8), at: 100)
        #expect(m.send(.tick, at: 103) == [.lookFor(.meet)])
        #expect(m.offer.current?.app == .slack)
        #expect(m.send(.found(.meet, false), at: 104) == [])
        #expect(m.offer.current?.app == .slack && m.offer.needsTick)
        #expect(m.send(.tick, at: 113) == [])
        #expect(m.send(.tick, at: 114) == [.lookFor(.meet)])
        #expect(m.send(.found(.meet, true), at: 115) == [.lookForName])
        #expect(m.panel == .offer(title: "Google Meet call", app: .meet, hidesIn: 15))
    }

    @Test func aTeamsCallDoesntWaitForAnUnseenBrowser() {
        var m = huddleOpen()
        m.send(.took(.checked(.meet), pid: 8), at: 100)
        m.send(.tick, at: 103) // Chrome is being looked at
        m.send(.took(.app(.teams), pid: teams), at: 103.5)
        m.send(.tick, at: 106.5)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
        #expect(m.send(.found(.meet, true), at: 107) == []) // late: it isn't the one that waits
        #expect(m.offer.current?.app == .teams)
    }

    @Test func aTranscriptOfTheFirstCallIsntTouchedByASecond() {
        var m = huddleOpen()
        m.send(.startCurrent, at: 10)
        m.send(.sessionStarted(byPanel: true), at: 10)
        m.send(.took(.app(.teams), pid: teams), at: 100)
        m.send(.tick, at: 110)
        #expect(m.panel == nil && m.offer.current?.app == .slack)
        m.send(.released(pid: huddle), at: 200)
        m.send(.tick, at: 203)
        #expect(m.panel == .ended(stopsIn: 10))
        m.send(.tick, at: 206) // Teams counts: the transcript goes on with it
        #expect(m.panel == nil && m.offer.current?.app == .teams)
        m.send(.released(pid: teams), at: 300)
        m.send(.tick, at: 303)
        #expect(m.panel == .ended(stopsIn: 10))
    }

    @Test(arguments: [false, true]) func aStartPressedWhileASecondCallIsOnItsWayIsTheFirstCalls(asked: Bool) {
        var m = huddleOpen(dismissed: false)
        m.send(.took(.app(.teams), pid: teams), at: asked ? 11 : 9)
        #expect(m.send(.pressedMain, at: 10) == [.start(title: "Olena", app: .slack)])
        if !asked { m.send(.sessionStarted(byPanel: true), at: 10) } // else macOS's microphone prompt is up meanwhile
        m.send(.tick, at: 15)
        #expect(m.offer.current?.app == .slack && m.panel == nil)
        m.send(.sessionStarted(byPanel: true), at: 20)
        m.send(.tick, at: 30)
        #expect(m.offer.current?.app == .slack && m.log.contains(.record(.started, app: .slack)))
    }

    @Test(arguments: [false, true]) func theEndOfTheNewerCallStopsItsTranscriptAlthoughTheFirstGoesOn(keep: Bool) {
        var m = huddleOpen()
        m.send(.took(.app(.teams), pid: teams), at: 100)
        m.send(.tick, at: 103)
        m.send(.pressedMain, at: 104)
        m.send(.sessionStarted(byPanel: true), at: 104)
        m.send(.released(pid: teams), at: 200)
        m.send(.tick, at: 203)
        #expect(m.panel == .ended(stopsIn: 10))
        guard keep else {
            #expect(m.send(.tick, at: 213) == [.stop])
            return
        }
        m.send(.pressedMain, at: 205)
        m.send(.tick, at: 250)
        #expect(m.panel == nil)
        m.send(.released(pid: huddle), at: 300) // recorded on with the huddle: its end asks
        m.send(.tick, at: 303)
        #expect(m.panel == .ended(stopsIn: 10))
    }

    @Test(arguments: [CallApp.teams, .slack]) func aShortReleaseOfEitherCallKeepsItsPlace(app: CallApp) {
        var m = huddleOpen()
        m.send(.took(.app(.teams), pid: teams), at: 100)
        m.send(.tick, at: 103)
        m.send(.pressedOther, at: 104)
        m.log = []
        let pid = app == .slack ? huddle : teams, source = app == .slack ? CallSource.checked(.slack) : .app(.teams)
        m.send(.released(pid: pid), at: 110)
        m.send(.tick, at: 111)
        m.send(.took(source, pid: pid), at: 112)
        m.send(.tick, at: 120)
        #expect(m.offer.current?.app == .teams && m.log.isEmpty)
        m.send(.released(pid: teams), at: 130)
        m.send(.tick, at: 133)
        #expect(m.offer.current?.app == .slack && m.log.isEmpty) // still answered
    }

    @Test func aHuddleJoinedAnewDuringANewerCallIsANewCall() {
        var m = huddleOpen()
        m.send(.took(.app(.teams), pid: teams), at: 100)
        m.send(.tick, at: 103)
        m.send(.pressedOther, at: 104)
        m.send(.released(pid: huddle), at: 110)
        m.send(.took(.checked(.slack), pid: huddle), at: 120)
        #expect(m.send(.tick, at: 123) == [.lookFor(.slack)])
        #expect(m.send(.found(.slack, true), at: 124) == [.lookForName])
        #expect(m.panel == .offer(title: "Slack call", app: .slack, hidesIn: 15))
    }

    /// Its name wasn't found before Teams took its place: it is looked for again once it comes back.
    @Test func aCallThatComesBackWithoutANameIsAskedForIt() {
        var m = Machine()
        m.send(.took(.checked(.slack), pid: huddle), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(.slack, true), at: 4)
        m.send(.took(.app(.teams), pid: teams), at: 5)
        m.send(.tick, at: 8)
        m.send(.pressedOther, at: 9)
        m.send(.released(pid: teams), at: 20)
        #expect(m.send(.tick, at: 23) == [.lookForName])
        m.send(.named("Olena"), at: 24)
        #expect(m.offer.current == .init(name: "Olena", app: .slack))
    }

    /// Slack lets the microphone go about 3 s after a huddle starts, and takes it again a second later.
    @Test(arguments: [false, true]) func aHuddleJoinedDuringATeamsCallSurvivesSlacksGap(seenInTheGap: Bool) {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedOther, at: 4)
        m.send(.took(.checked(.slack), pid: huddle), at: 100)
        #expect(m.send(.tick, at: 103) == [.lookFor(.slack)])
        m.send(.released(pid: huddle), at: 103.5)
        if seenInTheGap { m.send(.found(.slack, true), at: 104) }
        m.send(.took(.checked(.slack), pid: huddle), at: 104.5)
        if !seenInTheGap { m.send(.found(.slack, true), at: 105) }
        m.send(.named("Olena"), at: 106)
        #expect(m.panel == .offer(title: "Olena", app: .slack, hidesIn: seenInTheGap ? 13 : 14))
    }

    @Test func anAppTurnedOffWithTwoCallsOpenIsLetGo() {
        var earlier = huddleOpen()
        earlier.send(.took(.app(.teams), pid: teams), at: 100)
        earlier.send(.tick, at: 103)
        earlier.settings.callModes[.slack] = .off
        earlier.send(.released(pid: teams), at: 110)
        earlier.send(.tick, at: 113)
        #expect(earlier.offer.current == nil && !earlier.offer.needsTick)

        var newer = huddleOpen()
        newer.send(.took(.checked(.meet), pid: 8), at: 100)
        newer.send(.tick, at: 103)
        newer.settings.callModes[.meet] = .off
        #expect(newer.send(.found(.meet, true), at: 104) == [])
        #expect(newer.offer.current?.app == .slack && !newer.offer.needsTick)
    }

    /// Another of its processes is the same call, not a newer one.
    @Test func aSecondProcessOfTheHuddlesAppDoesntTakeItsPlaceBack() {
        var m = huddleOpen()
        m.send(.took(.app(.teams), pid: teams), at: 100)
        m.send(.tick, at: 103)
        m.send(.pressedOther, at: 104)
        m.send(.took(.checked(.slack), pid: 9), at: 110)
        m.send(.tick, at: 120)
        #expect(m.offer.current?.app == .teams && !m.offer.needsTick)
    }

    @Test func aSecondAppsCallTakesThePlaceOfTheFirst() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedOther, at: 4)
        m.send(.took(.app(.zoom), pid: 2), at: 10)
        m.send(.tick, at: 13)
        #expect(m.panel == .offer(title: "Zoom call", app: .zoom, hidesIn: 15))
    }

    private struct Seeded: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 { // splitmix64
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    /// What holds whatever three holders, the buttons and a transcript do.
    @Test(arguments: 0..<40) func whatAlwaysHolds(seed: Int) {
        var random = Seeded(state: UInt64(seed)), m = Machine()
        m.settings.callModes = [.teams: seed % 3 == 0 ? .auto : .offer, .meet: .offer, .slack: seed % 4 == 0 ? .off : .offer, .zoom: .offer]
        let sources: [Int32: CallSource] = [1: .app(.teams), 2: .checked(.meet), 3: .checked(.slack)]
        var held: Set<Int32> = [], looks: [CallApp] = [], starting = false, records = false, stopping = false
        for step in 1...400 {
            let t = Double(step), pid = Int32.random(in: 1...3, using: &random)
            let event: CallOffer.Event
            switch Int.random(in: 0..<12, using: &random) {
            case 0, 1: event = held.contains(pid) ? .released(pid: pid) : .took(sources[pid]!, pid: pid)
            case 2 where !looks.isEmpty: event = .found(looks.removeFirst(), Bool.random(using: &random))
            case 3: event = .pressedMain
            case 4: event = .pressedOther
            case 5 where starting: event = .sessionStarted(byPanel: true)
            case 6 where !records && !starting: event = .sessionStarted(byPanel: false)
            case 7 where records && !stopping: event = .sessionStopping
            case 8 where stopping: event = .sessionFinished(entries: 1, detail: "", problem: step % 2 == 0 ? "x" : nil)
            case 9 where starting: event = .startRefused
            case 10: event = .startCurrent
            case 11: event = .named("Weekly sync")
            default: event = .tick
            }
            switch event {
            case .took: held.insert(pid)
            case .released: held.remove(pid)
            case .startRefused: starting = false
            case .sessionStarted: (starting, records) = (false, true)
            case .sessionStopping: stopping = true
            case .sessionFinished: (records, stopping) = (false, false)
            default: break
            }
            for effect in m.send(event, at: t) {
                switch effect {
                case .lookFor(let app): looks.append(app)
                case .start:
                    #expect(!records, "a start at \(t) beside a transcript")
                    starting = true
                case .stop:
                    #expect(records && !stopping)
                    stopping = true
                default: break
                }
            }
            if let current = m.offer.current {
                #expect(sources.contains { $0.value.kind == current.app && held.contains($0.key) }, "\(current) isn't held at \(t)")
            }
            if case .offer(_, let app, _) = m.panel { #expect(!records && m.settings.callMode(for: app) != .off) }
        }
        // Everything lets go: nothing is left to wait for.
        if records { m.send(.sessionFinished(entries: 1, detail: ""), at: 500) }
        for pid in held { m.send(.released(pid: pid), at: 501) }
        for t in 502...520 { m.send(.tick, at: Double(t)) }
        #expect(m.offer.current == nil && !m.offer.needsTick)
        m.send(.pressedOther, at: 521) // a transcript with a problem says so until it is closed
        #expect(m.panel == nil)
    }

    @Test(arguments: [CallApp.meet, .slack]) func aCheckedHolderNotSeenDoesNotHoldUpAnAppsCall(app: CallApp) {
        var m = Machine()
        m.send(.took(.checked(app), pid: 7), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(app, false), at: 4)
        m.send(.took(.app(.teams), pid: 1), at: 20)
        m.send(.tick, at: 23)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
        // A late answer about the checked holder changes nothing; its confirmed call is not replaced.
        m.send(.found(app, true), at: 24)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 14))
        var seen = Machine()
        seen.send(.took(.checked(app), pid: 7), at: 0)
        seen.send(.tick, at: 3)
        seen.send(.found(app, true), at: 4)
        seen.send(.took(.app(.teams), pid: 1), at: 5)
        seen.send(.tick, at: 7)
        #expect(seen.panel == .offer(title: "\(app.title) call", app: app, hidesIn: 12))
        seen.send(.tick, at: 8)
        #expect(seen.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
    }

    @Test func aBreakRestartsTheThreeSeconds() {
        var m = Machine()
        m.send(.took(.app(.zoom), pid: 1), at: 0)
        m.send(.released(pid: 1), at: 1)
        m.send(.took(.app(.zoom), pid: 1), at: 2.5)
        m.send(.tick, at: 4)
        #expect(m.panel == nil)
        m.send(.tick, at: 5.5)
        #expect(m.panel == .offer(title: "Zoom call", app: .zoom, hidesIn: 15))
    }

    @Test(arguments: [CallApp.meet, .slack]) func aTranscriptStartedByHandBeforeTheCallIsSeenBelongsToIt(app: CallApp) {
        var m = Machine()
        m.send(.took(.checked(app), pid: 7), at: 0)
        m.send(.sessionStarted(byPanel: false), at: 1)
        m.send(.tick, at: 3)
        m.send(.found(app, true), at: 3.5)
        #expect(m.panel == nil)
        m.send(.released(pid: 7), at: 100)
        m.send(.tick, at: 103)
        #expect(m.panel == .ended(stopsIn: 10))
    }

    /// Also Slack holding the microphone for a voice clip or its Audio & video settings, with no huddle.
    @Test(arguments: [CallApp.meet, .slack]) func aTranscriptStartedWhileAnUnseenCheckedHolderHasTheMicrophoneIsNeverStopped(app: CallApp) {
        var m = Machine()
        m.send(.took(.checked(app), pid: 7), at: 0)
        m.send(.sessionStarted(byPanel: false), at: 1)
        m.send(.tick, at: 3)
        m.send(.found(app, false), at: 3.5)
        m.send(.released(pid: 7), at: 100)
        m.send(.tick, at: 200)
        #expect(m.panel == nil && !m.log.contains(.stop))
    }

    @Test func aQuickRejoinBeatsAShortStopCountdown() {
        var m = Machine()
        m.settings.callAutoStopSeconds = 3
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        m.send(.took(.app(.teams), pid: 1), at: 104)
        for second in stride(from: 105.0, through: 120, by: 1) { m.send(.tick, at: second) }
        #expect(m.panel == nil && !m.log.contains(.stop))
    }

    @Test func aBlipDuringTheStopCountdownOnlyDelaysTheStop() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        m.send(.took(.app(.zoom), pid: 2), at: 104)
        m.send(.released(pid: 2), at: 105)
        for second in stride(from: 106.0, through: 125, by: 1) { m.send(.tick, at: second) }
        #expect(m.log.contains(.stop))
    }

    @Test(arguments: [CallApp.meet, .slack]) func theNextCallIsAnAppBeforeACheckedHolder(app: CallApp) {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedOther, at: 4)
        m.send(.took(.checked(app), pid: 2), at: 10)
        m.send(.took(.app(.zoom), pid: 9), at: 11)
        m.send(.released(pid: 1), at: 12)
        m.send(.tick, at: 14)
        #expect(m.panel == .offer(title: "Zoom call", app: .zoom, hidesIn: 15))
        // The same with the first call's end before Zoom's 3 s: they count on, not over again.
        var n = Machine()
        n.teamsCall()
        n.send(.pressedOther, at: 4)
        n.send(.released(pid: 1), at: 10)
        n.send(.took(.checked(app), pid: 2), at: 11)
        n.send(.took(.app(.zoom), pid: 9), at: 12)
        n.send(.tick, at: 13)
        n.send(.tick, at: 15)
        #expect(n.panel == .offer(title: "Zoom call", app: .zoom, hidesIn: 15))
    }

    @Test func anEmptyTranscriptOfACallIsRemoved() {
        var m = Machine()
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.sessionStopping, at: 20)
        #expect(m.send(.sessionFinished(entries: 0, detail: ""), at: 21) == [.removeEmptyNote])
        #expect(m.panel == nil)
    }

    @Test func aFinishedTranscriptShowsReadyForAWhile() {
        var m = Machine()
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.sessionStopping, at: 50)
        #expect(m.send(.sessionFinished(entries: 0, detail: "1 min"), at: 60) == []) // by hand, no call: kept
        #expect(m.panel == .ready(detail: "1 min"))
        m.send(.tick, at: 67)
        #expect(m.panel == .ready(detail: "1 min"))
        m.send(.tick, at: 68)
        #expect(m.panel == nil && !m.offer.needsTick)
    }

    /// Nobody told apart (known bugs design §4.2): a notice of 8 s was easy to miss. No ticks meanwhile.
    @Test func aFinishedTranscriptWithAProblemSaysSoUntilAButton() {
        var m = Machine()
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.sessionFinished(entries: 3, detail: "1 min", problem: "People not told apart"), at: 60)
        let panel = CallOffer.Panel.ready(detail: "1 min", problem: "People not told apart")
        #expect(m.panel == panel && !m.offer.needsTick)
        #expect(panel.text.problem == "People not told apart" && panel.text.status == "1 min")
        m.send(.tick, at: 1000)
        #expect(m.panel == panel)
        var closed = m, next = m
        closed.send(.pressedOther, at: 1001)
        #expect(closed.panel == nil)
        #expect(m.send(.pressedMain, at: 1001) == [.namePeople])
        #expect(m.panel == nil)
        // The next call's offer takes its place for good.
        next.send(.took(.app(.teams), pid: 1), at: 1001)
        next.send(.tick, at: 1004)
        next.send(.pressedOther, at: 1005)
        #expect(next.panel == nil)
    }

    @Test func namePeopleFromTheReadyPanel() {
        var m = Machine()
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.sessionFinished(entries: 3, detail: "d"), at: 60)
        #expect(m.send(.pressedMain, at: 61) == [.namePeople])
        #expect(m.panel == nil)
    }

    @Test func panelTexts() {
        typealias Text = CallOffer.Panel.Text
        #expect(CallOffer.Panel.offer(title: "Weekly sync", app: .teams, hidesIn: 12).text
            == Text(title: "Weekly sync", status: "Teams · hides in 12 s", seconds: 12, main: "Start transcript", other: "Not this call"))
        #expect(CallOffer.Panel.offer(title: "Zoom call", app: .zoom, hidesIn: nil).text
            == Text(title: "Zoom call", status: "Zoom", seconds: nil, main: "Start transcript", other: "Not this call"))
        #expect(CallOffer.Panel.autoStart(title: "Meet call", app: .meet, startsIn: 4).text
            == Text(title: "Meet call", status: "Google Meet · transcript starts in 4 s", seconds: 4, main: "Start now", other: "Don't record"))
        #expect(CallOffer.Panel.ended(stopsIn: 9).text
            == Text(title: "Call ended", status: "Transcript stops in 9 s", seconds: 9, main: "Keep recording", other: "Stop now"))
        #expect(CallOffer.Panel.ready(detail: "42 min · 3 people").text
            == Text(title: "Transcript ready", status: "42 min · 3 people", seconds: nil, main: "Name people", other: "Close"))
    }

    @Test func readyDetailTexts() {
        #expect(CallOffer.readyDetail(title: "Weekly sync", duration: 42 * 60 + 10, speakers: 3) == "42 min · 3 people · Weekly sync")
        // The title goes last, so a long one cuts only itself off the panel's one line.
        #expect(CallOffer.readyDetail(title: "Weekly sync", duration: 600, speakers: 4, recognised: 1) == "10 min · 4 people · 1 recognised · Weekly sync")
        #expect(CallOffer.readyDetail(title: nil, duration: 20, speakers: 1) == "1 min · 1 person")
        #expect(CallOffer.readyDetail(title: nil, duration: 600, speakers: nil) == "10 min")
        #expect(CallOffer.readyDetail(title: nil, duration: 600, speakers: 0) == "10 min")
        #expect(CallOffer.readyDetail(title: nil, duration: 600, speakers: 4, recognised: 2) == "10 min · 4 people · 2 recognised")
    }

    // Settings review design §7.1: each app's choice and the rules by meeting name.

    @Test func eachAppGetsItsOwnChoice() {
        var m = Machine()
        m.settings.callModes = [.teams: .auto, .zoom: .offer]
        m.teamsCall()
        #expect(m.panel == .autoStart(title: "Teams call", app: .teams, startsIn: 5))
        var z = Machine()
        z.settings.callModes = [.teams: .auto, .zoom: .offer]
        z.send(.took(.app(.zoom), pid: 1), at: 0)
        z.send(.tick, at: 3)
        #expect(z.panel == .offer(title: "Zoom call", app: .zoom, hidesIn: 15))
    }

    /// Off means no offers (known bugs design §4.1): the app's call still ends the transcript started by hand for it,
    /// and is followed only while that one runs.
    @Test(arguments: [false, true]) func anAppSetToOffIsFollowedOnlyForTheEndOfATranscript(callFirst: Bool) {
        var m = Machine()
        m.settings.callModes = [.zoom: .offer]
        if callFirst {
            m.teamsCall()
            #expect(m.panel == nil && m.log.isEmpty && m.offer.current == nil && !m.offer.needsTick)
        }
        m.send(.sessionStarted(byPanel: false), at: 5)
        if !callFirst { m.send(.took(.app(.teams), pid: 1), at: 10) }
        m.send(.tick, at: 13)
        #expect(m.panel == nil && m.log.isEmpty)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        #expect(m.panel == .ended(stopsIn: 10))
        #expect(m.send(.tick, at: 113) == [.stop])
    }

    @Test(arguments: [CallApp.teams, .slack]) func anAppSetToOffIsLetGoWhenItsTranscriptEndsFirst(app: CallApp) {
        var m = Machine()
        m.settings.callModes = [.zoom: .offer]
        m.settings.callRules = [CallRule(app: app, match: .contains, text: "sync", then: .auto)]
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.took(app == .slack ? .checked(app) : .app(app), pid: 1), at: 10)
        m.send(.tick, at: 13)
        m.send(.found(app, true), at: 14)
        m.send(.sessionStopping, at: 50)
        m.send(.sessionFinished(entries: 3, detail: "1 min"), at: 60)
        m.send(.pressedOther, at: 61) // Close
        #expect(m.offer.current == nil && m.panel == nil && !m.offer.needsTick)
        m.send(.released(pid: 1), at: 100)
        #expect(m.log.filter { $0 != .lookFor(app) }.isEmpty)
    }

    /// Also a call of the app confirmed while the transcript finishes, which is held for its offer.
    @Test func anAppSetToOffGetsNoOfferWhenTheTranscriptHasFinished() {
        var m = Machine()
        m.settings.callModes = [.zoom: .offer]
        m.send(.sessionStarted(byPanel: false), at: 0)
        m.send(.sessionStopping, at: 5)
        m.send(.took(.app(.teams), pid: 1), at: 10)
        m.send(.tick, at: 13)
        #expect(m.send(.sessionFinished(entries: 0, detail: "1 min"), at: 20) == []) // by hand, no call: its note is kept
        #expect(m.offer.current == nil && m.panel == .ready(detail: "1 min"))
    }

    @Test func anAppTurnedOffWhileItsOfferIsUpTakesThePanelAway() {
        var m = Machine()
        m.teamsCall()
        m.settings.callModes[.teams] = .off
        #expect(m.send(.tick, at: 5) == [.record(.hidden, app: .teams)])
        #expect(m.panel == nil && m.offer.current == nil && !m.offer.needsTick)
        // While its look is out: no offer was shown, so none is counted.
        var n = Machine()
        n.send(.took(.checked(.meet), pid: 7), at: 0)
        n.send(.tick, at: 3)
        n.settings.callModes[.meet] = .off
        #expect(n.send(.found(.meet, true), at: 4) == [])
        #expect(n.offer.current == nil && !n.offer.needsTick)
    }

    /// Chrome on a page that isn't Meet is looked at every 10 s: a look whose answer takes a while must not start the stop
    /// countdown over each time.
    @Test func theStopCountdownDoesntStartOverAtEachLookForACallNotSeen() {
        var m = Machine()
        m.settings.callAutoStopSeconds = 30
        m.teamsCall()
        m.send(.sessionStarted(byPanel: false), at: 5)
        m.send(.took(.checked(.meet), pid: 7), at: 20)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103) // the countdown begins; Chrome has its 3 s, then its first look
        var answer: Double?, stopped: Double?
        for second in 104...200 {
            let t = Double(second)
            if answer == t { m.send(.found(.meet, false), at: t); answer = nil }
            let effects = m.send(.tick, at: t)
            if effects.contains(.lookFor(.meet)) { answer = t + 2 }
            if effects.contains(.stop) { stopped = stopped ?? t }
        }
        #expect(stopped == 137) // waited for the first look's answer, at 108, then 30 s from the last tick before it
    }

    @Test func withRulesTheChoiceWaitsForTheName() {
        var m = Machine()
        m.settings.callRules = [CallRule(app: .teams, match: .contains, text: "Daily", then: .auto),
                                CallRule(app: .teams, match: .contains, text: "Retro", then: .off)]
        m.teamsCall()
        #expect(m.log == [.lookForName] && m.panel == nil)
        #expect(m.offer.current == CallOffer.Current(name: nil, app: .teams)) // the name lookup and Home's Start need it
        m.send(.named("Daily scrum"), at: 4)
        #expect(m.panel == .autoStart(title: "Daily scrum", app: .teams, startsIn: 5))

        var r = Machine()
        r.settings.callRules = m.settings.callRules
        r.teamsCall()
        r.send(.named("Sprint retro"), at: 4)
        #expect(r.panel == nil && !r.offer.needsTick) // a rule's Off: nothing on screen
        #expect(r.offer.current == CallOffer.Current(name: "Sprint retro", app: .teams))
        #expect(r.send(.startCurrent, at: 9) == [.start(title: "Sprint retro", app: .teams)])
    }

    @Test func withNoNameInFiveSecondsTheAppsChoiceDecides() {
        var m = Machine()
        m.settings.callRules = [CallRule(app: .teams, match: .contains, text: "Daily", then: .auto)]
        m.teamsCall()
        m.send(.tick, at: 7)
        #expect(m.panel == nil)
        m.send(.tick, at: 8)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
        m.send(.named("Daily scrum"), at: 9) // too late to decide: it only names the panel
        #expect(m.panel == .offer(title: "Daily scrum", app: .teams, hidesIn: 14))
    }

    @Test func aRememberedNameDecidesWhenTheAppShowsNoneInTime() {
        var m = Machine()
        m.settings.callRules = [CallRule(app: .zoom, match: .contains, text: "Daily", then: .auto)]
        m.send(.took(.app(.zoom), pid: 1), at: 0)
        m.send(.tick, at: 3)
        m.send(.remembered("Daily scrum"), at: 3)
        m.send(.tick, at: 7)
        #expect(m.panel == nil) // the app's own name may still come
        m.send(.tick, at: 8)
        #expect(m.panel == .autoStart(title: "Daily scrum", app: .zoom, startsIn: 5))

        var t = Machine()
        t.settings.callRules = [CallRule(app: .teams, match: .contains, text: "Daily", then: .auto)]
        t.teamsCall()
        t.send(.remembered("Daily scrum"), at: 3)
        t.send(.named("Planning"), at: 4) // the app's name wins
        #expect(t.panel == .offer(title: "Planning", app: .teams, hidesIn: 15))

        var n = Machine() // without rules last time's name shows at once, until the app's
        n.teamsCall()
        n.send(.remembered("Weekly sync"), at: 3)
        #expect(n.panel == .offer(title: "Weekly sync", app: .teams, hidesIn: 15))
        n.send(.named("Weekly sync (moved)"), at: 4)
        #expect(n.panel == .offer(title: "Weekly sync (moved)", app: .teams, hidesIn: 14))
        #expect(n.send(.pressedMain, at: 5) == [.start(title: "Weekly sync (moved)", app: .teams)])
    }

    @Test func rulesOfAnotherAppOrWithNoTextDontHoldTheOfferUp() {
        var m = Machine()
        m.settings.callRules = [CallRule(app: .zoom, match: .contains, text: "Daily", then: .off),
                                CallRule(app: .teams, match: .contains, text: " ", then: .off)]
        m.teamsCall()
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
    }

    /// A pick in the 🎙 menu for a transcript started by hand while Slack held the microphone for a voice clip: the huddle
    /// seen later on that holder gets its own language, not that pick.
    @Test(arguments: [CallApp.meet, .slack]) func anUnseenCheckedHolderTakesNoPick(app: CallApp) {
        var m = Machine()
        m.settings.languageForEachMeeting = true
        m.settings.callLanguages = [app: "en"]
        m.send(.took(.checked(app), pid: 7), at: 0)
        m.send(.languageChosen("uk"), at: 1)
        m.send(.tick, at: 3)
        m.send(.found(app, true), at: 3.5)
        #expect(m.offer.language(m.settings) == "en")
        m.send(.languageChosen("uk"), at: 4)
        #expect(m.offer.language(m.settings) == "uk")
    }

    // Meeting languages spec §5, §6: the call's language, worked out when asked from the settings given.
    @Test func aCallsLanguageIsItsPickElseItsRuleAndApp() {
        var m = Machine()
        m.settings.languageForEachMeeting = true
        m.settings.callLanguages = [.teams: "en"]
        m.settings.callRules = [CallRule(app: .teams, match: .contains, text: "Retro", then: .offer, language: "uk")]
        #expect(m.send(.languageChosen("auto"), at: 0) == [] && m.offer.language(m.settings) == nil) // no call: nothing to pick for
        m.teamsCall()
        #expect(m.offer.language(m.settings) == "en")
        m.send(.named("Sprint retro"), at: 4)
        #expect(m.offer.language(m.settings) == "uk")
        var off = m.settings
        off.languageForEachMeeting = false
        #expect(m.offer.language(off) == nil)
        m.settings.callLanguages = [:]
        #expect(m.offer.language(m.settings) == "uk")
        m.settings.callRules = []
        #expect(m.offer.language(m.settings) == "auto") // no event: the settings as they are now
        m.send(.released(pid: 1), at: 5)
        #expect(m.panel != nil && m.offer.language(m.settings) == "auto") // a moment without the microphone: the panel stays
        m.send(.tick, at: 8)
        #expect(m.offer.language(m.settings) == nil)

        var p = Machine() // a pick stays when a name comes later
        p.settings = m.settings
        p.settings.callRules = [CallRule(app: .teams, match: .contains, text: "Retro", then: .offer, language: "uk")]
        p.teamsCall()
        p.send(.named("Weekly"), at: 4)
        p.send(.languageChosen("en"), at: 5)
        p.send(.named("Sprint retro"), at: 6)
        #expect(p.offer.language(p.settings) == "en")
    }

    // Meeting languages spec §5, §6: a start by hand gets the pick of the call running now when it is of the same app,
    // else what its app and rules give for the name found; the panel's start works it out the same way (thermo-nuclear
    // review: one place for both).
    @Test func aStartByHandGetsTheCallsPickForItsApp() {
        var m = Machine()
        m.settings.languageForEachMeeting = true
        m.settings.meetingLanguage = "uk"
        m.settings.callLanguages = [.teams: "en"]
        m.settings.callRules = [CallRule(app: .zoom, match: .contains, text: "Retro", then: .offer, language: "en")]
        #expect(m.offer.language(app: .teams, name: nil, m.settings) == "en") // no call: its app's
        #expect(m.offer.language(app: nil, name: nil, m.settings) == "uk") // no app found: the main one
        m.teamsCall()
        m.send(.languageChosen("auto"), at: 4)
        #expect(m.offer.language(app: .teams, name: "Weekly", m.settings) == "auto") // the call's pick
        #expect(m.offer.language(app: .zoom, name: "Sprint retro", m.settings) == "en") // another app: its rule's
        #expect(m.offer.language(app: .zoom, name: nil, m.settings) == "uk")
        #expect(m.offer.language(app: nil, name: nil, m.settings) == "uk")
        var off = m.settings
        off.languageForEachMeeting = false
        #expect(m.offer.language(app: .teams, name: nil, off) == nil)
    }

    // Meeting languages spec §6: a pick changes nothing but the language, and every start of the call carries it.
    @Test func aLanguagePickedOnThePanelGoesWithEachStart() {
        func machine(_ mode: CallMode) -> Machine {
            var m = Machine()
            m.settings.languageForEachMeeting = true
            m.settings.callLanguages = [.teams: "en"]
            m.settings.callModes[.teams] = mode
            m.teamsCall()
            return m
        }
        var auto = machine(.auto)
        #expect(auto.send(.languageChosen("auto"), at: 4) == [])
        #expect(auto.panel == .autoStart(title: "Teams call", app: .teams, startsIn: 4)) // the countdown goes on
        #expect(auto.send(.tick, at: 8) == [.start(title: nil, app: .teams, language: "auto")])

        var offer = machine(.offer)
        offer.send(.languageChosen("uk"), at: 4)
        #expect(offer.panel == .offer(title: "Teams call", app: .teams, hidesIn: 14))
        #expect(offer.send(.pressedMain, at: 5) == [.start(title: nil, app: .teams, language: "uk")])

        var home = machine(.offer)
        home.send(.pressedOther, at: 4) // Not this call: Home's Start for it is left
        home.send(.languageChosen("uk"), at: 5) // as the 🎙 menu does while the call's transcript records
        #expect(home.send(.startCurrent, at: 6) == [.start(title: nil, app: .teams, language: "uk")])
        var dismissed = machine(.offer) // Not this call drops the pick (spec §6, round 5)
        dismissed.send(.languageChosen("uk"), at: 4)
        dismissed.send(.pressedOther, at: 5)
        #expect(dismissed.offer.language(dismissed.settings) == "en")
        #expect(dismissed.send(.startCurrent, at: 6) == [.start(title: nil, app: .teams, language: "en")])
        var notRecorded = machine(.auto) // and so does Don't record
        notRecorded.send(.languageChosen("uk"), at: 4)
        notRecorded.send(.pressedOther, at: 5)
        #expect(notRecorded.send(.startCurrent, at: 6) == [.start(title: nil, app: .teams, language: "en")])

        var none = machine(.offer) // no pick: its app's
        #expect(none.send(.pressedMain, at: 5) == [.start(title: nil, app: .teams, language: "en")])

        var off = machine(.offer)
        off.send(.languageChosen("uk"), at: 4)
        off.settings.languageForEachMeeting = false
        #expect(off.send(.pressedMain, at: 5) == [.start(title: nil, app: .teams)])
        var offHome = machine(.offer)
        offHome.send(.languageChosen("uk"), at: 4)
        offHome.send(.pressedOther, at: 5)
        offHome.settings.languageForEachMeeting = false
        #expect(offHome.send(.startCurrent, at: 6) == [.start(title: nil, app: .teams)])
        var offAuto = machine(.auto)
        offAuto.send(.languageChosen("uk"), at: 4)
        offAuto.settings.languageForEachMeeting = false
        #expect(offAuto.send(.tick, at: 8) == [.start(title: nil, app: .teams)])

        var next = machine(.offer) // the next call doesn't keep this one's pick
        next.send(.languageChosen("uk"), at: 4)
        next.send(.released(pid: 1), at: 5)
        next.send(.tick, at: 8)
        next.send(.took(.app(.zoom), pid: 2), at: 9)
        next.send(.tick, at: 12)
        #expect(next.offer.current?.app == .zoom && next.offer.language(next.settings) == "auto")
    }

    @Test func aStartFromHomeWhileTheNameIsAwaitedEndsTheOffer() {
        var m = Machine()
        m.settings.callRules = [CallRule(app: .teams, match: .contains, text: "Daily", then: .auto)]
        m.teamsCall()
        #expect(m.send(.startCurrent, at: 4) == [.start(title: nil, app: .teams)])
        m.send(.sessionStarted(byPanel: false), at: 4)
        m.send(.named("Daily scrum"), at: 5)
        m.send(.tick, at: 9)
        #expect(m.panel == nil && m.log.filter { if case .start = $0 { true } else { false } }.count == 1)
    }
}
