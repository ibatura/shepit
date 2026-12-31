import Testing
@testable import ShepitCore

struct BrowsersTests {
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
