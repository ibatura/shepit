import SwiftUI

/// The icon of the app a dictation went to (Dictations look design §4), in Dictations and on Home: a grey square with a
/// microphone for no app, or one that isn't on this Mac.
struct AppIcon: View {
    let bundleID: String?

    var body: some View {
        Group {
            if let icon = AppIcons.icon(for: bundleID) {
                Image(nsImage: icon).resizable()
            } else {
                RoundedRectangle(cornerRadius: 5).fill(.quaternary)
                    .overlay { Image(systemName: "mic").font(.system(size: 11)).foregroundStyle(.secondary) }
            }
        }
        .frame(width: 20, height: 20)
        .accessibilityHidden(true) // the line under the text names the app
    }
}

/// An icon is looked up once and kept while Shepit runs. An app that isn't on this Mac is asked for each time, which takes
/// 0.02 ms, as it may be installed meanwhile (known bugs design §8).
@MainActor
enum AppIcons {
    private static var icons: [String: NSImage] = [:]

    /// Nil for no app, or an app that isn't on this Mac. `find` is the tests'.
    static func icon(for bundleID: String?, find: (String) -> URL? = { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }) -> NSImage? {
        guard let bundleID else { return nil }
        if let known = icons[bundleID] { return known }
        let icon = find(bundleID).map { NSWorkspace.shared.icon(forFile: $0.path) }
        icons[bundleID] = icon
        return icon
    }
}
