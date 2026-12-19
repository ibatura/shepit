import Foundation
import ShepitCore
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

    /// Known bugs design §8: an app installed later gets its icon once the section is read again, not at the next launch.
    @Test func anAppInstalledLaterIsFoundOnceTheSectionIsReadAgain() throws {
        let app = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")
        #expect(AppIcons.icon(for: "com.example.later", find: { _ in nil }) == nil)
        #expect(AppIcons.icon(for: "com.example.later", find: { _ in app }) == nil) // not asked for at each drawing
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString) // none: nothing is read
        DictationsModel(store: DictationStore(file: folder.appending(path: "d.sqlite")), defaults: testDefaults()).reload()
        #expect(AppIcons.icon(for: "com.example.later", find: { _ in app }) != nil)
        #expect(AppIcons.icon(for: "com.example.later", find: { _ in nil }) != nil)
    }
}
