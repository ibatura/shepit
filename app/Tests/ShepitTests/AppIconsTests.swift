import Foundation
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

    /// Known bugs design §8: an app installed later gets its icon at the next drawing, not at the next launch.
    @Test func anAppInstalledLaterIsFound() {
        let app = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")
        #expect(AppIcons.icon(for: "com.example.later", find: { _ in nil }) == nil)
        #expect(AppIcons.icon(for: "com.example.later", find: { _ in app }) != nil)
        #expect(AppIcons.icon(for: "com.example.later", find: { _ in nil }) != nil) // found once
    }
}
