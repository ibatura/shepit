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
/// then every 30 s. One that hasn't read for 3 s is gone (call ended): it says "not muted" and looks again. One on Meet's
/// page behind another tab isn't gone: the last state stays (Meet in other browsers design §7).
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
            if timeToLook { self.control = look(app).control }
            return []
        }
        if let now = control.muted {
            (misses, behind) = (0, false)
            // No title says nothing: an app closing the window may be too busy to give it.
            let title = control.windowTitle
            if !title.isEmpty { beforeJoining = MeetingTitle.isBeforeJoining(title) }
            return tell(now)
        }
        if let browser = control.browser {
            let title = browser.page(control.windowTitle)
            if !title.isEmpty, MeetingTitle.meet(title) == nil {
                if !behind { (behind, steps, looks) = (true, 0, 0) }
                misses = 0
                if timeToLook {
                    if let found = look(app).control { return follow(found) }
                    if let tabs = control.tabs, !tabs.isEmpty, tabs.allSatisfy({ MeetingTitle.meet($0) == nil }) { return callEnded() }
                }
                return []
            }
            // Meet's tab is back, or its small window closed: its button is there or soon will be.
            if behind || control.windowClosed, let found = look(app).control { return follow(found) }
        }
        misses += 1
        guard misses >= 6 else { return tell(muted ?? false) }
        let closed = beforeJoining && control.windowClosed
        self.control = nil
        (misses, behind) = (0, false)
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
        guard behind else { return [] }
        control = nil
        (misses, behind) = (0, false)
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

    private mutating func follow(_ found: Control) -> [MuteEvent] {
        control = found
        (misses, behind) = (0, false)
        return tell(found.muted ?? muted ?? false)
    }

    private mutating func tell(_ now: Bool) -> [MuteEvent] {
        guard now != muted else { return [] }
        muted = now
        return [.muted(now)]
    }
}
