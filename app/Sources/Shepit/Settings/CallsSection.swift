import AppKit
import SwiftUI
import ShepitCore

/// The Calls part of Settings → Meetings (settings review design §7.3): Auto, Offer or Off per app, rules by meeting
/// name, and the delays. With Language for each meeting on, apps and rules have a language too (meeting languages spec §5).
struct CallsSection: View {
    let model: SettingsModel
    /// Counts the times a rule here got another place.
    @State private var moves = 0

    var body: some View {
        let settings = model.settings
        let languages = settings.languageForEachMeeting
        Section {
            ForEach(CallApp.allCases, id: \.self) { AppRow(app: $0, model: model) }
        } header: {
            Text("Calls")
        } footer: {
            CallsAccessibilityNote(settings: settings)
        }
        Section {
            let rules = settings.callRules
            ForEach(Array(rules.enumerated()), id: \.offset) { index, rule in
                RuleRow(rule: rule, drafts: model.drafts, keep: SettingsModel.ruleDraftKey(index, rule), ignored: settings.callMode(for: rule.app) == .off,
                        languages: languages, first: index == 0, last: index == rules.count - 1) { changed in
                    model.editCallRules { rules in
                        guard rules.indices.contains(index) else { return }
                        if let changed { rules[index] = (changed, nil) } else { rules.remove(at: index) }
                    }
                    if changed == nil { moves += 1 }
                } move: { by in
                    model.editCallRules { rules in
                        guard rules.indices.contains(index), rules.indices.contains(index + by) else { return }
                        rules.swapAt(index, index + by)
                    }
                    moves += 1
                }
                // A row is kept by its place, and its field reads the draft only when it appears: another rule in the place
                // needs a new row, an equal one too (`moves`). Any other change leaves the other rows, and the cursor in them.
                .id([AnyHashable(rule), AnyHashable(moves)])
            }
            Button {
                let app = CallApp.allCases.first { settings.callMode(for: $0) != .off } ?? .teams
                model.editCallRules { $0.append((CallRule(app: app, match: .contains, text: "", then: .off), nil)) }
            } label: {
                Label("Add rule", systemImage: "plus")
            }
            .buttonStyle(.borderless)
        } header: {
            Text("Rules by meeting name")
        } footer: {
            let footer = Text("The first rule that matches the call's name decides; a call that matches none gets its app's choice. The arrows move a rule up or down.")
            if languages {
                VStack(alignment: .leading) {
                    footer
                    Text("A rule's language, if it has one, wins over its app's.")
                }
                .font(.caption).foregroundStyle(.secondary)
            } else {
                footer.font(.caption).foregroundStyle(.secondary)
            }
        }
        Section("Delays") {
            NumberMenu(title: "Auto: start after", values: [3, 5, 10, 15, 30, 60],
                       selection: model.binding("callAutoStartSeconds", \.callAutoStartSeconds), text: StatusText.seconds)
            Hinted(hint: "Never keeps it until you press a button") {
                NumberMenu(title: "Offer: hide the panel after", values: [0, 10, 15, 30, 60, 120],
                           selection: model.binding("callOfferSeconds", \.callOfferSeconds)) { $0 == 0 ? String(localized: "Never") : StatusText.seconds($0) }
            }
            Hinted(hint: "A transcript of a call stops by itself unless you press Keep recording") {
                NumberMenu(title: "When the call ends, stop after", values: [5, 10, 15, 30, 60, 120],
                           selection: model.binding("callAutoStopSeconds", \.callAutoStopSeconds), text: StatusText.seconds)
            }
        }
    }
}

/// Without Accessibility the calls of some apps are never found.
struct CallsAccessibilityNote: View {
    let settings: ShepitCore.Settings

    var body: some View {
        // Meet's tab and Slack's huddle window are what make their microphone a call (Slack calls design §4).
        let seen = [CallApp.meet, .slack].filter { settings.callMode(for: $0) != .off }
        if !seen.isEmpty, !AXIsProcessTrusted() {
            // "Google Meet and Slack", the "and" in the interface's language.
            let apps = seen.map(\.title).formatted(.list(type: .and).locale(InterfaceLanguage.shownLocale))
            Text("⚠ \(apps) calls are found by their windows: turn on Shepit in System Settings → Privacy & Security → Accessibility.")
                .font(.caption).foregroundStyle(.orange)
        }
    }
}

/// An app: Auto, Offer or Off, and its language when `languageForEachMeeting` is on. Google Meet's opens to its browsers.
private struct AppRow: View {
    let app: CallApp
    let model: SettingsModel
    @State private var open = false
    /// nil until read, and for an app that is no Meet.
    @State private var installed: [Browser]?

    var body: some View {
        let settings = model.settings
        let mode = settings.callMode(for: app)
        let browsers = installed.map(settings.browserTiles(installed:))
        VStack(alignment: .leading, spacing: 8) {
            row(settings, mode, browsers: open || mode == .off ? "" : browsers.map { BrowserTile.hint($0.tiles) } ?? "")
            if open, let browsers { BrowserTiles(tiles: browsers.tiles, others: browsers.others, model: model) }
        }
        .task(id: open) {
            guard app == .meet, open || installed == nil else { return }
            installed = await InstalledBrowsers.read(added: Array(settings.callBrowsers.keys), others: open)
        }
    }

    private func row(_ settings: ShepitCore.Settings, _ mode: CallMode, browsers: String) -> some View {
        Hinted(verbatim: mode.about(autoStartSeconds: settings.callAutoStartSeconds) + browsers) {
            LabeledContent { // on the right, as every other control
                if settings.languageForEachMeeting {
                    // Below the choice where one line has no room: in Ukrainian, Auto was cut off in a narrow window.
                    ViewThatFits(in: .horizontal) {
                        HStack { modes(mode); language }
                        VStack(alignment: .trailing) { modes(mode); language }
                    }
                } else {
                    modes(mode)
                }
            } label: {
                if app == .meet { opener } else { Text(app.title) }
            }
        }
    }

    private var opener: some View {
        Button { open.toggle() } label: {
            HStack(spacing: 4) {
                Text(app.title)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary).rotationEffect(.degrees(open ? 90 : 0))
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help("Browsers")
        .accessibilityValue(open ? Text("Open") : Text("Closed"))
    }

    private func modes(_ mode: CallMode) -> some View {
        Picker(app.title, selection: Binding(get: { mode }, set: { model.setCallMode(app, $0) })) {
            ForEach(CallMode.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
    }

    private var language: some View {
        LanguageMenu(none: "Main language", language: Binding(get: { model.settings.callLanguages[app] }, set: { model.setCallLanguage(app, $0) }))
    }
}

/// Google Meet's browsers: a tile is pressed while its browser counts, grey as the choices beside the app's name.
private struct BrowserTiles: View {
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
private enum InstalledBrowsers {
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

/// An app's or a rule's language menu; `none` names the choice of having none of its own.
private struct LanguageMenu: View {
    let none: LocalizedStringResource
    let language: Binding<String?>

    var body: some View {
        ChoicePicker(title: "Language", choices: [("", String(localized: none))] + ShepitCore.Settings.languages,
                     selection: Binding(get: { language.wrappedValue ?? "" }, set: { language.wrappedValue = $0.isEmpty ? nil : $0 }))
            .labelsHidden()
            .fixedSize()
    }
}

/// A rule: the text (saved with Save or Enter), and under it app, contains or is, the choice, and the arrows that move it.
private struct RuleRow: View {
    let rule: CallRule
    let drafts: SettingDrafts
    /// Where its text's draft is kept, typed and not saved.
    let keep: String
    /// Its app is set to Off.
    let ignored: Bool
    /// Language for each meeting is on: the rule's language menu shows.
    let languages: Bool
    let first: Bool
    let last: Bool
    /// nil: remove the rule.
    let change: (CallRule?) -> Void
    /// -1 up, 1 down.
    let move: (Int) -> Void

    var body: some View {
        // The name has a line of its own, and the choices break in two where one line has no room (the author, 2026-12-26):
        // beside them it had no width left, and a rule could be saved with no name unnoticed.
        let row = VStack(alignment: .leading) {
            SettingField(saved: rule.text, drafts: drafts, keep: keep, prompt: String(localized: "Meeting name")) {
                var changed = rule
                changed.text = $0
                change(changed)
            }
            ViewThatFits(in: .horizontal) {
                HStack {
                    matched
                    outcome
                    Spacer(minLength: 0)
                    buttons
                }
                VStack(alignment: .leading) {
                    HStack {
                        matched
                        Spacer(minLength: 0)
                        buttons
                    }
                    HStack { outcome }
                }
            }
        }
        if ignored {
            Hinted(hint: "Ignored: \(rule.app.title) is Off") { row.opacity(0.55) }
        } else {
            row
        }
    }

    @ViewBuilder private var matched: some View {
        Picker("App", selection: field(\.app)) { ForEach(CallApp.allCases, id: \.self) { Text($0.title).tag($0) } }
            .labelsHidden().fixedSize()
        Picker("Match", selection: field(\.match)) { ForEach(CallRule.Match.allCases, id: \.self) { Text($0.title).tag($0) } }
            .labelsHidden().fixedSize()
    }

    @ViewBuilder private var outcome: some View {
        Text("then").foregroundStyle(.secondary)
        Picker("Then", selection: field(\.then)) { ForEach(CallMode.allCases, id: \.self) { Text($0.title).tag($0) } }
            .labelsHidden().fixedSize()
        if languages {
            LanguageMenu(none: "App's language", language: field(\.language))
        }
    }

    private var buttons: some View {
        Group {
            Button { move(-1) } label: { Image(systemName: "chevron.up") }
                .disabled(first).help("Move up: checked earlier")
            Button { move(1) } label: { Image(systemName: "chevron.down") }
                .disabled(last).help("Move down: checked later")
            Button { change(nil) } label: { Image(systemName: "minus.circle") }
                .help("Remove this rule")
        }
        .buttonStyle(.borderless)
    }

    private func field<Value>(_ path: WritableKeyPath<CallRule, Value>) -> Binding<Value> {
        Binding(get: { rule[keyPath: path] }, set: {
            var changed = rule
            changed[keyPath: path] = $0
            changed.text = drafts.draft(keep, saved: rule.text) ?? rule.text // a choice made before Save keeps the text typed
            change(changed)
        })
    }
}

extension SettingsModel {
    /// The same choice for every app (the setup).
    func setCallModes(_ mode: CallMode) {
        set("callModes", Dictionary(uniqueKeysWithValues: CallApp.allCases.map { ($0.rawValue, mode.rawValue) }))
    }

    /// One app's choice; writes every app's, so the first write turns the old keys into `callModes` (the store drops them).
    func setCallMode(_ app: CallApp, _ mode: CallMode) {
        set("callModes", Dictionary(uniqueKeysWithValues: CallApp.allCases.map {
            ($0.rawValue, ($0 == app ? mode : settings.callMode(for: $0)).rawValue)
        }))
    }

    /// Where a rule's typed name is kept while it isn't saved: by its place, as two rules can be equal. The hash stands for
    /// the rule while Shepit runs.
    static func ruleDraftKey(_ index: Int, _ rule: CallRule) -> String { "callRules.\(index).\(rule.hashValue)" }

    /// Changes the list as it is now, each rule with its typed name (nil: none), so the name goes where its rule goes and
    /// ends when the rule is saved or removed: moving a rule lost it, and a new rule got the name of a removed one.
    func editCallRules(_ change: (inout [(rule: CallRule, typed: String?)]) -> Void) {
        let before = settings.callRules
        var rules = before.enumerated().map { (rule: $1, typed: drafts.draft(Self.ruleDraftKey($0, $1), saved: $1.text)) }
        change(&rules)
        setCallRules(rules.map(\.rule))
        guard settings.callRules == rules.map(\.rule) else { return } // not written: every typed name stays where it is
        for (index, rule) in before.enumerated() { drafts.keep(Self.ruleDraftKey(index, rule), saved: rule.text, draft: rule.text) }
        for (index, (rule, typed)) in rules.enumerated() {
            drafts.keep(Self.ruleDraftKey(index, rule), saved: rule.text, draft: typed ?? rule.text)
        }
    }

    /// A rule's `language` is written only when it has one.
    func setCallRules(_ rules: [CallRule]) {
        set("callRules", rules.map { rule in
            var entry = ["app": rule.app.rawValue, "match": rule.match.rawValue, "text": rule.text, "then": rule.then.rawValue]
            entry["language"] = rule.language
            return entry
        })
    }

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

    /// One app's language; nil (Main language) takes the app out of `callLanguages`.
    func setCallLanguage(_ app: CallApp, _ language: String?) {
        var languages = settings.callLanguages
        languages[app] = language
        set("callLanguages", Dictionary(uniqueKeysWithValues: languages.map { ($0.key.rawValue, $0.value) }))
    }
}
