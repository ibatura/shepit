import Foundation
import Testing
@testable import ShepitCore

struct CallOfferTests {
    @Test func bundleIDsOfTheProbedProcesses() {
        func CallSource(bundleID: String, in app: String? = nil, safariRuns: Bool = true) -> ShepitCore.CallSource? {
            .init(bundleID: bundleID, app: app, safariRuns: safariRuns)
        }
        #expect(CallSource(bundleID: "com.microsoft.teams2.modulehost") == .app(.teams))
        #expect(CallSource(bundleID: "us.zoom.xos") == .app(.zoom))
        #expect(CallSource(bundleID: "com.microsoft.teams2.modulehost", in: "com.microsoft.teams2") == .app(.teams))
        // Canary's helper has Chrome's ID, and Safari's holder is macOS's own process (calls of 2026-12-31).
        for browser in ["com.google.Chrome", "com.google.Chrome.canary", "com.google.Chrome.beta"] {
            #expect(CallSource(bundleID: "com.google.Chrome.helper", in: browser) == .checked(.meet, browser: browser))
        }
        #expect(CallSource(bundleID: "com.operasoftware.Opera.helper", in: "com.operasoftware.Opera") == .checked(.meet, browser: "com.operasoftware.Opera"))
        #expect(CallSource(bundleID: "org.mozilla.firefox", in: "org.mozilla.firefox") == .checked(.meet, browser: "org.mozilla.firefox"))
        #expect(CallSource(bundleID: "com.apple.WebKit.GPU") == .checked(.meet, browser: "com.apple.Safari"))
        #expect(CallSource(bundleID: "com.apple.WebKit.GPU", safariRuns: false) == nil)
        // Its path can't be read.
        #expect(CallSource(bundleID: "com.google.Chrome.helper") == .checked(.meet, browser: "com.google.Chrome"))
        #expect(CallSource(bundleID: "com.google.Chrome.canary.helper") == .checked(.meet, browser: "com.google.Chrome.canary"))
        #expect(CallSource(bundleID: "com.microsoft.edgemac") == .checked(.meet, browser: "com.microsoft.edgemac"))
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
        #expect(m.send(.tick, at: 6) == [])
        #expect(m.send(.tick, at: 6.5) == [.lookFor(app)])
        #expect(m.send(.found(app, true), at: 7) == [.lookForName])
        #expect(m.panel == .offer(title: "\(app.title) call", app: app, hidesIn: 15))
    }

    /// A call may still be joining at the first look: a few come soon after it. A page that isn't Meet is then looked at less
    /// and less often, down to once a minute, however long it goes on.
    @Test(arguments: [CallApp.meet, .slack]) func anUnseenHolderIsLookedAtAFewTimesSoonThenLessAndLessOften(app: CallApp) throws {
        var m = Machine()
        m.send(.took(.checked(app), pid: 7), at: 0)
        let looks = try #require(m.looksThatSeeNothing(1...6000)[app])
        #expect(looks.prefix(9) == [3, 6, 9, 12, 22, 42, 82, 142, 202])
        #expect(zip(looks.dropFirst(7), looks.dropFirst(6)).allSatisfy { $0 - $1 == 60 })
    }

    /// A Meet call of 12 s whose tab showed no call at the first look was over before the second (2026-12-22).
    @Test func aShortMeetCallNotSeenAtFirstIsStillOffered() {
        var m = Machine()
        m.send(.took(.checked(.meet), pid: 7), at: 0)
        for second in 1...3 { m.send(.tick, at: Double(second)) }
        m.send(.found(.meet, false), at: 3.5)
        for second in 4...7 { m.send(.tick, at: Double(second)) }
        #expect(m.send(.found(.meet, true), at: 7.5) == [.lookForName])
        #expect(m.panel == .offer(title: "Google Meet call", app: .meet, hidesIn: 15))
        m.send(.released(pid: 7), at: 12)
        #expect(m.send(.tick, at: 15) == [.record(.hidden, app: .meet)])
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
    /// new one is looked at in its 3 s, whatever the first one's wait.
    @Test(arguments: zip([CallApp.meet, .slack], [CallApp.slack, .meet]))
    func anUnseenCheckedHolderGivesWayToAnotherKind(first: CallApp, second: CallApp) {
        var m = Machine()
        m.send(.took(.checked(first), pid: 7), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(first, false), at: 3.5)
        #expect(m.send(.took(.checked(second), pid: 8), at: 5) == [])
        #expect(m.send(.tick, at: 7) == [.lookFor(first)])
        m.send(.found(first, false), at: 7.5)
        #expect(m.send(.tick, at: 8) == [.lookFor(second)])
        #expect(m.send(.found(second, true), at: 8.5) == [.lookForName])
        #expect(m.panel == .offer(title: "\(second.title) call", app: second, hidesIn: 15))
    }

    /// Two unseen holders of different kinds are each looked at in their own time.
    @Test func twoUnseenHoldersAreEachLookedAtInTheirOwnTime() {
        var m = Machine()
        m.send(.took(.checked(.meet), pid: 7), at: 0)
        #expect(m.looksThatSeeNothing(1...5) == [.meet: [3]])
        m.send(.took(.checked(.slack), pid: 8), at: 5)
        #expect(m.looksThatSeeNothing(6...46) == [.meet: [6, 9, 12, 22, 42], .slack: [8, 11, 14, 17, 27]])
        #expect(m.send(.tick, at: 47) == [.lookFor(.slack)])
        #expect(m.send(.found(.slack, true), at: 47.5) == [.lookForName])
        #expect(m.panel == .offer(title: "Slack call", app: .slack, hidesIn: 15))
    }

    /// While the first one's look runs, the other kind waits for its answer, then is looked at in its turn.
    @Test(arguments: zip([CallApp.meet, .slack], [CallApp.slack, .meet]))
    func anotherKindWaitsForALookThatRuns(first: CallApp, second: CallApp) {
        var m = Machine()
        m.send(.took(.checked(first), pid: 7), at: 0)
        m.send(.tick, at: 3)
        #expect(m.send(.took(.checked(second), pid: 8), at: 3.2) == [])
        #expect(m.send(.tick, at: 6.2) == []) // due, but the first one's look has no answer yet
        #expect(m.send(.found(first, false), at: 6.5) == [.lookFor(second)])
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

    /// A transcript started on Teams' pre-join screen, which was closed without joining at 20: Teams can hold the microphone
    /// for long after (41 s, 2026-12-24).
    private func leftBeforeJoining(byPanel: Bool = true) -> Machine {
        var m = Machine()
        m.teamsCall()
        if byPanel { m.send(.pressedMain, at: 4) }
        m.send(.sessionStarted(byPanel: byPanel), at: 4.2)
        m.send(.leftBeforeJoining(.teams), at: 20)
        return m
    }

    @Test(arguments: [false, true]) func aPreJoinScreenClosedEndsTheTranscriptBeforeTheMicrophoneIsReleased(byPanel: Bool) {
        var m = leftBeforeJoining(byPanel: byPanel)
        #expect(m.panel == .ended(stopsIn: 10) && m.offer.current == nil)
        let looks = m.looksThatSeeNothing(21...29)
        #expect(looks[.teams]?.isEmpty == false) // it may have been joined after all
        #expect(m.send(.tick, at: 30).contains(.stop))
        m.send(.sessionFinished(entries: 0, detail: "1 min"), at: 31)
        #expect(m.log.contains(.removeEmptyNote))
        _ = m.looksThatSeeNothing(32...60)
        m.send(.released(pid: 1), at: 61)
        m.send(.tick, at: 65)
        #expect(m.panel == nil && !m.offer.needsTick && m.log.filter { $0 == .stop }.count == 1)
    }

    /// The next call may come soon, while Teams still holds the microphone.
    @Test func teamsIsLookedAtEveryTenSecondsAfterThat() {
        var m = leftBeforeJoining()
        #expect(m.looksThatSeeNothing(21...80) == [.teams: [23, 26, 29, 39, 49, 59, 69, 79]])
    }

    @Test func theMicrophoneReleasedDuringThatCountdownDoesntStartItOver() {
        var m = leftBeforeJoining()
        m.send(.released(pid: 1), at: 22)
        _ = m.looksThatSeeNothing(23...29)
        #expect(!m.log.contains(.stop))
        #expect(m.send(.tick, at: 30).contains(.stop))
    }

    /// The call's window came up late: its mute control is seen by a later look.
    @Test func aCallSeenDuringThatCountdownGoesOn() {
        var m = leftBeforeJoining()
        #expect(m.send(.tick, at: 23) == [.lookFor(.teams)])
        m.send(.found(.teams, true), at: 24)
        #expect(m.panel == nil && m.offer.current?.app == .teams)
        for second in 25...100 { m.send(.tick, at: Double(second)) }
        #expect(!m.log.contains(.stop))
        m.send(.released(pid: 1), at: 101)
        m.send(.tick, at: 104)
        #expect(m.panel == .ended(stopsIn: 10)) // its own end
    }

    /// However short the countdown is, it doesn't run out while a look is under way.
    @Test func thatCountdownWaitsForALookUnderWay() {
        var m = Machine()
        m.settings.callAutoStopSeconds = 3
        m.teamsCall()
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.send(.leftBeforeJoining(.teams), at: 20)
        #expect(m.send(.tick, at: 23) == [.lookFor(.teams)])
        #expect(m.send(.tick, at: 24) == [])
        #expect(m.send(.found(.teams, false), at: 25).contains(.stop))
    }

    /// Keep recording in that countdown: the looks go on, so a call joined after all still ends its transcript.
    @Test func keepRecordingAfterAPreJoinScreenClosedStillFindsTheCall() {
        var m = leftBeforeJoining()
        m.send(.pressedMain, at: 22)
        #expect(m.panel == nil)
        _ = m.looksThatSeeNothing(23...40)
        var second = 41.0
        while !m.send(.tick, at: second).contains(.lookFor(.teams)), second < 60 { second += 1 }
        m.send(.found(.teams, true), at: second)
        #expect(m.offer.current?.app == .teams && !m.log.contains(.stop))
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103)
        #expect(m.panel == .ended(stopsIn: 10))
    }

    /// Teams still holds the microphone as the next pre-join screen opens: no `.took` tells of that call.
    @Test func aCallOpenedAfterOneLeftBeforeJoiningIsOffered() {
        var m = leftBeforeJoining()
        _ = m.looksThatSeeNothing(21...30)
        m.send(.sessionFinished(entries: 0, detail: "1 min"), at: 31)
        var second = 32.0
        while !m.send(.tick, at: second).contains(.lookFor(.teams)) { second += 1; if second > 60 { break } }
        m.send(.found(.teams, true), at: second)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
    }

    /// An app set to Off isn't looked at again, so a call joined after all couldn't take the end back: its end stays the
    /// microphone's release.
    @Test func leftBeforeJoiningIsNoEndForAnAppSetToOff() {
        var m = Machine()
        m.settings.callModes = [.zoom: .offer]
        m.teamsCall()
        m.send(.sessionStarted(byPanel: false), at: 4)
        m.send(.tick, at: 7)
        m.send(.leftBeforeJoining(.teams), at: 20)
        #expect(m.panel == nil)
        m.send(.released(pid: 1), at: 61)
        m.send(.tick, at: 64)
        #expect(m.panel == .ended(stopsIn: 10))
    }

    @Test func leftBeforeJoiningChangesNothingWithoutItsTranscript() {
        var m = Machine()
        m.teamsCall()
        m.send(.leftBeforeJoining(.teams), at: 5) // no transcript
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 13))
        m.send(.pressedMain, at: 6)
        m.send(.sessionStarted(byPanel: true), at: 6)
        m.send(.leftBeforeJoining(.zoom), at: 7) // another app's
        #expect(m.panel == nil && m.offer.current?.app == .teams)
        m.send(.sessionStopping, at: 8)
        m.send(.leftBeforeJoining(.teams), at: 9) // it is stopping already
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

    @Test(arguments: [CallApp.meet, .slack]) func aCheckedHolderNotSeenDoesNotHoldUpAnAppsCall(app: CallApp) {
        var m = Machine()
        m.send(.took(.checked(app), pid: 7), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(app, false), at: 4)
        m.send(.took(.app(.teams), pid: 1), at: 20)
        m.send(.tick, at: 23)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
        // Its call seen after all was joined since the look that saw none, so it is the newer one.
        m.send(.found(app, true), at: 24)
        #expect(m.panel == .offer(title: "\(app.title) call", app: app, hidesIn: 15))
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
}
