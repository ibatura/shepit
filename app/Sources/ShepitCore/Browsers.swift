import Foundation

/// A browser whose Google Meet calls Shepit sees (Meet in other browsers design §5).
public struct Browser: Hashable, Sendable {
    /// Its app's.
    public let bundleID: String
    /// As Settings shows it, and as its windows' titles end.
    public let name: String
    /// Whether its windows' titles name it after the page: Safari's, Firefox's and Opera's don't (calls of 2026-12-31).
    let inTitles: Bool

    public init(bundleID: String, name: String, inTitles: Bool = true) {
        self.bundleID = bundleID
        self.name = name
        self.inTitles = inTitles
    }

    /// Shepit was tried with these, or with the ones they are built on.
    public static let supported = [
        Browser(bundleID: "com.google.Chrome", name: "Google Chrome"),
        Browser(bundleID: "com.google.Chrome.canary", name: "Google Chrome Canary"),
        Browser(bundleID: "com.apple.Safari", name: "Safari", inTitles: false),
        Browser(bundleID: "org.mozilla.firefox", name: "Firefox", inTitles: false),
        Browser(bundleID: "com.operasoftware.Opera", name: "Opera", inTitles: false),
        Browser(bundleID: "com.microsoft.edgemac", name: "Microsoft Edge"),
        Browser(bundleID: "com.brave.Browser", name: "Brave Browser"),
        Browser(bundleID: "company.thebrowser.Browser", name: "Arc"),
        Browser(bundleID: "org.chromium.Chromium", name: "Chromium"),
    ]

    /// The page's title in a window's: "Weekly sync - Google Chrome - Work" → "Weekly sync". What the browser adds is its
    /// last mention, at the end or before the profile or "(Incognito)": a page's title can have the name in it too.
    public func page(_ windowTitle: String) -> String {
        guard inTitles else { return windowTitle }
        let added = [" - ", " – ", " — "].compactMap { windowTitle.range(of: $0 + name, options: .backwards) }
            .filter { windowTitle[$0.upperBound...].wholeMatch(of: /\s*|\s+[-–—(].*/) != nil }
            .max { $0.lowerBound < $1.lowerBound }
        return added.map { String(windowTitle[..<$0.lowerBound]) } ?? windowTitle
    }

    /// The app a program is in, by its path: the outermost, as a browser's helpers are apps inside it.
    public static func app(ofProgram path: String) -> String? {
        let folders = path.components(separatedBy: "/")
        return folders.firstIndex { $0.hasSuffix(".app") }.map { folders[...$0].joined(separator: "/") }
    }
}

extension Settings {
    /// The bundle IDs of the browsers whose Google Meet calls count; no other's windows are read.
    public var browsersOn: Set<String> {
        Set(Browser.supported.map(\.bundleID)).union(callBrowsers.keys).filter { callBrowsers[$0] != false }
    }

    /// Whether a holder of the microphone can be a call at all: any app can hold it, and only some are browsers.
    public func canBeCall(_ source: CallSource) -> Bool { source.browser.map(browsersOn.contains) ?? true }
}
