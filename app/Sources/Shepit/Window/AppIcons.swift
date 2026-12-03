import AppKit

/// An app's icon by bundle id, for the Dictations section's rows (Dictations look design §4). Kept in memory, "not on this
/// Mac" too, so a row drawn again doesn't ask LaunchServices again.
@MainActor
enum AppIcons {
    private static var icons: [String: NSImage?] = [:]

    /// Nil for no app, or an app that isn't on this Mac.
    static func icon(for bundleID: String?) -> NSImage? {
        guard let bundleID else { return nil }
        if let known = icons[bundleID] { return known }
        let icon = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID).map { NSWorkspace.shared.icon(forFile: $0.path) }
        icons[bundleID] = icon
        return icon
    }
}
