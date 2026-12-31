import Testing
@testable import ShepitCore

// Spec §5.4 "Meeting name". Sample titles, to be replaced with real ones from Task 11.
struct MeetingTitleTests {
    /// A window by its whole title, as Accessibility gives it.
    private func w(_ app: String, _ title: String, inCall: Bool = false) -> MeetingTitle.Window {
        guard let browser = Browser.supported.first(where: { $0.name == app }) else { return .init(app: app, title: title, inCall: inCall) }
        return .init(page: browser.page(title), of: browser)
    }

    @Test func newTeamsCallWindowIsTheOneWithTheMuteButton() {
        // Window titles as Teams showed them on the call of 2026-11-04.
        let windows = [w("Microsoft Teams", "Ivan/ Iryna: Sync with HR"),
                       w("Microsoft Teams", "Refinement: Phase 3 Requirements Gaps and Open Questions", inCall: true),
                       w("Microsoft Teams", "Calendar"), w("Google Chrome", "Meet - Other - Google Chrome")]
        #expect(MeetingTitle.detect(windows) == ("Refinement: Phase 3 Requirements Gaps and Open Questions", .teams))
        #expect(MeetingTitle.detect([w("Microsoft Teams", "Weekly sync | Microsoft Teams", inCall: true)]) == ("Weekly sync", .teams))
        #expect(MeetingTitle.detect([w("Microsoft Teams", "Calendar", inCall: true)]) == (nil, .teams))
        // The pre-join screen of a meeting with no name (2026-11-12).
        #expect(MeetingTitle.detect([w("Microsoft Teams", "Meeting join", inCall: true)]) == (nil, .teams))
    }

    @Test func teamsScreenBeforeJoiningIsToldFromTheCall() {
        #expect(MeetingTitle.isBeforeJoining("Meeting join") && MeetingTitle.isBeforeJoining("Meeting join | Microsoft Teams"))
        for title in ["Weekly sync", "Weekly sync | Meeting join", "Meeting join rules | Microsoft Teams", "Calendar | Microsoft Teams", ""] {
            #expect(!MeetingTitle.isBeforeJoining(title), "\(title)")
        }
    }

    /// The windows after Teams' screen before joining closed: only its views left means Cancel.
    @Test func leftBeforeJoiningOnlyWhenNoWindowCanBeACalls() {
        let views = [w("Microsoft Teams", "Calendar | Microsoft Teams"), w("Microsoft Teams", "Chat | Olha | Microsoft Teams")]
        #expect(MeetingTitle.leftBeforeJoining(views))
        #expect(!MeetingTitle.leftBeforeJoining(views + [w("Microsoft Teams", "Weekly sync", inCall: true)]))
        #expect(!MeetingTitle.leftBeforeJoining(views + [w("Microsoft Teams", "Weekly sync")])) // a lobby, or still opening
        #expect(!MeetingTitle.leftBeforeJoining(views + [w("Microsoft Teams", "Meeting join")])) // the next one's
        #expect(!MeetingTitle.leftBeforeJoining([w("Slack", "Olha - Acme - Slack")])) // Teams' are on another Space
    }

    @Test func teamsMeetingWindowGivesTheName() {
        let result = MeetingTitle.detect([w("Microsoft Teams", "Weekly sync | Microsoft Teams")])
        #expect(result.title == "Weekly sync" && result.app == .teams)
    }

    @Test func teamsMainViewsAreIgnored() {
        for title in ["Chat | Olha Barbara | Microsoft Teams", "Calendar | Calendar | Microsoft Teams", "Activity | Microsoft Teams", "Microsoft Teams"] {
            #expect(MeetingTitle.detect([w("Microsoft Teams", title)]).app == nil, "\(title)")
        }
    }

    @Test func aTeamsMeetingAmongOtherTeamsWindows() {
        let result = MeetingTitle.detect([w("Microsoft Teams", "Chat | Olha | Microsoft Teams"), w("Microsoft Teams", "Release review | Microsoft Teams")])
        #expect(result.title == "Release review")
    }

    @Test func meetTabInABrowser() {
        #expect(MeetingTitle.detect([w("Google Chrome", "Meet - Weekly sync - Google Chrome - Ivan (Work)")]) == ("Weekly sync", .meet))
        #expect(MeetingTitle.detect([w("Arc", "Meet – Design review")]) == ("Design review", .meet))
        #expect(MeetingTitle.detect([w("Safari", "Meet - abc-defg-hij")]) == (nil, .meet))
        #expect(MeetingTitle.detect([w("Google Chrome", "abc-defg-hij - Google Chrome")]) == (nil, .meet))
        // Chrome during a call, 2026-11-06.
        #expect(MeetingTitle.detect([w("Google Chrome", "Meet: \"abc-defg-hij\" – Camera and microphone recording - Google Chrome – Ivan (Ivan (private))")]) == (nil, .meet))
        #expect(MeetingTitle.detect([w("Google Chrome", "Meet: \"Weekly sync\" – Microphone recording – Part of group Work - Google Chrome – Ivan")]) == ("Weekly sync", .meet))
        #expect(MeetingTitle.detect([w("Google Chrome", "Meet - Weekly sync - Audio playing - Google Chrome")]) == ("Weekly sync", .meet))
    }

    /// The windows' titles as on the calls of 2026-12-31, with invented names.
    @Test func eachBrowsersOwnNameIsCutOffAndNoOther() {
        #expect(MeetingTitle.detect([w("Google Chrome Canary", "Meet - Weekly sync – Microphone recording – Google Chrome Canary")]) == ("Weekly sync", .meet))
        #expect(MeetingTitle.detect([w("Google Chrome", "Meet - Weekly sync - Google Chrome (Incognito)")]) == ("Weekly sync", .meet))
        for browser in Browser.supported {
            for name in ["Weekly sync", "Design - Architecture review", "Weekly - Operations"] {
                let added = browser.inTitles ? " - \(browser.name)" : ""
                #expect(MeetingTitle.detect([w(browser.name, "Meet - \(name)\(added)")]) == (name, .meet), "\(browser.name)")
            }
        }
        #expect(MeetingTitle.detect([w("Arc", "Meet - Design - Architecture review")]) == ("Design - Architecture review", .meet)) // only a whole word
        // A name with the browser's own in it.
        #expect(MeetingTitle.detect([w("Google Chrome", "Meet - Google Chrome - rollout - Google Chrome – Ivan")]) == ("Google Chrome - rollout", .meet))
        #expect(MeetingTitle.detect([w("Safari", "Meet - Safari - rollout")]) == ("Safari - rollout", .meet))
    }

    @Test func meetsHomePageAndOneStillLoadingAreNoCall() {
        for title in ["Google Meet", "Google Meet - Google Chrome", "Google Meet - Google Chrome - Ivan (Work)", "Meet - Google Chrome - Ivan", "Meet"] {
            #expect(MeetingTitle.detect([w("Google Chrome", title)]) == (nil, nil), "\(title)")
        }
        #expect(MeetingTitle.detect([w("Safari", "Meet - Google Meet training")]) == ("Google Meet training", .meet))
    }

    @Test func otherWindowsGiveNothing() {
        #expect(MeetingTitle.detect([w("Google Chrome", "Inbox - Gmail - Google Chrome"), w("Finder", "Meet - x")]) == (nil, nil))
        #expect(MeetingTitle.detect([]) == (nil, nil))
    }

    @Test func teamsWinsOverMeet() {
        #expect(MeetingTitle.detect([w("Google Chrome", "Meet - A"), w("Microsoft Teams", "B | Microsoft Teams")]) == ("B", .teams))
    }

    @Test func zoomCallGivesTheAppAndATopicWhenTheTitleHasOne() {
        #expect(MeetingTitle.detect([w("zoom.us", "Zoom Meeting")]) == (nil, .zoom))
        #expect(MeetingTitle.detect([w("zoom.us", "Zoom Workplace", inCall: true)]) == (nil, .zoom))
        #expect(MeetingTitle.detect([w("zoom.us", "Design review", inCall: true)]) == ("Design review", .zoom))
        #expect(MeetingTitle.detect([w("zoom.us", "Zoom Workplace")]) == (nil, nil)) // the app open, no call
    }

    @Test func aMeetTabThatIsNotTheActiveOneIsFound() {
        // Tabs are listed as windows of the browser too.
        let windows = [w("Google Chrome", "Inbox - Gmail - Google Chrome"), w("Google Chrome", "Meet - Weekly sync")]
        #expect(MeetingTitle.detect(windows) == ("Weekly sync", .meet))
    }

    @Test func muteLabelsOfTeamsMeetAndZoom() {
        for label in ["Unmute mic", "Turn on microphone (⌘ + d)", "Unmute audio", "Увімкнути мікрофон"] { #expect(MeetingTitle.micMuted(byLabel: label) == true, "\(label)") }
        for label in ["Mute All", "Unmute All", "Ask All to Unmute", "Mute participants upon entry", "Mute tab", "Unmute site", "Mute notifications"] { #expect(MeetingTitle.micMuted(byLabel: label) == nil, "\(label)") }
        #expect(MeetingTitle.micMuted(byLabel: "Mute call audio") == false) // "call" holds "all" but isn't it
        for label in ["Mute mic", "Turn off microphone (⌘ + d)", "Mute audio", "Mute my audio"] { #expect(MeetingTitle.micMuted(byLabel: label) == false, "\(label)") }
        for label in ["Camera", "Leave", "Microsoft Teams", ""] { #expect(MeetingTitle.micMuted(byLabel: label) == nil, "\(label)") }
    }

    // Slack calls design §5: the huddle window is "<name> - <workspace> - Slack" and has the mute button.
    @Test func slackHuddleWindowGivesTheName() {
        #expect(MeetingTitle.detect([w("Slack", "Olena K. - Acme - Slack", inCall: true)]) == ("Olena K.", .slack))
        #expect(MeetingTitle.detect([w("Slack", "design-review - Acme - Slack", inCall: true)]) == ("design-review", .slack))
        // The main window has the huddle bar but no mute button: it never names the call.
        #expect(MeetingTitle.detect([w("Slack", "Olena K. (DM) - Acme - 13 new items - Slack [Main]")]) == (nil, nil))
        #expect(MeetingTitle.detect([w("Slack", "Olena K. (DM) - Acme - Slack [Main]"),
                                     w("Slack", "Olena K. - Acme - Slack", inCall: true)]) == ("Olena K.", .slack))
    }

    @Test func aSlackHuddleWithNoNameInItsTitleIsStillSlack() {
        for title in [" - Acme - Slack", "Slack", ""] {
            #expect(MeetingTitle.detect([w("Slack", title, inCall: true)]) == (nil, .slack), "\(title)")
        }
    }

    @Test func aSlackHuddleWinsOverATeamsMeetingChat() {
        let windows = [w("Microsoft Teams", "Weekly sync | Microsoft Teams"), w("Slack", "Olena K. - Acme - Slack", inCall: true)]
        #expect(MeetingTitle.detect(windows) == ("Olena K.", .slack))
        // Teams' own call window still goes first.
        #expect(MeetingTitle.detect([w("Slack", "Olena K. - Acme - Slack", inCall: true),
                                     w("Microsoft Teams", "Weekly sync", inCall: true)]) == ("Weekly sync", .teams))
    }

    @Test func slackMuteLabelsAndControls() {
        #expect(MeetingTitle.micMuted(byLabel: "Mute microphone") == false)
        #expect(MeetingTitle.micMuted(byLabel: "Unmute microphone") == true)
        // Slack's "Mute conversation" and "Mute my microphone" (Audio & video settings) are checkboxes: not the huddle's mic.
        for app in ["Slack", "Microsoft Teams", "zoom.us", "Google Chrome"] { #expect(MeetingTitle.isMuteControl(role: "AXButton", app: app), "\(app)") }
        for role in ["AXCheckBox", "AXMenuItem"] {
            #expect(!MeetingTitle.isMuteControl(role: role, app: "Slack"), "\(role)")
            for app in ["Microsoft Teams", "zoom.us"] { #expect(MeetingTitle.isMuteControl(role: role, app: app), "\(role) \(app)") }
        }
        #expect(!MeetingTitle.isMuteControl(role: "AXStaticText", app: "Microsoft Teams"))
    }
}
