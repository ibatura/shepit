import Testing
@testable import ShepitCore

/// A mute control the test sets.
private final class Control: MuteControl {
    var muted: Bool?
    var windowTitle: String
    var windowClosed = false
    let browser: Browser?
    var tabs: [String]?

    init(_ muted: Bool?, in window: String = "Weekly sync", browser: Browser? = nil) {
        self.muted = muted
        windowTitle = window
        self.browser = browser
    }

    /// Another tab is put in front of Meet's: the button isn't in the page any more.
    func putBehind(_ title: String = "Inbox") {
        muted = nil
        windowTitle = title
        tabs = ["Meet - Weekly sync", title]
    }

    /// Its window closes: nothing of it reads any more.
    func close() {
        muted = nil
        windowTitle = ""
        windowClosed = true
    }
}

/// The windows a look sees, and the looks taken.
private final class Screen {
    var control: Control?
    var windows: [MeetingTitle.Window] = []
    var looks: [CallApp?] = []

    func follow(_ control: Control?, app: CallApp? = .teams) -> MuteFollow<Control> {
        MuteFollow(control, app: app) { app in
            self.looks.append(app)
            return (self.control, self.windows)
        }
    }
}

private extension MuteFollow {
    /// What `count` steps told, in order.
    mutating func steps(_ count: Int) -> [MuteEvent] { (0..<count).flatMap { _ in step() } }
}

struct MuteFollowTests {
    private let views = [MeetingTitle.Window(app: "Microsoft Teams", title: "Calendar | Microsoft Teams")]

    @Test func onlyChangesAreTold() {
        let button = Control(true), screen = Screen()
        var follow = screen.follow(button)
        #expect(follow.steps(3) == [.muted(true)])
        button.muted = false
        #expect(follow.steps(3) == [.muted(false)])
        #expect(screen.looks.isEmpty)
    }

    /// Until it reads, the microphone counts as on: nothing said is left out.
    @Test func aControlThatNeverReadCountsAsNotMuted() {
        var follow = Screen().follow(Control(nil))
        #expect(follow.steps(10) == [.muted(false)])
    }

    /// A moment without an answer changes nothing; 3 s of it, and the control is gone.
    @Test func aControlThatStopsReadingIsLookedForAgain() {
        let button = Control(true), screen = Screen()
        var follow = screen.follow(button, app: .zoom)
        _ = follow.step()
        button.muted = nil
        #expect(follow.steps(5) == [])
        button.muted = true
        #expect(follow.steps(1) == [])
        button.muted = nil
        #expect(follow.steps(6) == [.muted(false)])
        screen.control = Control(true)
        #expect(follow.steps(7) == [.muted(true)])
        #expect(screen.looks == [.zoom])
    }

    /// Every 3 s for a minute, then every 30 s; every app's windows when the call's isn't known.
    @Test func looksGetRarer() {
        let screen = Screen()
        var follow = screen.follow(nil, app: nil)
        #expect(follow.steps(120) == [])
        #expect(screen.looks.count == 20 && screen.looks.allSatisfy { $0 == nil })
        _ = follow.steps(120)
        #expect(screen.looks.count == 22)
    }

    /// Cancel on Teams' screen before joining (J12). Teams can be too busy closing the window to give its title.
    @Test(arguments: [true, false]) func cancelBeforeJoiningIsTold(titleLost: Bool) {
        let button = Control(true, in: "Meeting join | Microsoft Teams"), screen = Screen()
        screen.windows = views
        var follow = screen.follow(button, app: nil)
        _ = follow.step()
        if titleLost {
            button.windowTitle = ""
            #expect(follow.step() == [])
        }
        button.close()
        #expect(follow.steps(6) == [.leftBeforeJoining(.teams), .muted(false)])
        #expect(screen.looks == [.teams])
        #expect(follow.steps(5) == []) // once
    }

    /// A lobby, or a call still opening, may have no mute control yet: no cancel, and looks go on. A control found then starts
    /// anew: its end isn't that screen's, also when its title never reads.
    @Test func aCallStillOpeningIsNoCancel() {
        let button = Control(true, in: "Meeting join"), screen = Screen(), call = Control(true, in: "")
        screen.windows = views + [.init(app: "Microsoft Teams", title: "Weekly sync")]
        var follow = screen.follow(button)
        _ = follow.step()
        button.close()
        #expect(follow.steps(6) == [.muted(false)])
        screen.control = call
        #expect(follow.steps(6) == [.muted(true)])
        screen.windows = views
        call.close()
        #expect(follow.steps(6) == [.muted(false)])
        #expect(screen.looks.count == 2) // as it closed, and the next one
    }

    /// The call opened in a window of its own: its control is followed at once.
    @Test func joiningInAnotherWindowIsNoCancel() {
        let button = Control(true, in: "Meeting join"), screen = Screen(), call = Control(false)
        screen.windows = views + [.init(app: "Microsoft Teams", title: "Weekly sync", inCall: true)]
        screen.control = call
        var follow = screen.follow(button)
        _ = follow.step()
        button.close()
        #expect(follow.steps(6) == [])
        #expect(follow.step() == [.muted(false)])
    }

    /// Only that screen, closed: not a call that ended, one joined in the same window, nor a window that only can't be seen.
    @Test func anotherEndIsNoCancel() {
        for (before, after, closed) in [("Weekly sync", "Weekly sync", true), ("Meeting join", "Weekly sync", true), ("Meeting join", "Meeting join", false)] {
            let button = Control(false, in: before), screen = Screen()
            screen.windows = views
            var follow = screen.follow(button)
            _ = follow.step()
            button.windowTitle = after
            #expect(follow.step() == [])
            button.close()
            button.windowClosed = closed
            #expect(follow.steps(6) == [], "\(before), then \(after)")
            #expect(screen.looks.isEmpty)
        }
    }
}

/// Muted, with Meet's tab behind another one (Meet in other browsers design §7).
struct MuteBehindATabTests {
    private let safari = Browser.supported.first { $0.name == "Safari" }!
    private let screen = Screen()

    /// Muted in Meet, then another tab put in front of it.
    private func behind(_ browser: Browser? = nil) -> (button: Control, follow: MuteFollow<Control>) {
        let button = Control(true, in: "Meet - Weekly sync", browser: browser ?? safari)
        var follow = screen.follow(button, app: .meet)
        #expect(follow.step() == [.muted(true)])
        button.putBehind()
        return (button, follow)
    }

    @Test func theLastStateStaysUntilTheTabIsBack() {
        var (button, follow) = behind()
        #expect(follow.steps(1200) == []) // 10 minutes
        #expect((38...42).contains(screen.looks.count)) // every 3 s for a minute, then every 30 s
        // Back: the page has a button of its own again.
        button.windowTitle = "Meet - Weekly sync"
        screen.control = Control(true, in: "Meet - Weekly sync", browser: safari)
        let looks = screen.looks.count
        #expect(follow.steps(2) == [] && screen.looks.count == looks + 1)
        screen.control?.muted = false
        #expect(follow.step() == [.muted(false)])
        // Behind a second time: the looks begin anew.
        screen.control?.putBehind()
        screen.control = nil
        screen.looks = []
        #expect(follow.steps(60) == [] && screen.looks.count == 10)
    }

    @Test func aWindowWhoseTitleEndsWithTheBrowsersName() {
        let chrome = Browser.supported[0]
        let button = Control(true, in: "Meet - Weekly sync - Google Chrome - Work", browser: chrome)
        var follow = screen.follow(button, app: .meet)
        _ = follow.step()
        button.putBehind("Inbox - Google Chrome - Work")
        #expect(follow.steps(100) == [])
        // A call with no name, left: its title is Meet's only without the browser's name.
        let code = Control(true, in: "abc-defg-hij - Google Chrome - Work", browser: chrome)
        var left = screen.follow(code, app: .meet)
        _ = left.step()
        code.muted = nil
        #expect(left.steps(6) == [.muted(false)])
    }

    @Test func itsWindowClosedBehindAnotherTabIsNotMuted() {
        var (button, follow) = behind()
        #expect(follow.steps(20) == [])
        button.close()
        #expect(follow.steps(6) == [.muted(false)])
        // The next call's button is looked for soon again.
        screen.looks = []
        #expect(follow.steps(60) == [] && screen.looks.count == 10)
    }

    /// Meet's small window is closed, and the call goes on in its tab.
    @Test func theSmallWindowClosedAndTheTabStillBehind() {
        var (button, follow) = behind()
        let small = Control(true, in: "Meet - Weekly sync", browser: safari)
        screen.control = small
        _ = follow.steps(6)
        small.close()
        screen.control = nil
        #expect(follow.steps(100) == [])
        // The tab closed, or the call over: not muted.
        var over = follow
        button.tabs = ["Inbox"]
        #expect(follow.steps(60) == [.muted(false)])
        #expect(over.callEnded() == [.muted(false)])
    }

    /// Unmuted in the page while the small window goes and the look doesn't find the page's button yet.
    @Test func thePagesButtonReadsAgainAfterTheSmallWindow() {
        var (button, follow) = behind()
        let small = Control(true, in: "Meet - Weekly sync", browser: safari)
        screen.control = small
        _ = follow.steps(6)
        small.close()
        screen.control = nil
        (button.muted, button.windowTitle) = (false, "Meet - Weekly sync")
        #expect(follow.steps(7) == [.muted(false)])
    }

    @Test func theCallEndedWhileTheSmallWindowIsFollowed() {
        var (_, follow) = behind()
        let small = Control(true, in: "Meet - Weekly sync", browser: safari)
        screen.control = small
        _ = follow.steps(6)
        #expect(follow.callEnded() == [])
        small.close()
        screen.control = nil
        #expect(follow.steps(6) == [.muted(false)])
    }

    @Test func aTitleThatCantBeReadChangesNothing() {
        var (button, follow) = behind()
        #expect(follow.steps(3) == [])
        button.windowTitle = ""
        #expect(follow.steps(20) == [])
    }

    /// The transcript began with Meet's tab behind another one: no button was seen yet. The looks stay close until the tab is
    /// in front, then get rarer as for any call without one.
    @Test func behindFromTheStartTheLooksStayClose() {
        let screen = Screen(), firefox = Browser.supported.first { $0.name == "Firefox" }!
        var follow = screen.follow(nil, app: .meet)
        screen.windows = [.init(page: "Inbox", of: firefox)]
        #expect(follow.steps(1200) == [] && screen.looks.count == 200) // ten minutes, every 3 s
        screen.windows = [.init(page: "Meet - Weekly sync", of: firefox)]
        screen.looks = []
        #expect(follow.steps(240) == [] && (20...22).contains(screen.looks.count))
        screen.control = Control(true, in: "Meet - Weekly sync", browser: firefox)
        #expect(follow.steps(61) == [.muted(true)])
    }

    @Test func backWithoutAButtonIsNotMuted() {
        var (button, follow) = behind()
        _ = follow.steps(100)
        button.windowTitle = "Meet - Weekly sync"
        #expect(follow.steps(5) == [])
        #expect(follow.step() == [.muted(false)])
    }

    @Test func theTabClosedBehindAnotherIsNotMuted() {
        var (button, follow) = behind()
        #expect(follow.steps(10) == [])
        button.tabs = ["Inbox", "Google Meet"]
        #expect(follow.steps(6) == [.muted(false)])
        #expect(follow.steps(6) == [])
    }

    /// Too many tabs to read them all, a browser too busy to answer, or its window on another Space: nothing is known.
    @Test(arguments: [nil, []] as [[String]?]) func whatCantBeReadChangesNothing(tabs: [String]?) {
        var (button, follow) = behind()
        button.tabs = tabs
        #expect(follow.steps(100) == [])
    }

    /// Chrome Canary shows Meet's button in a small window then, with Meet's title.
    @Test func meetsSmallWindowIsFollowed() {
        var (button, follow) = behind()
        _ = follow.step()
        let small = Control(true, in: "Meet - Weekly sync", browser: safari)
        screen.control = small
        #expect(follow.steps(6) == [])
        small.muted = false
        #expect(follow.step() == [.muted(false)])
        small.muted = true
        _ = follow.step()
        // It closes as the tab comes back.
        button.windowTitle = "Meet - Weekly sync"
        small.close()
        screen.control = Control(true, in: "Meet - Weekly sync", browser: safari)
        let looks = screen.looks.count
        #expect(follow.steps(3) == [] && screen.looks.count == looks + 1)
    }

    /// The page keeps Meet's title after the call is left.
    @Test func aCallLeftIsNotMuted() {
        let button = Control(true, in: "Meet - Weekly sync", browser: safari)
        var follow = screen.follow(button, app: .meet)
        _ = follow.step()
        button.muted = nil
        #expect(follow.steps(5) == [])
        #expect(follow.step() == [.muted(false)])
    }

    @Test func theCallsEndEndsTheWait() {
        var (_, follow) = behind()
        #expect(follow.steps(10) == [])
        #expect(follow.callEnded() == [.muted(false)])
        #expect(follow.callEnded() == [] && follow.steps(100) == [])
        // One that is read isn't touched.
        var read = screen.follow(Control(true, in: "Meet - Weekly sync", browser: safari), app: .meet)
        _ = read.step()
        #expect(read.callEnded() == [] && read.steps(3) == [])
    }
}
