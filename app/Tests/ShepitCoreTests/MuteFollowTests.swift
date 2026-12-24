import Testing
@testable import ShepitCore

/// A mute control the test sets.
private final class Control: MuteControl {
    var muted: Bool?
    var windowTitle: String
    var windowClosed = false

    init(_ muted: Bool?, in window: String = "Weekly sync") {
        self.muted = muted
        windowTitle = window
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
