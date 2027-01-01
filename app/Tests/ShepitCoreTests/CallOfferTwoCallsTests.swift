import Foundation
import Testing
@testable import ShepitCore

/// Two calls open (known bugs design §4.1).
struct CallOfferTwoCallsTests {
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

    /// Chrome on a page that isn't Meet is looked at again and again; the huddle stays the call meanwhile.
    @Test func aBrowserBesideAnOpenHuddleTakesItsPlaceOnlyOnceItsMeetIsSeen() {
        var m = huddleOpen()
        m.send(.took(.checked(.meet), pid: 8), at: 100)
        #expect(m.send(.tick, at: 103) == [.lookFor(.meet)])
        #expect(m.offer.current?.app == .slack)
        #expect(m.send(.found(.meet, false), at: 104) == [])
        #expect(m.offer.current?.app == .slack && m.offer.needsTick)
        #expect(m.send(.tick, at: 106) == [])
        #expect(m.send(.tick, at: 107) == [.lookFor(.meet)])
        #expect(m.send(.found(.meet, true), at: 108) == [.lookForName])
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
        m.send(.tick, at: 203) // Teams counts: the transcript goes on with it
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

    /// Slack set to Off with a huddle open for hours: the Teams transcript must not record on with it (2026-12-20).
    @Test(arguments: [CallMode.off, .offer]) func aTranscriptGoesOnWithAnotherOpenCallUnlessItsAppIsOff(slack: CallMode) {
        var m = Machine()
        m.settings.callModes[.slack] = slack
        m.send(.took(.app(.teams), pid: teams), at: 0)
        m.send(.tick, at: 3)
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4)
        m.send(.took(.checked(.slack), pid: huddle), at: 50)
        m.send(.released(pid: teams), at: 100)
        let looks = m.send(.tick, at: 103)
        if slack == .off {
            #expect(looks.isEmpty && m.panel == .ended(stopsIn: 10))
            m.send(.tick, at: 112)
            #expect(m.send(.tick, at: 113) == [.stop])
        } else {
            #expect(looks == [.lookFor(.slack)])
            m.send(.found(.slack, true), at: 104)
            #expect(m.panel == nil && m.offer.current?.app == .slack)
        }
    }

    /// Chrome holds the microphone in a Meet lobby, a Teams call starts, then the Meet call is joined: it is the newer one.
    @Test func aCallJoinedLateOnAnOldHolderIsTheNewerOne() {
        var m = Machine()
        m.send(.took(.checked(.meet), pid: 8), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(.meet, false), at: 4)
        m.send(.took(.app(.teams), pid: teams), at: 100)
        m.send(.tick, at: 103)
        m.send(.pressedOther, at: 104) // Chrome is being looked at again
        m.send(.found(.meet, false), at: 104)
        #expect(m.send(.tick, at: 114) == [.lookFor(.meet)])
        m.send(.found(.meet, true), at: 115)
        #expect(m.panel == .offer(title: "Google Meet call", app: .meet, hidesIn: 15))
    }

    /// Both count at one moment: the newer one is offered, and the older one once that ends; no ticks for it meanwhile.
    @Test func ofTwoCallsThatCountAtOnceTheNewerIsFirst() {
        var m = Machine()
        m.send(.took(.app(.zoom), pid: 2), at: 0)
        m.send(.took(.app(.teams), pid: teams), at: 1)
        m.send(.tick, at: 10)
        #expect(m.panel == .offer(title: "Teams call", app: .teams, hidesIn: 15))
        m.send(.pressedOther, at: 11)
        #expect(!m.offer.needsTick)
        m.send(.released(pid: teams), at: 60)
        m.send(.tick, at: 63)
        #expect(m.panel == .offer(title: "Zoom call", app: .zoom, hidesIn: 15))
    }

    @Test func anAutomaticStartThatIsDueIsntLostToANewerCall() {
        var m = Machine()
        m.settings.callModes[.teams] = .auto
        m.teamsCall() // starts at 8
        m.send(.took(.app(.zoom), pid: 2), at: 5) // counts at 8
        #expect(m.send(.tick, at: 8).contains { if case .start(_, .teams, _) = $0 { true } else { false } })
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

    private let chrome = "com.google.Chrome", firefox = "org.mozilla.firefox"

    /// Chrome holds the microphone for another page, and a Meet call starts in Firefox: each is looked at by itself.
    @Test func aBrowserWithoutMeetAndOneWithIt() {
        var m = Machine()
        m.send(.took(.checked(.meet, browser: chrome), pid: 1), at: 0)
        #expect(m.send(.tick, at: 3) == [.lookFor(.meet, browser: chrome)])
        m.send(.took(.checked(.meet, browser: firefox), pid: 2), at: 3.5)
        m.send(.released(pid: 1), at: 3.6)
        #expect(m.send(.tick, at: 7) == [.lookFor(.meet, browser: firefox)]) // Chrome has let go with its look unanswered
        m.send(.found(.meet, true, browser: chrome), at: 7.2)
        #expect(m.panel == nil)
        #expect(m.send(.found(.meet, false, browser: firefox), at: 7.4) == [])
        #expect(m.send(.tick, at: 11) == [.lookFor(.meet, browser: firefox)])
        #expect(m.send(.found(.meet, true, browser: firefox), at: 11.2) == [.lookForName])
        #expect(m.offer.current == .init(name: nil, app: .meet, browser: firefox))
    }

    @Test func aMeetCallInEachOfTwoBrowsers() {
        var m = Machine()
        m.send(.took(.checked(.meet, browser: chrome), pid: 1), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(.meet, true, browser: chrome), at: 3.2)
        m.send(.named("Weekly sync"), at: 4)
        m.send(.took(.checked(.meet, browser: chrome), pid: 3), at: 5) // another process of the same browser: the same call
        #expect(m.looksThatSeeNothing(6...10) == [:])
        m.send(.took(.checked(.meet, browser: firefox), pid: 2), at: 10.5)
        #expect(m.send(.tick, at: 14) == [.lookFor(.meet, browser: firefox)])
        #expect(m.send(.found(.meet, true, browser: firefox), at: 14.2) == [.record(.hidden, app: .meet), .lookForName])
        #expect(m.panel == .offer(title: "Google Meet call", app: .meet, hidesIn: 15) && m.offer.current?.browser == firefox)
        m.send(.released(pid: 2), at: 16)
        m.send(.tick, at: 19)
        #expect(m.offer.current == .init(name: "Weekly sync", app: .meet, browser: chrome))
    }

    /// An app that is no browser, Shepit's own dictation among them: nothing is looked at, no timer runs, and it is no call of
    /// a transcript's either.
    @Test(arguments: [false, true]) func anAppThatIsNoBrowserIsNeverLookedAt(records: Bool) {
        var m = Machine()
        if records { m.send(.sessionStarted(byPanel: false), at: 0) }
        for (pid, app) in ["com.google.Chrome.beta", "com.anthropic.claudefordesktop", "dev.shepit.Shepit"].enumerated() {
            m.send(.took(.checked(.meet, browser: app), pid: Int32(pid)), at: 1)
        }
        #expect(m.looksThatSeeNothing(2...100) == [:])
        #expect(!m.offer.needsTick && m.offer.current == nil)
        for pid in 0..<3 { m.send(.released(pid: Int32(pid)), at: 101) }
        m.send(.tick, at: 105)
        #expect(m.log.isEmpty && m.panel == nil)
    }

    /// Off means never read (Meet in other browsers design §8): not even a transcript that runs has a look at it.
    @Test(arguments: [false, true]) func aBrowserThatIsOffIsNeverLookedAt(records: Bool) {
        var m = Machine()
        m.settings.callBrowsers = [firefox: false]
        if records { m.send(.sessionStarted(byPanel: false), at: 0) }
        m.send(.took(.checked(.meet, browser: firefox), pid: 2), at: 1)
        #expect(m.looksThatSeeNothing(2...30) == [:])
        m.send(.released(pid: 2), at: 31)
        m.send(.tick, at: 35)
        #expect(m.log.isEmpty && m.panel == nil)
    }

    /// Switched on, or a new one added, while it holds the microphone.
    @Test(arguments: ["org.mozilla.firefox", "com.example.browser"]) func aBrowserSwitchedOnDuringItsCallIsLookedAt(id: String) {
        var m = Machine()
        m.settings.callBrowsers = [firefox: false]
        m.send(.took(.checked(.meet, browser: id), pid: 2), at: 0)
        #expect(m.looksThatSeeNothing(1...30) == [:])
        m.settings.callBrowsers = [id: true]
        #expect(m.send(.tick, at: 30.5) == [.lookFor(.meet, browser: id)])
        #expect(m.send(.found(.meet, true, browser: id), at: 31) == [.lookForName])
        #expect(m.panel == .offer(title: "Google Meet call", app: .meet, hidesIn: 15))
    }

    /// Switched off during its call while a transcript runs: nothing is looked at, but the call's end, which only the
    /// microphone tells, still ends the transcript. Once that is over the browser is off like any other.
    @Test func aBrowserSwitchedOffDuringItsTranscript() {
        var m = Machine()
        m.send(.took(.checked(.meet, browser: firefox), pid: 2), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(.meet, true, browser: firefox), at: 3.2)
        m.send(.pressedMain, at: 4)
        m.send(.sessionStarted(byPanel: true), at: 4.2)
        m.settings.callBrowsers = [firefox: false]
        #expect(m.looksThatSeeNothing(5...30) == [:] && m.panel == nil)
        m.log = []
        m.send(.released(pid: 2), at: 31)
        m.send(.tick, at: 34)
        guard case .ended = m.panel else { Issue.record("no Call ended: \(String(describing: m.panel))"); return }
        for second in 35...45 { m.send(.tick, at: Double(second)) }
        #expect(m.log == [.stop])
        m.send(.sessionFinished(entries: 1, detail: "", problem: nil), at: 46)
        m.send(.took(.checked(.meet, browser: firefox), pid: 2), at: 60)
        #expect(m.looksThatSeeNothing(61...90) == [:] && m.offer.current == nil)
    }

    /// Switched off during its call with no transcript: the panel goes, and nothing comes of the call's end.
    @Test func aBrowserSwitchedOffDuringItsCall() {
        var m = Machine()
        m.send(.took(.checked(.meet, browser: firefox), pid: 2), at: 0)
        m.send(.tick, at: 3)
        m.send(.found(.meet, true, browser: firefox), at: 3.2)
        m.log = []
        m.settings.callBrowsers = [firefox: false]
        #expect(m.send(.tick, at: 5) == [.record(.hidden, app: .meet)])
        #expect(m.panel == nil && m.offer.current == nil && !m.offer.needsTick)
        m.log = []
        m.send(.released(pid: 2), at: 10)
        for second in 11...60 { m.send(.tick, at: Double(second)) }
        #expect(m.log.isEmpty && m.panel == nil)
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

    /// What holds whatever five holders, the buttons and a transcript do.
    @Test(arguments: 0..<40) func whatAlwaysHolds(seed: Int) {
        var random = Seeded(state: UInt64(seed)), m = Machine()
        m.settings.callModes = [.teams: seed % 3 == 0 ? .auto : .offer, .meet: .offer, .slack: seed % 4 == 0 ? .off : .offer, .zoom: .offer]
        let sources: [Int32: CallSource] = [1: .app(.teams), 2: .checked(.meet, browser: chrome), 3: .checked(.slack), 4: .checked(.meet, browser: firefox),
                                            5: .checked(.meet, browser: "com.example.notes")]
        var held: Set<Int32> = [], looks: [(app: CallApp, browser: String?)] = [], starting = false, records = false, stopping = false
        for step in 1...400 {
            let t = Double(step), pid = Int32.random(in: 1...5, using: &random)
            let event: CallOffer.Event
            switch Int.random(in: 0..<12, using: &random) {
            case 0, 1: event = held.contains(pid) ? .released(pid: pid) : .took(sources[pid]!, pid: pid)
            case 2 where !looks.isEmpty:
                let look = looks.removeFirst()
                event = .found(look.app, Bool.random(using: &random), browser: look.browser)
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
                case .lookFor(let app, let browser):
                    #expect(browser != "com.example.notes")
                    looks.append((app, browser))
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
                #expect(sources.contains { $0.value.kind == current.app && $0.value.browser == current.browser && held.contains($0.key) }, "\(current) isn't held at \(t)")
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
}
