import AppKit
import os
import ShepitCore

/// Meeting apps seen through Accessibility (which Shepit already has for pasting): window and tab titles of
/// Teams, Zoom, Slack and browsers, and the call's mute button (spec §5.4 "Meeting name"; Task 11).
///
/// Teams, Slack, Chrome and other Chromium/Electron apps build their accessibility tree only once an assistive app
/// asks, and a moment later: a lookup right at Start saw an empty call window (2026-11-04). So Shepit asks them
/// to keep it built (AXManualAccessibility) at launch, when one of them starts, and at Start.
enum MeetingApps {
    /// What one look found. AXUIElement is a CF reference, usable from any thread.
    struct Scan: @unchecked Sendable {
        var windows: [MeetingTitle.Window] = []
        var mute: MuteButton?
        var visited = 0
        /// The name on a Meet call page ("16:29 | Weekly sync"); nil for a quick meeting.
        var meetName: String?

        /// The meeting app and name: window titles first, then the Meet page.
        var detected: (title: String?, app: CallApp?) {
            let found = MeetingTitle.detect(windows)
            return found.app == .meet && found.title == nil ? (meetName, .meet) : found
        }
    }

    /// Apps whose shown name differs from the one `MeetingTitle` uses: Zoom's bundle is "zoom.us" but
    /// macOS names the running app "Zoom", so Zoom was never looked at (2026-11-06).
    static let byBundle = ["us.zoom.xos": MeetingTitle.zoom]
    /// Call apps a name alone doesn't prove: another app that calls itself "Slack…" gets no tree built and no windows
    /// read (end-of-branch security review, 2026-12-18).
    static let bundles = [MeetingTitle.slack: CallSource.slackBundle]

    /// `Settings.browsersOn`, as `AppHost` last read them; none before that. Any other browser's windows are left alone.
    static let browsersOn = OSAllocatedUnfairLock(initialState: Set<String>())

    /// The name a call app's windows go by; nil for Meet, whose calls are in browsers.
    private static func name(of app: CallApp) -> String? {
        switch app {
        case .teams: "Microsoft Teams"
        case .zoom: MeetingTitle.zoom
        case .meet: nil
        case .slack: MeetingTitle.slack
        }
    }

    /// The running meeting apps and browsers, or only those of `only`; `browser`: only the one with that bundle ID.
    private static func apps(only: CallApp? = nil, browser wanted: String? = nil) -> [(app: NSRunningApplication, name: String, browser: Browser?)] {
        let names = CallApp.allCases.filter { only == nil || $0 == only }.compactMap(name(of:)), browsers = browsersOn.withLock { $0 }
        return NSWorkspace.shared.runningApplications.compactMap { app in
            // Regular apps only: helper processes ("Google Chrome Helper (Renderer)", dozens of them) have no
            // windows and each one could hold the lookup for the whole AX timeout — that made Start take 6–8 s.
            guard app.activationPolicy == .regular else { return nil }
            // Before the browsers: a call app put among them by hand is still that app.
            if let name = app.bundleIdentifier.flatMap({ byBundle[$0] }) ?? app.localizedName,
               let match = names.first(where: { name.hasPrefix($0) }),
               bundles[match].map({ app.bundleIdentifier?.hasPrefix($0) == true }) ?? true { return (app, name, nil) }
            guard let id = app.bundleIdentifier, browsers.contains(id), (only ?? .meet) == .meet, (wanted ?? id) == id else { return nil }
            let browser = Browser.supported.first { $0.bundleID == id } ?? Browser(bundleID: id, name: app.localizedName ?? id)
            return (app, browser.name, browser)
        }
    }

    static var safariRuns: Bool { !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Safari").isEmpty }

    /// Asks Chromium and Electron apps to build their accessibility tree.
    static func keepAccessibilityBuilt() {
        for (app, _, _) in apps() {
            let element = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(element, 0.3)
            AXUIElementSetAttributeValue(element, "AXManualAccessibility" as CFString, kCFBooleanTrue)
        }
    }

    /// Whether a checked holder's call is in its app's windows: a Meet tab by the titles of browser windows and tabs,
    /// Slack's huddle by its window's mute button (Slack calls design §4.2), a Teams call after one left before joining by
    /// either.
    static func sees(_ app: CallApp, browser: String? = nil) -> Bool {
        MeetingTitle.detect(scan(limit: 2, depth: app == .meet ? .titles : .mute, only: app, browser: browser).windows).app == app
    }

    /// How far a look goes: window and tab titles only; also the call's mute button; also the name on a Meet page.
    enum Depth { case titles, mute, name }

    /// Titles of windows and browser tabs, and the mute button of a call (Teams, Zoom, Slack, or a Meet tab), within
    /// `limit`. `only`: the windows of that call app alone, so another app's windows don't use up the time (Slack calls
    /// design §4.2); nil when the app isn't known, as at Start by hand. `browser`: of the browsers only that one, by its
    /// bundle ID. The page of a window showing Meet, and the call's controls, have a second each of their own beside
    /// `limit`: the tabs of many windows took it all, and a button not found reads as "not muted".
    static func scan(limit: TimeInterval, depth: Depth = .name, only: CallApp? = nil, browser: String? = nil) -> Scan {
        let deadline = Date().addingTimeInterval(limit)
        var scan = Scan()
        /// Where a call's controls are looked for, and the window each is in.
        var callRoots: [(element: AXUIElement, window: Int)] = [], windows: [Int: (element: AXUIElement, browser: Browser?)] = [:]
        for (app, name, browser) in apps(only: only, browser: browser) {
            let element = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(element, 0.3)
            var value: CFTypeRef?
            guard AXUIElementCopyAttributeValue(element, kAXWindowsAttribute as CFString, &value) == .success,
                  let list = value as? [AXUIElement] else {
                continue
            }
            for window in list {
                AXUIElementSetMessagingTimeout(window, 0.3)
                let title = string(window, kAXTitleAttribute)
                guard !title.isEmpty else { continue }
                let index = scan.windows.count
                windows[index] = (window, browser)
                if let browser {
                    let shown = MeetingTitle.Window(page: browser.page(title), of: browser), showsMeet = MeetingTitle.detect([shown]).app == .meet
                    scan.windows.append(shown)
                    guard showsMeet || depth != .mute else { continue } // the tabs don't matter to the mute button
                    let found = tabs(window, until: showsMeet ? Date().addingTimeInterval(1) : deadline, findsPage: showsMeet)
                    scan.windows += found.titles.filter { $0 != shown.title }.map { MeetingTitle.Window(page: $0, of: browser) }
                    // Only a window showing Meet has the call controls in its tree (background tabs don't), and only its page
                    // has Meet's: Safari's toolbar has a "Mute microphone" of its own (2026-12-31).
                    if showsMeet { callRoots += found.pages.map { ($0, index) } }
                } else {
                    scan.windows.append(MeetingTitle.Window(app: name, title: title))
                    callRoots.append((window, index))
                }
            }
            // Zoom hides its toolbar while the pointer is away, but its Meeting menu always has
            // "Mute Audio" / "Unmute Audio" (2026-11-06: no mute button among 1421 elements).
            if name == MeetingTitle.zoom, let index = scan.windows.lastIndex(where: { $0.app == name }) {
                var bar: CFTypeRef?
                if AXUIElementCopyAttributeValue(element, kAXMenuBarAttribute as CFString, &bar) == .success, let bar {
                    AXUIElementSetMessagingTimeout(bar as! AXUIElement, 0.3)
                    callRoots.append((bar as! AXUIElement, index))
                }
            }
        }
        if depth == .titles { return scan }
        // One breadth-first walk over all call windows together: a chat window walked first must not use up the time.
        // A Meet page is walked on past its mute button, for the meeting name in its bottom bar.
        var queue = callRoots
        let controlsDeadline = max(deadline, Date().addingTimeInterval(1))
        let meetWindows = depth == .name ? Set(callRoots.map(\.window).filter { scan.windows[$0].browser }) : []
        while !queue.isEmpty, scan.visited < 20_000, Date() < controlsDeadline {
            let (element, window) = queue.removeFirst()
            scan.visited += 1
            let role = string(element, kAXRoleAttribute)
            if meetWindows.contains(window), scan.meetName == nil, role == kAXStaticTextRole {
                let text = [string(element, kAXValueAttribute), string(element, kAXTitleAttribute)].first { !$0.isEmpty } ?? ""
                if MeetingTitle.isClock(text) {
                    scan.meetName = barTexts(around: element).flatMap(MeetingTitle.meetPageName)
                }
            }
            if scan.mute == nil, MeetingTitle.isMuteControl(role: role, app: scan.windows[window].app), MuteButton.label(element) != nil {
                scan.mute = MuteButton(element: element, window: windows[window]?.element ?? element, browser: windows[window]?.browser)
                scan.windows[window].inCall = true
            }
            if scan.mute != nil, meetWindows.isEmpty || scan.meetName != nil { break }
            queue += children(element).map { ($0, window) }
        }
        return scan
    }

    /// Texts in order around a Meet clock: its parent's subtree, or the grandparent's when the parent holds
    /// only the clock.
    private static func barTexts(around clock: AXUIElement) -> [String]? {
        var node = clock
        for _ in 0..<3 {
            guard let up = parent(node) else { return nil }
            node = up
            let texts = textsInOrder(node, depth: 4)
            if texts.count >= 2 { return texts }
        }
        return nil
    }

    private static func textsInOrder(_ element: AXUIElement, depth: Int) -> [String] {
        var texts: [String] = []
        if string(element, kAXRoleAttribute) == kAXStaticTextRole {
            let text = [string(element, kAXValueAttribute), string(element, kAXTitleAttribute)].first { !$0.isEmpty } ?? ""
            if !text.isEmpty { texts.append(text) }
        }
        if depth > 0 { for child in children(element) { texts += textsInOrder(child, depth: depth - 1) } }
        return texts
    }

    private static func parent(_ element: AXUIElement) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXParentAttribute as CFString, &value) == .success, let value,
              CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        AXUIElementSetMessagingTimeout(value as! AXUIElement, 0.3)
        return (value as! AXUIElement)
    }

    /// The titles of a browser window's tabs, and its pages, which the walk doesn't go into. A tab is a tab button wherever
    /// it is (Safari's at depth 2, Opera's at 15, or 17 in a tab island: 2026-12-31), or a tab group's child. `all`: the
    /// whole window was read, and the browser wasn't too busy to answer. `findsPage`: goes on until a page is found, as a
    /// sidebar's rows can come before it.
    static func tabs(_ window: AXUIElement, until deadline: Date, findsPage: Bool = false) -> (titles: [String], pages: [AXUIElement], all: Bool) {
        var queue = [(element: window, group: false)], titles: [String] = [], pages: [AXUIElement] = [], visited = 0, answered = true
        func read(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
            var value: CFTypeRef?
            if AXUIElementCopyAttributeValue(element, name as CFString, &value) == .cannotComplete { answered = false }
            return value
        }
        while !queue.isEmpty, visited < 600 || (findsPage && pages.isEmpty), Date() < deadline {
            let (element, group) = queue.removeFirst()
            visited += 1
            for child in read(element, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
                guard Date() < deadline else { return (titles, pages, false) }
                AXUIElementSetMessagingTimeout(child, 0.3)
                let tab = read(child, kAXSubroleAttribute) as? String == "AXTabButton"
                if tab || group {
                    if let title = read(child, kAXTitleAttribute) as? String, !title.isEmpty { titles.append(title) }
                }
                guard !tab else { continue }
                let role = read(child, kAXRoleAttribute) as? String
                if role == "AXWebArea" { pages.append(child) } else { queue.append((child, role == kAXTabGroupRole)) }
            }
        }
        return (titles, pages, answered && queue.isEmpty)
    }

    /// Each is given 0.3 s to answer: that holds for one element alone, and macOS's own is 6 s.
    static func children(_ element: AXUIElement) -> [AXUIElement] {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &value) == .success else { return [] }
        let children = value as? [AXUIElement] ?? []
        for child in children { AXUIElementSetMessagingTimeout(child, 0.3) }
        return children
    }

    static func string(_ element: AXUIElement, _ name: String) -> String {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return "" }
        return value as? String ?? ""
    }
}

/// A call's mute control (Teams, Zoom, Meet, Slack).
final class MuteButton: MuteControl, @unchecked Sendable {
    let element: AXUIElement
    let window: AXUIElement
    let browser: Browser?
    init(element: AXUIElement, window: AXUIElement, browser: Browser?) {
        self.element = element
        self.window = window
        self.browser = browser
    }

    /// The label that reads as a mute control, from its title or description.
    static func label(_ element: AXUIElement) -> String? {
        for name in [kAXTitleAttribute, kAXDescriptionAttribute] {
            let text = MeetingApps.string(element, name)
            if MeetingTitle.micMuted(byLabel: text) != nil { return text }
        }
        return nil
    }

    /// Its browser was switched off: nothing of it is read, as if its window had closed.
    private var off: Bool { browser.map { browser in !MeetingApps.browsersOn.withLock { $0.contains(browser.bundleID) } } ?? false }

    var muted: Bool? { off ? nil : Self.label(element).flatMap { MeetingTitle.micMuted(byLabel: $0) } }

    var windowTitle: String { off ? "" : MeetingApps.string(window, kAXTitleAttribute) }

    var windowClosed: Bool {
        if off { return true }
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &value) == .invalidUIElement
    }

    var tabs: [String]? {
        if off { return nil }
        let found = MeetingApps.tabs(window, until: Date().addingTimeInterval(1))
        return found.all ? found.titles : nil
    }
}

/// Runs `MuteFollow` twice a second, off the main queue, as a look walks the windows for up to 2 s. Its events come on the
/// main queue.
final class MuteWatch: @unchecked Sendable {
    private let queue = DispatchQueue(label: "dev.shepit.mutewatch")
    private let timer: DispatchSourceTimer
    private let onEvent: @MainActor (MuteEvent) -> Void
    /// Both on the queue only.
    private var follow: MuteFollow<MuteButton>!
    private var browser: String?

    /// `app`: the call's app, whose windows alone are looked at; nil walks every meeting app. `browser`: of the browsers, the
    /// call's alone.
    init(_ found: MuteButton?, app: CallApp?, browser: String?, onEvent: @escaping @MainActor (MuteEvent) -> Void) {
        timer = DispatchSource.makeTimerSource(queue: queue)
        self.browser = browser
        self.onEvent = onEvent
        follow = MuteFollow(found, app: app) { [unowned self] app in // called only in a step, below
            let scan = MeetingApps.scan(limit: 2, depth: .mute, only: app, browser: self.browser)
            return (scan.mute, scan.windows)
        }
        timer.schedule(deadline: .now(), repeating: 0.5)
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            tell(follow.step())
        }
        timer.resume()
    }

    private func tell(_ events: [MuteEvent]) {
        guard !events.isEmpty else { return }
        DispatchQueue.main.async { MainActor.assumeIsolated { events.forEach(self.onEvent) } }
    }

    /// The browser of the call as it is now.
    func look(in browser: String) { queue.async { self.browser = browser } }

    func callEnded() { queue.async { self.tell(self.follow.callEnded()) } }

    func cancel() { timer.cancel() }
}
