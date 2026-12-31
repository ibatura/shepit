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
}
