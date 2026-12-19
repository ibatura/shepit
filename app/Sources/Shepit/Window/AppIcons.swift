import AppKit

/// The icons of the apps dictations went to (Dictations look design §4), looked up once each. An icon stays for as long as
/// Shepit runs; a miss only until the section is read again, as the app may have been installed (known bugs design §8).
@MainActor
enum AppIcons {
    private static var icons: [String: NSImage?] = [:]

    /// Nil for no app, or an app that isn't on this Mac. `find` is the tests'.
    static func icon(for bundleID: String?, find: (String) -> URL? = { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }) -> NSImage? {
        guard let bundleID else { return nil }
        if let known = icons[bundleID] { return known }
        let icon = find(bundleID).map { NSWorkspace.shared.icon(forFile: $0.path) }
        icons[bundleID] = icon
        return icon
    }

    static func forgetMissing() {
        icons = icons.filter { $0.value != nil }
    }
}
