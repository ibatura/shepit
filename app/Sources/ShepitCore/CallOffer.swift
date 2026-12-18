import Foundation

/// Apps whose calls get an offer; the raw values are the keys of `Settings.callModes` and what notes and databases keep.
public enum CallApp: String, Sendable, CaseIterable {
    case teams = "Teams", zoom = "Zoom", meet = "Meet", slack = "Slack"

    /// The name shown on screen; `rawValue` is what settings, notes and databases keep.
    public var title: String {
        switch self {
        case .teams: "Teams"
        case .zoom: "Zoom"
        case .meet: "Google Meet"
        case .slack: "Slack"
        }
    }

    /// "Teams call": the name of a call that has none of its own.
    public var callName: String { String(localized: "\(title) call") }

    /// The title of a stored app name, or the name itself when this version doesn't know it.
    public static func title(of stored: String) -> String { CallApp(rawValue: stored)?.title ?? stored }
}

/// What a process holding the microphone is (call offer design §5.1). An app's microphone is its call; a checked holder's
/// counts only once its call is seen: a browser with a Meet tab, Slack with a huddle window (Slack calls design §4).
public enum CallSource: Equatable, Sendable {
    case app(CallApp), checked(CallApp)

    /// Slack's app and its helpers (Slack 4.52): the helper holds the microphone, the app has the windows.
    public static let slackBundle = "com.tinyspeck.slackmacgap"

    static let browsers = ["com.google.Chrome", "com.microsoft.edgemac", "com.brave.Browser",
                           "company.thebrowser.Browser", "org.chromium.Chromium"]

    /// nil = not a call app. Prefixes, because the microphone is held by helpers
    /// ("com.microsoft.teams2.modulehost", "com.google.Chrome.helper", probe of 2026-11-11).
    public init?(bundleID: String) {
        if bundleID.hasPrefix("com.microsoft.teams2") {
            self = .app(.teams)
        } else if bundleID.hasPrefix("us.zoom.xos") {
            self = .app(.zoom)
        } else if Self.browsers.contains(where: bundleID.hasPrefix) {
            self = .checked(.meet)
        } else if bundleID.hasPrefix(Self.slackBundle) { // its helper holds the microphone (2026-12-11)
            self = .checked(.slack)
        } else {
            return nil
        }
    }

    /// The app of an app's microphone; nil for a checked holder.
    var app: CallApp? { if case .app(let app) = self { app } else { nil } }
    /// The app either way: the call it would be.
    var kind: CallApp {
        switch self {
        case .app(let app), .checked(let app): app
        }
    }
}

/// Decides when to offer a meeting transcript, start it and stop it (call offer design §5.3). Pure: fed with
/// events and the time, it returns what to do and keeps what the floating panel shows in `panel`.
public struct CallOffer: Sendable {
    public enum Event: Equatable, Sendable {
        /// A process took or released the microphone (`CallWatch`).
        case took(CallSource, pid: Int32), released(pid: Int32)
        /// Answers to `.lookFor` (for that app) and `.lookForName`.
        case found(CallApp, Bool), named(String)
        /// Last time's name of a repeating meeting, shown until the app shows one. With rules it decides only if the app
        /// shows none within the wait: the app's own name goes first (settings review design §7.1).
        case remembered(String)
        /// The panel's main and second button.
        case pressedMain, pressedOther
        /// A language picked for the call, on its panel or in the 🎙 menu (meeting languages spec §6): nothing else changes.
        case languageChosen(String)
        /// Home's Start for the call that runs now (`current`), with its offer on screen or not.
        case startCurrent
        case sessionStarted(byPanel: Bool)
        /// The start asked for (`Effect.start`) can't happen, or its call is over: an offer's comes back.
        case startRefused
        /// Stop was pressed or the session stopped by itself: it is finishing.
        case sessionStopping
        /// `problem`: what went wrong with it, in the interface language ("People not told apart").
        case sessionFinished(entries: Int, detail: String, problem: String? = nil)
        /// Once a second while `needsTick`.
        case tick
    }

    public enum Panel: Equatable, Sendable {
        /// Start transcript · Not this call. `hidesIn` nil: stays until a button is pressed.
        case offer(title: String, app: CallApp, hidesIn: Int?)
        /// Start now · Don't record.
        case autoStart(title: String, app: CallApp, startsIn: Int)
        /// Keep recording · Stop now.
        case ended(stopsIn: Int)
        /// Name people · Close. With a `problem` it stays until a button, or the next call's offer.
        case ready(detail: String, problem: String? = nil)
    }

    public enum Outcome: String, Sendable, CaseIterable { case started, startedAutomatically, dismissed, hidden }

    public enum Effect: Equatable, Sendable {
        /// Whether a checked holder's call is seen: a Meet tab, Slack's huddle window.
        case lookFor(CallApp)
        case lookForName
        /// `language`: the call's (`language(_:)`); nil with Language for each meeting off, for the main one.
        case start(title: String?, app: CallApp, language: String? = nil)
        case stop, removeEmptyNote, namePeople
        case record(Outcome, app: CallApp)
    }

    /// Seconds an app must hold the microphone to count as a call, and must have released it to count as the end.
    static let hold: TimeInterval = 3
    /// How long a checked holder whose call wasn't seen waits for the next look.
    static let lookRetry: TimeInterval = 10
    /// How long the choice waits for the call's name when the app has rules (settings review design §7.1).
    static let namingWait: TimeInterval = 5
    static let readySeconds: TimeInterval = 8
    /// How long the pointer on the panel holds its countdown each time it comes onto it: one left there doesn't hold a
    /// start or a stop back for the whole call.
    static let pointerWait: TimeInterval = 10

    private enum Phase: Equatable {
        case pending
        /// A checked holder's look; `next` nil: waiting for the answer.
        case checking(next: Date?)
        /// Confirmed while the last transcript was finishing: offered once it has.
        case held
        /// Confirmed, and its app has rules: the choice waits for the name.
        case naming(since: Date)
        /// `auto`: the panel counts down to a start.
        case offered(since: Date, auto: Bool)
        /// Nothing more to show for this call.
        case quiet
    }

    private struct Call {
        var pid: Int32
        /// A checked holder becomes `.app` once its call is seen: its microphone is the call from then on.
        var source: CallSource
        var since: Date
        var releasedAt: Date?
        /// The name the app shows.
        var name: String?
        var remembered: String?
        var phase = Phase.pending
        /// The language picked for it (`.languageChosen`); Not this call and Don't record drop it.
        var picked: String?

        /// nil until a checked holder's call is seen.
        var app: CallApp? { source.app }
        /// The name the call goes by.
        var title: String? { name ?? remembered }

        /// Let go of the microphone for longer than a short gap: the call is over.
        func ended(_ now: Date) -> Bool { releasedAt.map { now.timeIntervalSince($0) >= CallOffer.hold } ?? false }

        /// Taken again by the same process: the 3 s count unbroken seconds.
        mutating func taken(_ now: Date) {
            releasedAt = nil
            if phase == .pending { since = now }
        }
    }

    private struct Session {
        /// It belongs to a call: started from the panel or during one, or a call started while it recorded (known bugs
        /// design §4.1). Its end is that call's; without an entry it is removed.
        var ours: Bool
        var end = End.open
        var endingSince: Date? { if case .counting(let since) = end { since } else { nil } }
    }

    /// How a session's end stands: nothing yet, the stop countdown, or stopping. Keep recording opens it again: it
    /// answers one end, and the next call's asks anew.
    private enum End: Equatable { case open, counting(since: Date), stopping }

    /// Every call app holding the microphone, one set to Off too: `follows` says which count.
    private var holders: [Int32: CallSource] = [:]
    /// The holders whose look saw no call: the stop countdown doesn't wait for them again.
    private var notCalls: Set<Int32> = []
    /// When each checked holder was last looked at: one that gives way and comes back waits for its retry instead of a
    /// new look, so two unseen holders don't keep Accessibility busy (review after the merge, 2026-12-18).
    private var lastLook: [Int32: Date] = [:]
    private var call: Call?
    /// Another app's call on its way while `call` is one and nothing is recorded: it takes `call`'s place once it counts
    /// (known bugs design §4.1: a Teams call joined during an open huddle).
    private var newer: Call?
    /// The calls that gave their place and still hold the microphone, the latest last: each comes back as answered.
    private var earlier: [Call] = []
    private var session: Session?
    /// `until` nil: until a button (a problem mustn't go unseen).
    private var ready: (until: Date?, detail: String, problem: String?)?
    /// A start asked of the host and not confirmed or refused yet: macOS's microphone prompt can take a while. `outcome`:
    /// how its offer ended; nil for Home's Start of a call answered before.
    private var starting: (outcome: Outcome?, app: CallApp)?
    /// Since when the pointer is on the panel, and how long it held the countdowns before: `panelTime`.
    private var pointerSince: Date?
    private var pointerHeld: TimeInterval = 0
    /// The time of the last event: where the pointer was is known only at each one.
    private var lastEvent: Date?
    public private(set) var panel: Panel?

    public init() {}

    public struct Current: Equatable, Sendable {
        public var name: String?
        public var app: CallApp
        /// The host fills it in from `language(_:)`; nil with Language for each meeting off.
        public var language: String?

        public init(name: String?, app: CallApp, language: String? = nil) {
            self.name = name
            self.app = app
            self.language = language
        }
    }

    /// The call running now, once it counts as one (also after a dismiss): the window offers Start for it.
    public var current: Current? {
        guard let call, let app = call.app, call.releasedAt == nil else { return nil }
        switch call.phase {
        case .naming, .offered, .quiet: return Current(name: call.title, app: app)
        case .pending, .checking, .held: return nil
        }
    }

    /// The language a meeting of `app` named `name` starts in (meeting languages spec §5, §6): nil with Language for each
    /// meeting off; else the pick of the call when it is of that app, else its rule's and app's, else the main one.
    public func language(app: CallApp?, name: String?, _ settings: Settings) -> String? {
        guard settings.languageForEachMeeting else { return nil }
        if let app, call?.app == app, let picked = call?.picked { return picked }
        return settings.callLanguage(app: app, name: name)
    }

    /// The call's own language, for its panel, Home and its start; nil without a call. Worked out when asked, so a change
    /// of settings shows at once. Also while the app lets go of the microphone for a moment, as the panel stays up then.
    public func language(_ settings: Settings) -> String? {
        guard let call, let app = call.app else { return nil }
        return language(app: app, name: call.title, settings)
    }

    /// Whether time alone can change anything: without it no timer needs to run.
    public var needsTick: Bool {
        (call.map { ($0.phase != .quiet && $0.phase != .held) || $0.releasedAt != nil } ?? false) || newer != nil
            || session?.endingSince != nil || ready?.until != nil
    }

    /// `pointerOnPanel`: the pointer is on the panel, or about to be. Its countdowns wait for it, `pointerWait` at most
    /// each time (a Start pressed in the last second was lost to the tick that hid the offer, 2026-12-16).
    public mutating func handle(_ event: Event, at now: Date, settings: Settings, pointerOnPanel: Bool = false) -> [Effect] {
        if pointerOnPanel, panel != nil {
            pointerSince = pointerSince ?? lastEvent ?? now // it came some time after the last look
        } else if let since = pointerSince {
            pointerHeld += min(now.timeIntervalSince(since), Self.pointerWait)
            pointerSince = nil
        }
        lastEvent = now
        var effects: [Effect] = []
        earlier = earlier.filter { !$0.ended(now) && follows($0.source, settings) }
        if let next = newer, next.ended(now) || !follows(next.source, settings) { newer = nil }
        switch event {
        case .took(let source, let pid):
            holders[pid] = source
            if call?.pid == pid {
                // Slack lets the microphone go and takes it again as a huddle starts (Slack calls design §4.1): a name
                // lookup dropped while it was released is asked again.
                if let current = call, current.releasedAt != nil, current.app != nil, current.name == nil {
                    switch current.phase {
                    case .naming, .offered: effects.append(.lookForName)
                    default: break
                    }
                }
                call?.taken(now)
            } else if newer?.pid == pid {
                newer?.taken(now)
            } else if let index = earlier.firstIndex(where: { $0.pid == pid }) {
                earlier[index].taken(now)
            } else if !follows(source, settings) {
                break
            } else if call == nil || (call?.app == nil && source.app != nil) {
                // A checked holder whose call wasn't seen does not hold up an app's call; it stays in `holders`.
                begin(pid, source, now)
            } else {
                giveWay(now, settings)
            }
        case .released(let pid):
            holders[pid] = nil
            lastLook[pid] = nil
            notCalls.remove(pid)
            if call?.pid == pid, call?.releasedAt == nil { call?.releasedAt = now }
            if newer?.pid == pid { newer?.releasedAt = now }
            if let index = earlier.firstIndex(where: { $0.pid == pid }) { earlier[index].releasedAt = now }
        case .found(let app, let found):
            // Only the answer one of the two calls waits for: a late one for another holder changes nothing.
            let retry = Phase.checking(next: now + Self.lookRetry)
            if newer?.phase == .checking(next: nil), app == newer?.source.kind {
                if found {
                    newer?.source = .app(app)
                    effects += takePlace(now, settings)
                } else {
                    newer?.phase = retry
                    if let pid = newer?.pid { notCalls.insert(pid) }
                }
                break
            }
            guard call?.phase == .checking(next: nil), app == call?.source.kind else { break }
            if found {
                call?.source = .app(app)
                if follows(.app(app), settings) { effects += offer(now, settings) } // not one turned Off during the look
            } else {
                call?.phase = retry
                if let pid = call?.pid { notCalls.insert(pid) }
                giveWay(now, settings)
            }
        case .named(let name):
            call?.name = name
            if case .naming = call?.phase { decide(now, settings) }
        case .remembered(let name):
            call?.remembered = name
        case .pressedMain:
            // The buttons act on the panel that was on screen.
            switch panel {
            case .ended:
                session?.end = .open
            case .offer(_, let app, _), .autoStart(_, let app, _):
                effects.append(start(app, .started, settings))
            case .ready:
                ready = nil
                effects.append(.namePeople)
            case nil:
                break
            }
        case .startCurrent:
            guard session == nil, current != nil, let app = call?.app else { break }
            if case .offered = call?.phase {
                effects.append(start(app, .started, settings)) // counted like its offer's Start
            } else {
                // The offer was answered already, or never shown; or this is its start again, after macOS's prompt.
                if starting?.app != app { starting = (nil, app) }
                effects.append(.start(title: call?.title, app: app, language: language(settings)))
            }
        case .pressedOther:
            switch panel {
            case .ended:
                effects.append(.stop)
                session?.end = .stopping
            case .offer(_, let app, _), .autoStart(_, let app, _):
                effects.append(.record(.dismissed, app: app))
                call?.phase = .quiet
                call?.picked = nil // a later start for this call gets its app's or rule's language (spec §6, round 5)
            case .ready, nil:
                ready = nil
            }
        case .languageChosen(let language):
            // Only a call seen to be one: a pick for a transcript started by hand mustn't stick to Slack holding the
            // microphone for a voice clip, and pass to a huddle seen later on it (review after the merge, 2026-12-18).
            if call?.app != nil { call?.picked = language }
        case .sessionStarted(let byPanel):
            // Counted as started only now: a start that failed (model missing, folder error) never gets here.
            if byPanel, let starting, let outcome = starting.outcome { effects.append(.record(outcome, app: starting.app)) }
            starting = nil
            let confirmed = call?.app != nil && call?.phase != .pending
            session = Session(ours: byPanel || confirmed)
            switch call?.phase {
            case .naming?, .offered?: call?.phase = .quiet
            default: break
            }
            ready = nil
        case .startRefused:
            // Also after an automatic start, as an offer: a countdown would run into the same refusal.
            let offered = Phase.offered(since: panelTime(now), auto: false)
            if starting?.outcome != nil, session == nil, let app = call?.app, app == starting?.app, call?.phase == .quiet { call?.phase = offered }
            starting = nil
        case .sessionStopping:
            session?.end = .stopping
        case .sessionFinished(let entries, let detail, let problem):
            if session?.ours == true, entries == 0 {
                effects.append(.removeEmptyNote)
            } else {
                ready = (problem == nil ? panelTime(now) + Self.readySeconds : nil, detail, problem)
            }
            session = nil
            if let call, call.phase == .held, follows(call.source, settings) { effects += offer(now, settings) }
        case .tick:
            break
        }
        effects += advance(now, settings)
        panel = currentPanel(now, settings)
        return effects
    }

    /// A checked holder whose call wasn't seen, waiting for its next look, gives way to a holder of another kind: Chrome
    /// holds the microphone for a page that isn't Meet and a Slack huddle starts, or the reverse. That one is looked at in
    /// its 3 s, not after the wait (end-of-branch review, 2026-12-18).
    private mutating func giveWay(_ now: Date, _ settings: Settings) {
        guard let current = call, current.app == nil, case .checking(_?) = current.phase,
              let other = holders.filter({ $0.value.kind != current.source.kind && follows($0.value, settings) }).min(by: { $0.key < $1.key })
        else { return }
        begin(other.key, other.value, now)
    }

    /// Follows another app's call beside `call` until it counts (known bugs design §4.1). `call` keeps its panel and
    /// Home's Start meanwhile. Nothing while a transcript runs or a start is on its way: the microphone is that call's.
    private mutating func followNewer(_ now: Date, _ settings: Settings) -> [Effect] {
        guard let call, call.app != nil, call.phase != .pending, session == nil, starting == nil else {
            newer = nil
            return []
        }
        // An app before a checked holder, then the one looked at longest ago, so that two unseen ones take turns.
        let others = holders.filter { $0.value.kind != call.source.kind && follows($0.value, settings) && !answered($0.value) }
        func order(_ pid: Int32, _ source: CallSource) -> (Int, Date, Int32) { (source.app == nil ? 1 : 0, lastLook[pid] ?? .distantPast, pid) }
        if let first = others.min(by: { order($0.key, $0.value) < order($1.key, $1.value) }), first.key != newer?.pid {
            let waits = if case .checking(_?) = newer?.phase { true } else { newer == nil }
            if waits || (newer?.app == nil && first.value.app != nil) { newer = holder(first.key, first.value, now) }
        }
        guard var next = newer else { return [] }
        var effects: [Effect] = []
        let counts = wait(&next, now, &effects)
        newer = next
        return counts ? effects + takePlace(now, settings) : effects
    }

    /// `newer` counts: it is the call now, and the one before stays as answered.
    private mutating func takePlace(_ now: Date, _ settings: Settings) -> [Effect] {
        var effects: [Effect] = []
        if var before = call {
            if case .offered = before.phase, let app = before.app { effects.append(.record(.hidden, app: app)) }
            before.phase = .quiet
            earlier.append(before)
        }
        call = newer
        newer = nil
        return effects + offer(now, settings)
    }

    /// A holder on its way to being a call: the microphone for 3 s unbroken, then for a checked one its looks. True once
    /// an app's call counts; a checked one's counts with its look's answer.
    private mutating func wait(_ holder: inout Call, _ now: Date, _ effects: inout [Effect]) -> Bool {
        switch holder.phase {
        case .pending where holder.releasedAt == nil && now.timeIntervalSince(holder.since) >= Self.hold:
            if holder.app != nil { return true }
        case .checking(let next?) where now >= next:
            break
        default:
            return false
        }
        holder.phase = .checking(next: nil)
        lastLook[holder.pid] = now
        effects.append(.lookFor(holder.source.kind))
        return false
    }

    /// Whether a holder can become the call. An app set to Off gets no offer, but a transcript that runs ends with its call,
    /// so it is followed, and looked at, only while one does (known bugs design §4.1).
    private func follows(_ source: CallSource, _ settings: Settings) -> Bool {
        session != nil || settings.callMode(for: source.kind) != .off
    }

    /// The holder becomes the call: one already on its way goes on with its progress, one that gave its place comes back.
    private mutating func begin(_ pid: Int32, _ source: CallSource, _ now: Date) {
        if newer?.pid == pid {
            call = newer
            newer = nil
        } else if let index = earlier.firstIndex(where: { $0.pid == pid }) {
            call = earlier.remove(at: index)
        } else {
            call = holder(pid, source, now)
        }
    }

    private func holder(_ pid: Int32, _ source: CallSource, _ now: Date) -> Call {
        var holder = Call(pid: pid, source: source, since: now)
        if source.app == nil, let last = lastLook[pid], now < last + Self.lookRetry {
            holder.phase = .checking(next: last + Self.lookRetry) // looked at a moment ago: back to its wait
        }
        return holder
    }

    private mutating func start(_ app: CallApp, _ outcome: Outcome, _ settings: Settings) -> Effect {
        starting = (outcome, app)
        call?.phase = .quiet
        return .start(title: call?.title, app: app, language: language(settings))
    }

    /// The call is confirmed: offer it, unless a transcript already runs. A transcript that is finishing no longer
    /// records: the call waits for it, back-to-back calls (the author, 2026-11-19). With rules for its app the choice
    /// waits for the name; without, the panel is up at once and the name fills in.
    private mutating func offer(_ now: Date, _ settings: Settings) -> [Effect] {
        if session?.end == .stopping {
            call?.phase = .held
            return []
        }
        // A call confirmed while a transcript runs is its call, and one in the stop countdown goes on.
        session?.ours = true
        session?.end = .open
        guard session == nil, let app = call?.app else {
            call?.phase = .quiet
            return []
        }
        if settings.hasCallRules(for: app) {
            call?.phase = .naming(since: now)
        } else {
            decide(now, settings)
        }
        return [.lookForName] // also for Home's Start when the choice is Off
    }

    /// The call's choice (settings review design §7.1): Auto or Offer puts its panel up; Off leaves Home's Start only.
    private mutating func decide(_ now: Date, _ settings: Settings) {
        guard let app = call?.app else { return }
        let choice = settings.callChoice(app: app, name: call?.title), time = panelTime(now)
        call?.phase = choice == .off ? .quiet : .offered(since: time, auto: choice == .auto)
        if choice != .off, ready?.problem != nil { ready = nil } // its place is taken for good; the meeting's page says it too
    }

    /// The clock of the panel's countdowns (offer, start, stop, ready): it stands while the pointer is on the panel.
    private func panelTime(_ now: Date) -> Date {
        now - pointerHeld - (pointerSince.map { min(now.timeIntervalSince($0), Self.pointerWait) } ?? 0)
    }

    /// What the passing of time changes.
    private mutating func advance(_ now: Date, _ settings: Settings) -> [Effect] {
        var effects: [Effect] = []
        let time = panelTime(now)
        if let current = call {
            let ended = current.ended(now)
            if ended || !follows(current.source, settings) {
                if case .offered = current.phase, let app = current.app { effects.append(.record(.hidden, app: app)) }
                // Only a call ends a transcript, not a holder that never counted as one.
                if ended, current.app != nil, current.phase != .pending, session != nil, session?.end != .stopping {
                    session?.end = .counting(since: time)
                }
                call = nil
            }
        }
        if call == nil, let next = nextHolder(settings) {
            begin(next.pid, next.source, now)
            // A call that comes back: its name may not have been found before its place was taken.
            if session == nil, call?.phase == .quiet, call?.title == nil { effects.append(.lookForName) }
        }
        // While a new holder may still turn out to be a call, the stop countdown waits.
        if let current = call, current.releasedAt == nil, session?.endingSince != nil, !notCalls.contains(current.pid),
           current.phase == .pending || current.phase == .checking(next: nil) {
            session?.end = .counting(since: time)
        }
        if var current = call {
            switch current.phase {
            case .pending, .checking:
                let counts = wait(&current, now, &effects)
                call = current
                if counts { effects += offer(now, settings) }
            case .naming(let since) where now.timeIntervalSince(since) >= Self.namingWait:
                decide(now, settings)
            case .offered(let since, let auto):
                guard let app = current.app else { break }
                let elapsed = time.timeIntervalSince(since)
                if auto {
                    if elapsed >= Double(settings.callAutoStartSeconds) {
                        effects.append(start(app, .startedAutomatically, settings))
                    }
                } else if settings.callOfferSeconds > 0, elapsed >= Double(settings.callOfferSeconds) {
                    effects.append(.record(.hidden, app: app))
                    call?.phase = .quiet
                }
            default:
                break
            }
        }
        effects += followNewer(now, settings)
        if let since = session?.endingSince, time.timeIntervalSince(since) >= Double(settings.callAutoStopSeconds) {
            effects.append(.stop)
            session?.end = .stopping
        }
        if let until = ready?.until, time >= until { ready = nil }
        return effects
    }

    /// Whether the app's call gave its place and is still open. By app: another of its processes is the same call.
    private func answered(_ source: CallSource) -> Bool { earlier.contains { $0.source.kind == source.kind } }

    /// The holder that becomes the call once there is none: an app before a checked one, the one already on its way first,
    /// then the lowest pid. A call that gave its place comes back before a checked holder nobody has seen a call behind,
    /// unless a transcript runs: then the new one may be where it goes on.
    private func nextHolder(_ settings: Settings) -> (pid: Int32, source: CallSource)? {
        func order(_ pid: Int32, _ source: CallSource) -> (Int, Int, Int32) { (source.app == nil ? 1 : 0, pid == newer?.pid ? 0 : 1, pid) }
        let unanswered = holders.filter { follows($0.value, settings) && !answered($0.value) }
            .min { order($0.key, $0.value) < order($1.key, $1.value) }
        if let unanswered, unanswered.value.app != nil || session != nil || earlier.isEmpty { return (unanswered.key, unanswered.value) }
        return earlier.last.map { ($0.pid, $0.source) }
    }

    private func currentPanel(_ now: Date, _ settings: Settings) -> Panel? {
        let time = panelTime(now)
        func left(_ total: Int, _ since: Date) -> Int { max(0, Int((Double(total) - time.timeIntervalSince(since)).rounded(.up))) }
        if let since = session?.endingSince { return .ended(stopsIn: left(settings.callAutoStopSeconds, since)) }
        if let call, case .offered(let since, let auto) = call.phase, let app = call.app {
            let title = call.title ?? app.callName
            if auto { return .autoStart(title: title, app: app, startsIn: left(settings.callAutoStartSeconds, since)) }
            return .offer(title: title, app: app, hidesIn: settings.callOfferSeconds == 0 ? nil : left(settings.callOfferSeconds, since))
        }
        return ready.map { .ready(detail: $0.detail, problem: $0.problem) }
    }
}

extension CallOffer {
    /// The line of the "Transcript ready" panel: "42 min · 3 people · Weekly sync". The title goes last: the panel has
    /// one line, and a long title cut the numbers off (the author, 2026-11-20).
    public static func readyDetail(title: String?, duration: TimeInterval, speakers: Int?, recognised: Int = 0) -> String {
        let minutes = max(1, Int((duration / 60).rounded()))
        let people = speakers.flatMap { $0 > 0 ? counted($0, one: "1 person", other: "\($0) people") : nil }
        let known = recognised > 0 ? counted(recognised, one: "1 recognised", other: "\(recognised) recognised") : nil // voices design §9
        return [String(localized: "\(minutes) min", comment: "not a count: min is short for minutes"), people, known, title].compactMap { $0 }.joined(separator: " · ")
    }
}

extension CallOffer.Panel {
    /// What the floating panel says (visual style §6). `seconds` is the countdown behind the progress bar.
    public struct Text: Equatable, Sendable {
        public var title, status: String
        /// In red under the title.
        public var problem: String?
        public var seconds: Int?
        public var main, other: String
    }

    public var text: Text {
        switch self {
        case .offer(let title, let app, let hidesIn):
            Text(title: title, status: hidesIn.map { String(localized: "\(app.title) · hides in \($0) s", comment: "not a count: s is seconds") } ?? app.title,
                 seconds: hidesIn, main: String(localized: "Start transcript"), other: String(localized: "Not this call"))
        case .autoStart(let title, let app, let startsIn):
            Text(title: title, status: String(localized: "\(app.title) · transcript starts in \(startsIn) s", comment: "not a count: s is seconds"),
                 seconds: startsIn, main: String(localized: "Start now"), other: String(localized: "Don't record"))
        case .ended(let stopsIn):
            Text(title: String(localized: "Call ended"), status: String(localized: "Transcript stops in \(stopsIn) s", comment: "not a count: s is seconds"),
                 seconds: stopsIn, main: String(localized: "Keep recording"), other: String(localized: "Stop now"))
        case .ready(let detail, let problem):
            Text(title: String(localized: "Transcript ready"), status: detail, problem: problem, seconds: nil,
                 main: String(localized: "Name people"), other: String(localized: "Close"))
        }
    }
}
