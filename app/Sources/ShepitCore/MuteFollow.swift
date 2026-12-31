/// A call's mute control, as Accessibility reads it (`MuteButton`).
public protocol MuteControl {
    /// true = muted now; nil when it no longer reads as a mute control.
    var muted: Bool? { get }
    /// The title of its window; "" when it can't be read.
    var windowTitle: String { get }
    /// Only a window that is gone: one on another Space, or of an app too busy to answer, isn't.
    var windowClosed: Bool { get }
    /// The browser it is in, for a control on Meet's page.
    var browser: Browser? { get }
    /// The titles of its window's tabs; nil when they couldn't all be read.
    var tabs: [String]? { get }
}

public enum MuteEvent: Equatable, Sendable {
    case muted(Bool)
    /// The app's screen before joining, which has a mute control too, was closed with no call in its place. Teams can hold
    /// the microphone for long after (known bugs design §4.1).
    case leftBeforeJoining(CallApp)
}

/// Follows a call's mute control, a step twice a second (`MuteWatch`). Without one it looks for it every 3 s for a minute,
/// then every 30 s; for as long as Meet's tab is behind another one, every 3 s. One that hasn't read for 3 s is gone (call
/// ended): it says "not muted" and looks again. One on Meet's page behind another tab isn't gone: the last state stays
/// (Meet in other browsers design §7).
public struct MuteFollow<Control: MuteControl> {
    /// A look at the windows of the call's app; nil: of every meeting app.
    public typealias Look = (CallApp?) -> (control: Control?, windows: [MeetingTitle.Window])

    private var control: Control?
    private let app: CallApp?
    private let look: Look
    /// As last told.
    private var muted: Bool?
    /// Its window was the screen before joining when last read.
    private var beforeJoining = false
    /// Its page is behind another tab, or was and it hasn't been found again.
    private var behind = false
    /// The page's button, while the one of Meet's small window is followed.
    private var page: Control?
    private var steps = 0, looks = 0, misses = 0

    /// `control`: one found already. `app`: the call's; nil when it isn't known.
    public init(_ control: Control?, app: CallApp?, look: @escaping Look) {
        self.control = control
        self.app = app
        self.look = look
    }

    public mutating func step() -> [MuteEvent] {
        steps += 1
        guard let control else {
            if timeToLook {
                let found = look(app)
                self.control = found.control
                // Meet's tab is behind another one: its button is there as soon as the tab is back, so the looks stay close.
                if app == .meet, found.control == nil, MeetingTitle.detect(found.windows).app != .meet { looks = 0 }
            }
            return []
        }
        if let now = control.muted {
            found()
            // No title says nothing: an app closing the window may be too busy to give it.
            let title = control.windowTitle
            if !title.isEmpty { beforeJoining = MeetingTitle.isBeforeJoining(title) }
            return tell(now)
        }
        if let browser = control.browser {
            let title = browser.page(control.windowTitle)
            if title.isEmpty, behind, !control.windowClosed { return [] } // too busy to answer
            if !title.isEmpty, MeetingTitle.meet(title) == nil {
                if !behind { (behind, steps, looks) = (true, 0, 0) }
                misses = 0
                if timeToLook {
                    if let small = look(app).control { return follow(small, page: control) }
                    if let tabs = control.tabs, !tabs.isEmpty, tabs.allSatisfy({ MeetingTitle.meet($0) == nil }) { return callEnded() }
                }
                return []
            }
            // Meet's tab is back, or its small window closed: its button is there or soon will be.
            if behind || control.windowClosed, let button = look(app).control { return follow(button) }
        }
        misses += 1
        guard misses >= 6 else { return tell(muted ?? false) }
        if let page { // the small window is gone, and the tab may still be behind
            let events = follow(page)
            behind = true
            return events
        }
        let closed = beforeJoining && control.windowClosed
        self.control = nil
        found()
        beforeJoining = false
        guard closed else { return tell(false) }
        // Cancelled, or joined in another window.
        let teams = look(.teams)
        self.control = teams.control
        return (MeetingTitle.leftBeforeJoining(teams.windows) ? [.leftBeforeJoining(.teams)] : [])
            + tell(teams.control == nil ? false : muted ?? false)
    }

    /// The call is over: a button behind another tab is waited for no more, or what is said after the call would be left out.
    public mutating func callEnded() -> [MuteEvent] {
        page = nil
        guard behind else { return [] }
        control = nil
        found()
        return tell(false)
    }

    /// Every 3 s for a minute, then every 30 s.
    private var timeToLook: Bool {
        mutating get {
            guard steps % (looks < 20 ? 6 : 60) == 0 else { return false }
            looks += 1
            return true
        }
    }

    private mutating func follow(_ button: Control, page: Control? = nil) -> [MuteEvent] {
        control = button
        self.page = page
        found()
        return tell(button.muted ?? muted ?? false)
    }

    /// No button is waited for: the next wait looks often again.
    private mutating func found() {
        if behind { (steps, looks) = (0, 0) }
        (misses, behind) = (0, false)
    }

    private mutating func tell(_ now: Bool) -> [MuteEvent] {
        guard now != muted else { return [] }
        muted = now
        return [.muted(now)]
    }
}
