import Foundation

/// Reads `urls` off the main thread before a change reads and writes them on it, in its transaction: a note in iCloud
/// Drive that macOS has offloaded is downloaded when read (meeting page design §9).
func warm(_ urls: [URL]) async {
    await Task.detached { for url in urls { _ = try? Data(contentsOf: url) } }.value
}
