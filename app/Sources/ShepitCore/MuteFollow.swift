/// A call's mute control, as Accessibility reads it (`MuteButton`).
public protocol MuteControl {
    /// true = muted now; nil when it no longer reads as a mute control.
    var muted: Bool? { get }
    /// The title of its window; "" when it can't be read.
    var windowTitle: String { get }
    /// Only a window that is gone: one on another Space, or of an app too busy to answer, isn't.
    var windowClosed: Bool { get }
}

public enum MuteEvent: Equatable, Sendable {
    case muted(Bool)
    /// The app's screen before joining, which has a mute control too, was closed with no call in its place. Teams can hold
    /// the microphone for long after (known bugs design §4.1).
    case leftBeforeJoining(CallApp)
}

/// Follows a call's mute control, a step twice a second (`MuteWatch`). Without one it looks for it every 3 s for a minute,
/// then every 30 s. One that hasn't read for 3 s is gone (call ended): it says "not muted" and looks again.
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
            if steps % (looks < 20 ? 6 : 60) == 0 {
                looks += 1
                self.control = look(app).control
            }
            return []
        }
        if let now = control.muted {
            misses = 0
            // No title says nothing: an app closing the window may be too busy to give it.
            let title = control.windowTitle
            if !title.isEmpty { beforeJoining = MeetingTitle.isBeforeJoining(title) }
            return tell(now)
        }
        misses += 1
        guard misses >= 6 else { return tell(muted ?? false) }
        let closed = beforeJoining && control.windowClosed
        self.control = nil
        misses = 0
        beforeJoining = false
        guard closed else { return tell(false) }
        // Cancelled, or joined in another window.
        let teams = look(.teams)
        self.control = teams.control
        return (MeetingTitle.leftBeforeJoining(teams.windows) ? [.leftBeforeJoining(.teams)] : [])
            + tell(teams.control == nil ? false : muted ?? false)
    }

    private mutating func tell(_ now: Bool) -> [MuteEvent] {
        guard now != muted else { return [] }
        muted = now
        return [.muted(now)]
    }
}
