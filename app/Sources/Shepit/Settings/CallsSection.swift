import AppKit
import SwiftUI
import ShepitCore

/// The Calls part of Settings → Meetings (settings review design §7.3): Auto, Offer or Off per app, rules by meeting
/// name, and the delays. With Language for each meeting on, apps and rules have a language too (meeting languages spec §5).
struct CallsSection: View {
    let model: SettingsModel

    var body: some View {
        let settings = model.settings
        let languages = settings.languageForEachMeeting
        Section {
            ForEach(CallApp.allCases, id: \.self) { app in
                let mode = settings.callMode(for: app)
                Hinted(verbatim: mode.about(autoStartSeconds: settings.callAutoStartSeconds) + (app == .meet ? String(localized: " · in Chrome, Edge, Brave or Arc") : "")) {
                    LabeledContent(app.title) { // on the right, as every other control
                        let modes = Picker(app.title, selection: Binding(get: { mode }, set: { model.setCallMode(app, $0) })) {
                            ForEach(CallMode.allCases, id: \.self) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                        if languages {
                            let language = ChoicePicker(title: "Language", choices: [("", String(localized: "Main language"))] + ShepitCore.Settings.languages,
                                                        selection: Binding(get: { settings.callLanguages[app] ?? "" }, set: { model.setCallLanguage(app, $0.isEmpty ? nil : $0) }))
                                .labelsHidden()
                                .fixedSize()
                            // Below the choice where one line has no room: in Ukrainian, Auto was cut off in a narrow window.
                            ViewThatFits(in: .horizontal) {
                                HStack { modes; language }
                                VStack(alignment: .trailing) { modes; language }
                            }
                        } else {
                            modes
                        }
                    }
                }
            }
        } header: {
            Text("Calls")
        } footer: {
            // Meet's tab and Slack's huddle window are what make their microphone a call (Slack calls design §4).
            let seen = [CallApp.meet, .slack].filter { settings.callMode(for: $0) != .off }
            if !seen.isEmpty, !AXIsProcessTrusted() {
                // "Google Meet and Slack", the "and" in the interface's language.
                let apps = seen.map(\.title).formatted(.list(type: .and).locale(InterfaceLanguage.shownLocale))
                Text("⚠ \(apps) calls are found by their windows: turn on Shepit in System Settings → Privacy & Security → Accessibility.")
                    .font(.caption).foregroundStyle(.orange)
            }
        }
        Section {
            let rules = settings.callRules
            ForEach(Array(rules.enumerated()), id: \.offset) { index, rule in
                // The draft is kept for this rule in this place: the hash stands for the rule while Shepit runs.
                RuleRow(rule: rule, drafts: model.drafts, keep: "callRules.\(index).\(rule.hashValue)", ignored: settings.callMode(for: rule.app) == .off,
                        languages: languages, first: index == 0, last: index == rules.count - 1) { changed in
                    // The rules as they are now, not as this row was drawn.
                    var rules = model.settings.callRules
                    guard rules.indices.contains(index) else { return }
                    if let changed { rules[index] = changed } else { rules.remove(at: index) }
                    model.setCallRules(rules)
                } move: { by in
                    var rules = model.settings.callRules
                    guard rules.indices.contains(index), rules.indices.contains(index + by) else { return }
                    rules.swapAt(index, index + by)
                    model.setCallRules(rules)
                }
                // A row is kept by its place: when another rule comes to it (one above removed, or moved), its drafts must go.
                .id(rule)
            }
            Button {
                let app = CallApp.allCases.first { settings.callMode(for: $0) != .off } ?? .teams
                model.setCallRules(settings.callRules + [CallRule(app: app, match: .contains, text: "", then: .off)])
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
            ChoicePicker(title: "Language", choices: [("", String(localized: "App's language"))] + ShepitCore.Settings.languages,
                         selection: Binding(get: { rule.language ?? "" }, set: { field(\.language).wrappedValue = $0.isEmpty ? nil : $0 }))
                .labelsHidden().fixedSize()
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
    /// One app's choice; writes every app's, so the first write turns the old keys into `callModes` (the store drops them).
    func setCallMode(_ app: CallApp, _ mode: CallMode) {
        set("callModes", Dictionary(uniqueKeysWithValues: CallApp.allCases.map {
            ($0.rawValue, ($0 == app ? mode : settings.callMode(for: $0)).rawValue)
        }))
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
