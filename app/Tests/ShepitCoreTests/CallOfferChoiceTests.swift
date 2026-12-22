import Foundation
import Testing
@testable import ShepitCore

/// What a call gets: its app's choice, the rules by name, and its language.
struct CallOfferChoiceTests {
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
        #expect(m.offer.current == nil) // at once: with a panel that waits for a button no tick follows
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

    /// Chrome on a page that isn't Meet is looked at again and again: a look whose answer takes a while must not start the stop
    /// countdown over each time.
    @Test func theStopCountdownDoesntStartOverAtEachLookForACallNotSeen() {
        var m = Machine()
        m.settings.callAutoStopSeconds = 30
        m.teamsCall()
        m.send(.sessionStarted(byPanel: false), at: 5)
        m.send(.took(.checked(.meet), pid: 7), at: 20)
        m.send(.released(pid: 1), at: 100)
        m.send(.tick, at: 103) // the countdown begins, and Chrome's first look
        var answer: Double? = 105, stopped: Double?
        for second in 104...200 {
            let t = Double(second)
            if answer == t { m.send(.found(.meet, false), at: t); answer = nil }
            let effects = m.send(.tick, at: t)
            if effects.contains(.lookFor(.meet)) { answer = t + 2 }
            if effects.contains(.stop) { stopped = stopped ?? t }
        }
        #expect(stopped == 134) // waited for the first look's answer, at 105, then 30 s from the last tick before it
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
