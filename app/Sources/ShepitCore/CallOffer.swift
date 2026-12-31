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
    /// `browser`: the bundle ID of the app that holds the microphone, for Meet. Whether it is a browser at all, and on, the
    /// settings say (`Settings.canBeCall`).
    case app(CallApp), checked(CallApp, browser: String? = nil)

    /// Slack's app and its helpers (Slack 4.52): the helper holds the microphone, the app has the windows.
    public static let slackBundle = "com.tinyspeck.slackmacgap"

    /// nil = can't be a call. `bundleID`: the holder's own, by its beginning, because the microphone is held by helpers
    /// ("com.microsoft.teams2.modulehost", probe of 2026-11-11). `app`: that of the app its program is in, which tells a
    /// browser: Chrome Canary's helper has Chrome's ID (2026-12-31). Without it (its path can't be read) the ID does.
    public init?(bundleID: String, app: String?, safariRuns: @autoclosure () -> Bool) {
        if bundleID.hasPrefix("com.microsoft.teams2") {
            self = .app(.teams)
        } else if bundleID.hasPrefix("us.zoom.xos") {
            self = .app(.zoom)
        } else if bundleID.hasPrefix(Self.slackBundle) { // its helper holds the microphone (2026-12-11)
            self = .checked(.slack)
        } else if bundleID == "com.apple.WebKit.GPU" {
            // macOS's own process, one for every app that shows web pages; nothing public says whose it is (design §6).
            guard safariRuns() else { return nil }
            self = .checked(.meet, browser: "com.apple.Safari")
        } else if let browser = app ?? Browser.supported.map(\.bundleID).filter(bundleID.hasPrefix).max(by: { $0.count < $1.count }) {
            self = .checked(.meet, browser: browser)
        } else {
            return nil
        }
    }

    /// The app of an app's microphone; nil for a checked holder.
    var app: CallApp? { if case .app(let app) = self { app } else { nil } }
    /// The app either way: the call it would be.
    var kind: CallApp {
        switch self {
        case .app(let app), .checked(let app, _): app
        }
    }
    /// The bundle ID of a Meet holder's app.
    public var browser: String? { if case .checked(_, let browser) = self { browser } else { nil } }
    /// Another process of the same call: two browsers are two calls (Meet in other browsers design §6).
    func isSameCall(as other: CallSource) -> Bool { kind == other.kind && browser == other.browser }
}

/// Decides when to offer a meeting transcript, start it and stop it (call offer design §5.3). Pure: fed with
/// events and the time, it returns what to do and keeps what the floating panel shows in `panel`.
public struct CallOffer: Sendable {
    public enum Event: Equatable, Sendable {
        /// A process took or released the microphone (`CallWatch`).
        case took(CallSource, pid: Int32), released(pid: Int32)
        /// The screen before joining was closed, and no call of that app is seen (`MuteFollow`).
        case leftBeforeJoining(CallApp)
        /// Answers to `.lookFor` (for that app and browser) and `.lookForName`.
        case found(CallApp, Bool, browser: String? = nil), named(String)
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
        /// Whether a checked holder's call is seen: a Meet tab in the browser with that bundle ID, Slack's huddle window.
        case lookFor(CallApp, browser: String? = nil)
        case lookForName
        /// `language`: the call's (`language(_:)`); nil with Language for each meeting off, for the main one.
        case start(title: String?, app: CallApp, language: String? = nil)
        case stop, removeEmptyNote, namePeople
        case record(Outcome, app: CallApp)
    }

    /// Seconds an app must hold the microphone to count as a call, and must have released it to count as the end.
    static let hold: TimeInterval = 3
    /// How long a checked holder whose call wasn't seen waits for the next look: a moment after the first few, as the call may
    /// still be joining (a Meet call of 12 s was over before its second look, 2026-12-22), then longer each time, up to a
    /// minute, for a page that isn't Meet. Teams, looked at after a call left before joining, may have the next one soon.
    static func lookRetry(after looks: Int, of app: CallApp) -> TimeInterval {
        looks <= 3 ? 3 : app == .teams ? 10 : TimeInterval(min(60, 10 << min(looks - 4, 3)))
    }
    /// How long the choice waits for the call's name when the app has rules (settings review design §7.1).
    static let namingWait: TimeInterval = 5
    static let readySeconds: TimeInterval = 8
    /// How long the pointer on the panel holds its countdown each time it comes onto it: one left there doesn't hold a
    /// start or a stop back for the whole call.
    static let pointerWait: TimeInterval = 10

    private enum Phase: Equatable {
        /// Not a call yet: the microphone for 3 s unbroken, then a checked holder's look.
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

    /// An app holding the microphone, on its way to being a call or one already.
    private struct Call {
        let pid: Int32
        let source: CallSource
        var since: Date
        var releasedAt: Date?
        /// A checked holder's call was seen: its microphone is the call from then on.
        var seen = false
        /// The looks that saw no call. After one the stop countdown doesn't wait for this holder again.
        var looks = 0
        var unseen: Bool { looks > 0 }
        /// The name the app shows.
        var name: String?
        var remembered: String?
        var phase = Phase.pending
        /// The language picked for it (`.languageChosen`); Not this call and Don't record drop it.
        var picked: String?

        /// nil until a checked holder's call is seen.
        var app: CallApp? { seen ? source.kind : source.app }
        /// The name the call goes by.
        var title: String? { name ?? remembered }
        /// Counts as a call.
        var confirmed: Bool {
            switch phase {
            case .pending, .checking: false
            case .held, .naming, .offered, .quiet: true
            }
        }

        /// Let go of the microphone for longer than a short gap: the call is over.
        func ended(_ now: Date) -> Bool { releasedAt.map { now.timeIntervalSince($0) >= CallOffer.hold } ?? false }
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

    /// Every call app holding the microphone, one set to Off too (`follows` says which count), each on its own way to being a
    /// call. The one that was `call` last is last.
    private var calls: [Call] = []
    /// The process of `call`.
    private var front: Int32?
    /// The call the panel and Home's Start are for: the newest confirmed one (known bugs design §4.1: a Teams call joined
    /// during an open huddle). The others confirmed are answered, and come back when it ends. Set only to change it.
    private var call: Call? {
        get { index(front).map { calls[$0] } }
        set { if let newValue, let i = index(newValue.pid) { calls[i] = newValue } }
    }
    private func index(_ pid: Int32?) -> Int? { calls.firstIndex { $0.pid == pid } }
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
        /// The bundle ID of a Meet call's browser.
        public var browser: String?
        /// The host fills it in from `language(_:)`; nil with Language for each meeting off.
        public var language: String?

        public init(name: String?, app: CallApp, browser: String? = nil, language: String? = nil) {
            self.name = name
            self.app = app
            self.browser = browser
            self.language = language
        }
    }

    /// The call running now, once it counts as one (also after a dismiss): the window offers Start for it.
    public var current: Current? {
        guard let call, let app = call.app, call.releasedAt == nil, call.phase != .held else { return nil }
        return Current(name: call.title, app: app, browser: call.source.browser)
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
    public private(set) var needsTick = false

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
        var effects = letGo(now, settings)
        switch event {
        case .took(let source, let pid):
            guard let i = index(pid) else {
                calls.append(Call(pid: pid, source: source, since: now))
                break
            }
            // Slack lets the microphone go and takes it again as a huddle starts (Slack calls design §4.1): a name lookup
            // dropped while it was released is asked again.
            if pid == front, calls[i].releasedAt != nil, calls[i].name == nil {
                switch calls[i].phase {
                case .naming, .offered: effects.append(.lookForName)
                default: break
                }
            }
            calls[i].releasedAt = nil
            if calls[i].phase == .pending { calls[i].since = now } // the 3 s count unbroken seconds
        case .released(let pid):
            if let i = index(pid), calls[i].releasedAt == nil { calls[i].releasedAt = now }
        case .leftBeforeJoining(let app):
            // Teams can hold the microphone for long after (41 s, 2026-12-24). The transcript's countdown begins now, and the
            // app's microphone counts only once a call of it is seen: this one joined after all, or the next. An app set to
            // Off isn't looked at then, so only its release is an end.
            guard session?.end == .open, call?.app == app, settings.callMode(for: app) != .off else { break }
            for i in calls.indices where calls[i].source.kind == app {
                calls[i] = Call(pid: calls[i].pid, source: .checked(app), since: now, releasedAt: calls[i].releasedAt, looks: 1,
                                phase: .checking(next: now + Self.lookRetry(after: 1, of: app)))
            }
            front = nil
            let time = panelTime(now)
            session?.end = .counting(since: time)
        case .found(let app, let found, let browser):
            guard let i = calls.firstIndex(where: { $0.phase == .checking(next: nil) && $0.source.kind == app && $0.source.browser == browser }) else { break }
            // Seen after a look that saw none (a Meet lobby before): it began since then, whenever the microphone was taken.
            if found, calls[i].unseen { calls[i].since = now - Self.hold }
            calls[i].seen = found
            calls[i].looks = found ? 0 : calls[i].looks + 1
            calls[i].phase = found ? .pending : .checking(next: now + Self.lookRetry(after: calls[i].looks, of: app)) // seen, it counts at once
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
            session = Session(ours: byPanel || call != nil)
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
            if let call, call.phase == .held, follows(call, settings) { effects += offer(now, settings) }
        case .tick:
            break
        }
        effects += advance(now, settings)
        panel = currentPanel(now, settings)
        needsTick = call.map { ($0.phase != .quiet && $0.phase != .held) || $0.releasedAt != nil } ?? false
            || session?.endingSince != nil || ready?.until != nil || !waiting(settings).isEmpty
        return effects
    }

    /// The call that is over, or whose app was turned Off, isn't the call any more, and neither are the others that let the
    /// microphone go. Only a call's end ends a transcript, not a holder's that never counted as one.
    private mutating func letGo(_ now: Date, _ settings: Settings) -> [Effect] {
        var effects: [Effect] = []
        if let current = call, current.ended(now) || !follows(current, settings) {
            effects = hide()
            let time = panelTime(now)
            if current.ended(now), session != nil, session?.end != .stopping { session?.end = .counting(since: time) }
            front = nil
        }
        calls.removeAll { $0.ended(now) }
        for i in calls.indices where !follows(calls[i], settings) { // anew once it is on again
            calls[i] = Call(pid: calls[i].pid, source: calls[i].source, since: calls[i].since, releasedAt: calls[i].releasedAt)
        }
        return effects
    }

    /// Whether a holder can become the call. An app set to Off gets no offer, but a transcript that runs ends with its call,
    /// so it is followed, and looked at, only while one does (known bugs design §4.1). An app that is no browser never is.
    /// A browser switched off during its call is followed to its end while a transcript runs: that reads nothing in it.
    private func follows(_ holder: Call, _ settings: Settings) -> Bool {
        guard settings.canBeCall(holder.source) else { return session != nil && holder.confirmed }
        return session != nil || settings.callMode(for: holder.source.kind) != .off
    }

    /// The holders that can become the call now: the apps, the newest first, then the checked ones, the one waiting longest
    /// first. None while a transcript runs during its call, or a start is on its way: the microphone is that call's. Another
    /// process of a call's app is the same call. A transcript whose call ended doesn't go on with a call of an app set to Off.
    private func waiting(_ settings: Settings) -> [Call] {
        let ending = session?.endingSince != nil, call = call
        guard call == nil || ending || (session == nil && starting == nil) else { return [] }
        return calls.filter { holder in
            !holder.confirmed && (holder.releasedAt == nil || holder.seen) && follows(holder, settings)
                && (holder.app == nil || call.map { holder.since >= $0.since } ?? true) // an older call waits for the newer one's end
                && !(ending && settings.callMode(for: holder.source.kind) == .off)
                && !calls.contains { $0.confirmed && $0.source.isSameCall(as: holder.source) }
        }.sorted { a, b in
            if (a.app == nil) != (b.app == nil) { return a.app != nil }
            return a.app == nil ? a.since < b.since : a.since > b.since
        }
    }

    /// Each waiting holder's next step: the microphone for 3 s unbroken, then for a checked one its looks, one at a time.
    /// The first that counts is the call now, and the one before stays as answered.
    private mutating func follow(_ now: Date, _ settings: Settings) -> [Effect] {
        var effects: [Effect] = []
        for holder in waiting(settings) {
            guard let i = index(holder.pid) else { continue }
            switch holder.phase {
            case .pending where now.timeIntervalSince(holder.since) >= Self.hold: break
            case .checking(let next?) where now >= next: break
            default: continue
            }
            if holder.app == nil {
                guard !calls.contains(where: { $0.phase == .checking(next: nil) }) else { continue }
                calls[i].phase = .checking(next: nil)
                effects.append(.lookFor(holder.source.kind, browser: holder.source.browser))
            } else {
                effects += hide()
                calls.append(calls.remove(at: i))
                front = holder.pid
                return effects + offer(now, settings)
            }
        }
        return effects
    }

    /// The call's panel goes with no answer.
    private mutating func hide() -> [Effect] {
        guard let app = call?.app else { return [] }
        defer { call?.phase = .quiet }
        if case .offered = call?.phase { return [.record(.hidden, app: app)] }
        return []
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
        var effects = letGo(now, settings) // the event may have ended the transcript an app set to Off was followed for
        let time = panelTime(now)
        // Before a newer call can take its place: an automatic start that is due isn't lost to it.
        if let current = call, let app = current.app {
            switch current.phase {
            case .naming(let since) where now.timeIntervalSince(since) >= Self.namingWait:
                decide(now, settings)
            case .offered(let since, let auto):
                let elapsed = time.timeIntervalSince(since)
                if auto, elapsed >= Double(settings.callAutoStartSeconds) {
                    effects.append(start(app, .startedAutomatically, settings))
                } else if !auto, settings.callOfferSeconds > 0, elapsed >= Double(settings.callOfferSeconds) {
                    effects += hide()
                }
            default:
                break
            }
        }
        effects += follow(now, settings)
        if call == nil, let back = calls.last(where: \.confirmed) {
            front = back.pid
            // Its name may not have been found before its place was taken.
            if session == nil, back.title == nil { effects.append(.lookForName) }
        }
        // While a new holder may still turn out to be a call, the stop countdown waits.
        if session?.endingSince != nil, waiting(settings).contains(where: { !$0.unseen }) { session?.end = .counting(since: time) }
        // A look under way may see that the call goes on.
        if let since = session?.endingSince, time.timeIntervalSince(since) >= Double(settings.callAutoStopSeconds),
           !calls.contains(where: { $0.phase == .checking(next: nil) }) {
            effects.append(.stop)
            session?.end = .stopping
        }
        if let until = ready?.until, time >= until { ready = nil }
        return effects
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
