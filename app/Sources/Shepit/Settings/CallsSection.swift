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

    /// One app's language; nil (Main language) takes the app out of `callLanguages`.
    func setCallLanguage(_ app: CallApp, _ language: String?) {
        var languages = settings.callLanguages
        languages[app] = language
        set("callLanguages", Dictionary(uniqueKeysWithValues: languages.map { ($0.key.rawValue, $0.value) }))
    }
}
