import Foundation
import Testing
@testable import ShepitCore

struct BrowsersTests {
    @Test func theBrowsersThatAreOn() {
        let supported = Set(Browser.supported.map(\.bundleID))
        #expect(supported.count == 9)
        func on(_ file: [String: Any]) -> Set<String>? { validateSettings(file).0?.browsersOn }
        #expect(on([:]) == supported && on(["callBrowsers": [String: Bool]()]) == supported)
        #expect(on(["callBrowsers": ["com.apple.Safari": false, "com.google.Chrome.beta": true, "com.example.browser": false]])
            == supported.subtracting(["com.apple.Safari"]).union(["com.google.Chrome.beta"]))
    }

    /// Google Meet's row in Settings (design §8).
    @Test func theTilesAndWhatCanBeAdded() {
        func app(_ id: String, _ name: String) -> Browser { Browser(bundleID: id, name: name) }
        let installed = [app("com.example.notes", "notes"), app("com.apple.Safari", "Safari"), app("com.example.web", "Web"), app("com.example.browser", "Browser"),
                         app("com.google.Chrome", "Chrome (copy)"), app("com.example.web", "Web"), app("com.google.Chrome", "Google Chrome")]
        func shown(_ callBrowsers: [String: Bool]) -> (tiles: [String], others: [String]) {
            var settings = Settings.defaults
            settings.callBrowsers = callBrowsers
            let (tiles, others) = settings.browserTiles(installed: installed)
            return (tiles.map { "\($0.browser.name)\($0.on ? "" : " off")\($0.added ? " added" : "")" }, others.map(\.name))
        }
        // The supported ones in their own order and by their own names; one that isn't installed isn't there.
        #expect(shown([:]) == (["Google Chrome", "Safari"], ["Browser", "notes", "Web"]))
        #expect(shown(["com.google.Chrome": false, "com.example.web": false, "com.example.browser": true, "com.example.gone": true])
            == (["Google Chrome off", "Safari", "Browser added", "Web off added"], ["notes"]))
    }

    @Test func theClosedRowNamesTheBrowsersThatAreOn() {
        func hint(_ on: Set<String>, _ language: String) -> String {
            BrowserTile.hint(Browser.supported.prefix(4).map { BrowserTile(browser: $0, on: on.contains($0.name), added: false) }, locale: Locale(identifier: language))
        }
        #expect(hint(["Google Chrome", "Safari", "Firefox"], "en_US_POSIX") == " · in Google\u{A0}Chrome, Safari, and Firefox")
        #expect(hint(["Google Chrome", "Safari", "Firefox"], "uk") == " · in Google\u{A0}Chrome, Safari і Firefox")
        #expect(hint(["Safari"], "uk") == " · in Safari")
        #expect(hint([], "uk") == " · in no browser")
    }

    /// The holders' paths as on the calls of 2026-12-31.
    @Test func theAppAProgramIsInIsTheOutermost() {
        func helper(_ app: String, _ name: String) -> String {
            "\(app)/Contents/Frameworks/\(name) Framework.framework/Versions/162.0/Helpers/\(name) Helper.app/Contents/MacOS/\(name) Helper"
        }
        for app in ["/Applications/Google Chrome Canary.app", "/Users/olena/Applications/Opera.app", "/private/var/folders/x/AppTranslocation/1F/d/Google Chrome.app"] {
            #expect(Browser.app(ofProgram: helper(app, "Google Chrome")) == app)
        }
        #expect(Browser.app(ofProgram: "/Applications/Firefox.app/Contents/MacOS/firefox") == "/Applications/Firefox.app")
        #expect(Browser.app(ofProgram: "/System/Library/Frameworks/WebKit.framework/Versions/A/XPCServices/com.apple.WebKit.GPU.xpc/Contents/MacOS/com.apple.WebKit.GPU") == nil)
        #expect(Browser.app(ofProgram: "") == nil)
    }

    /// Firefox adds this to a private window's title, and only there; a meeting's name keeps its own dashes.
    @Test func firefoxsPrivateWindow() {
        let firefox = Browser.supported.first { $0.name == "Firefox" }!
        #expect(firefox.page("Meet - Weekly sync — Private Browsing") == "Meet - Weekly sync")
        #expect(firefox.page("Meet - Weekly sync — part 2") == "Meet - Weekly sync — part 2")
        #expect(MeetingTitle.detect([.init(page: firefox.page("Meet - abc-defg-hij — Private Browsing"), of: firefox)]).title == nil)
    }
}
