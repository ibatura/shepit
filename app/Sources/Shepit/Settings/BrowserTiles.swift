import AppKit
import SwiftUI
import ShepitCore

/// Google Meet's browsers: a tile is pressed while its browser counts, grey as the choices beside the app's name.
struct BrowserTiles: View {
    let tiles: [BrowserTile]
    /// What Add browser… lists.
    let others: [Browser]
    let model: SettingsModel

    var body: some View {
        ViewThatFits(in: .horizontal) {
            lines(of: 3)
            lines(of: 2)
        }
        let added = tiles.filter(\.added).map(\.browser.name)
        if !added.isEmpty {
            Text("Shepit wasn't tried with \(added.formatted(.list(type: .and).locale(InterfaceLanguage.shownLocale))).")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    /// Each line is filled to the edge. nil: Add browser…
    private func lines(of count: Int) -> some View {
        let all = tiles.map(Optional.some) + (others.isEmpty ? [] : [nil])
        return VStack(spacing: 6) {
            ForEach(Array(stride(from: 0, to: all.count, by: count)), id: \.self) { start in
                HStack(spacing: 6) {
                    ForEach(all[start..<min(start + count, all.count)], id: \.?.browser.bundleID) { tile in // a press keeps the focus
                        Group { if let tile { browser(tile) } else { add } }
                            .frame(minWidth: 162, maxWidth: .infinity) // "Google Chrome Canary" fits
                    }
                }
            }
        }
    }

    private func browser(_ tile: BrowserTile) -> some View {
        let id = tile.browser.bundleID, name = tile.browser.name
        return Toggle(isOn: Binding(get: { tile.on }, set: { model.setBrowser(id, $0) })) {
            Text(name).padding(.horizontal, tile.added ? 8 : 0) // × is over it
        }
        .toggleStyle(TileStyle())
        .help(name) // a long one is cut off in the narrowest window
        .overlay(alignment: .trailing) {
            if tile.added {
                Button { model.removeBrowser(id) } label: { Image(systemName: "xmark").font(.caption).padding(6).contentShape(.rect) }
                    .buttonStyle(.plain).foregroundStyle(.secondary)
                    .help("Remove \(name)").accessibilityLabel("Remove \(name)")
            }
        }
    }

    private var add: some View {
        Menu {
            ForEach(others, id: \.self) { app in Button(app.name) { model.setBrowser(app.bundleID, true) } }
        } label: {
            Label("Add browser…", systemImage: "plus").tile()
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(.primary.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [3])))
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
    }
}

private struct TileStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            configuration.label.tile()
                // The card hides a separator's edge and pales secondary text: a tile that is off would look disabled.
                .foregroundStyle(.primary.opacity(configuration.isOn ? 1 : 0.65))
                .background(.quaternary.opacity(configuration.isOn ? 1 : 0), in: .rect(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(.primary.opacity(0.22)))
        }
        .buttonStyle(.plain) // macOS tells VoiceOver the toggle by itself; with a representation of ours its press did nothing
    }
}

private extension View {
    func tile() -> some View { lineLimit(1).padding(.horizontal, 10).padding(.vertical, 5).frame(maxWidth: .infinity).contentShape(.rect) }
}

/// The installed ones of the supported browsers and of `added`; `others`: also every app that opens web pages, by macOS's
/// own list. The apps are read off the main thread, and the others' only for the open row: one can be on a disk that is slow
/// to answer, or in a folder macOS asks about.
enum InstalledBrowsers {
    @MainActor static func read(added: [String], others: Bool) async -> [Browser] {
        let workspace = NSWorkspace.shared
        let apps = (Browser.supported.map(\.bundleID) + added).compactMap { workspace.urlForApplication(withBundleIdentifier: $0) }
            + (others ? workspace.urlsForApplications(toOpen: URL(string: "https://")!) : [])
        return await Task.detached {
            apps.compactMap { url in
                guard let app = Bundle(url: url), let id = app.bundleIdentifier else { return nil }
                let name = ["CFBundleDisplayName", "CFBundleName"].lazy.compactMap { app.object(forInfoDictionaryKey: $0) as? String }.first { !$0.isEmpty }
                return Browser(bundleID: id, name: name ?? url.deletingPathExtension().lastPathComponent)
            }
        }.value
    }
}

extension SettingsModel {
    /// Whether a browser's Google Meet calls count. A supported one is in the file only while it is off.
    func setBrowser(_ id: String, _ on: Bool) {
        let supported = Browser.supported.contains { $0.bundleID == id }
        editBrowsers { $0[id] = on && supported ? nil : on }
    }

    /// An added one, off the list.
    func removeBrowser(_ id: String) { editBrowsers { $0[id] = nil } }

    private func editBrowsers(_ change: (inout [String: Bool]) -> Void) {
        var browsers = settings.callBrowsers
        change(&browsers)
        if browsers.isEmpty { remove("callBrowsers") } else { set("callBrowsers", browsers) }
    }
}
