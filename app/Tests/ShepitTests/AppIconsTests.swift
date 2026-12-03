import Testing
@testable import Shepit

// Dictations look design §4: a dictation with no app, or one whose app is no longer on this Mac, gets the placeholder.
@MainActor
struct AppIconsTests {
    @Test func anAppOnThisMacHasItsIconAndNoneOrAGoneOneHaveNone() {
        #expect(AppIcons.icon(for: "com.apple.finder") != nil)
        #expect(AppIcons.icon(for: nil) == nil)
        #expect(AppIcons.icon(for: "com.example.gone") == nil)
    }
}
