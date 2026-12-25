import Foundation

/// Preferences of a test's own, in a temporary folder that macOS empties. A suite named by anything but a path leaves a
/// file in `~/Library/Preferences` for good, even once it is emptied (8,508 of them by 2026-12-18).
func testDefaults() -> UserDefaults {
    let folder = FileManager.default.temporaryDirectory.appending(path: "shepit-test-defaults", directoryHint: .isDirectory)
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return UserDefaults(suiteName: folder.appending(path: UUID().uuidString).path)! // nil only for the app's own or the global domain
}
