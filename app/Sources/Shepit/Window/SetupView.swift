import SwiftUI
import ShepitCore

/// The first-run setup in the window, in place of the sidebar and the section (first-run wizard design §4): the pages'
/// names, the page, and the buttons, which stay in sight while the page scrolls.
struct SetupView: View {
    static let width: CGFloat = 560

    let model: SettingsModel
    let actions: WindowActions
    let live: WindowModel
    let navigation: WindowNavigation
    let page: SetupPage

    var body: some View {
        VStack(spacing: 0) {
            ProblemBanner(model: model, actions: actions)
            pages
            Form {
                switch page {
                case .dictation: SetupDictationPage(model: model, actions: actions, live: live)
                case .calls: SetupCallsPage(model: model, actions: actions, live: live).disabled(model.isReadOnly)
                case .privacy: SetupPrivacyPage(model: model).disabled(model.isReadOnly)
                }
            }
            .formStyle(.grouped)
            .frame(maxWidth: Self.width)
            Divider()
            buttons
        }
        .frame(minWidth: 612, maxWidth: .infinity, minHeight: 430, maxHeight: .infinity)
        .navigationTitle("Set up Shepit")
    }

    private var pages: some View {
        HStack(spacing: 8) {
            ForEach(SetupPage.allCases, id: \.self) { item in
                let done = navigation.setupDone.contains(item), shown = item == page
                Button { navigation.openSetup(item) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Rectangle().fill(shown ? AnyShapeStyle(.tint) : done ? AnyShapeStyle(.green) : AnyShapeStyle(.quaternary)).frame(height: 3)
                        HStack(spacing: 4) {
                            if done { Image(systemName: "checkmark").accessibilityLabel("Done") }
                            Text(item.title).fontWeight(shown ? .semibold : .regular)
                        }
                        .foregroundStyle(shown ? .primary : .secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(shown ? .isSelected : [])
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12) // below too: a scrolled page went right under the names
        .frame(maxWidth: Self.width)
    }

    /// Blue when no row of the page waits for the person.
    private var buttons: some View {
        HStack {
            Button(page.previous == nil ? "Later" : "Back", action: navigation.previousInSetup)
            Spacer()
            let next = Button(action: navigation.nextInSetup) {
                Text(page.next == nil ? String(localized: "Done") : String(localized: "setup.next", defaultValue: "Next", comment: "To the setup's next page"))
            }
            next.prominent(!live.waits(page))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: Self.width)
    }
}

extension View {
    /// A button that is the page's one blue button now, and may stop being it.
    @ViewBuilder func prominent(_ blue: Bool) -> some View {
        if blue { buttonStyle(.borderedProminent) } else { self }
    }
}

/// Page 1: what dictation needs, and a first one (§4.1).
private struct SetupDictationPage: View {
    let model: SettingsModel
    let actions: WindowActions
    let live: WindowModel

    var body: some View {
        let setup = live.setup
        Section {
            HStack {
                SetupMark(mark: .done, number: 1)
                ChoicePicker(title: "Language you dictate in", choices: ShepitCore.Settings.languages, selection: model.binding("language", \.language))
            }
            .disabled(model.isReadOnly) // the rows below write no setting, and Home sends here for them
            ForEach(Array(setup.rows.enumerated()), id: \.offset) { index, row in
                HStack {
                    SetupMark(mark: row.mark, number: index + 2)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(row.title)
                        if let bar = row.bar { ProgressView(value: bar).labelsHidden() }
                        Text(row.detail).font(.subheadline).foregroundStyle(row.mark == .problem ? .orange : .secondary).monospacedDigit()
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    if let button = row.button {
                        Button(button.title) { if let action = button.action { actions.perform(action) } }.prominent(index == setup.next)
                    }
                }
            }
        } header: {
            Text("Shepit types what you say, in any app, and writes down your calls. Everything stays on this Mac.")
                .font(.body).fontWeight(.regular).foregroundStyle(.secondary)
        }
        Section {
            VStack(alignment: .leading, spacing: 3) {
                ShortcutField(title: "Hotkey", hotkey: model.settings.hotkey, allowsModifiers: true, actions: actions,
                              refuse: { model.settings.hotkeyClash($0, for: "hotkey") }, saysChange: true) {
                    model.set("hotkey", hotkey: $0)
                }
                .disabled(model.isReadOnly)
                if let problem = setup.hotkeyProblem {
                    Text("⚠ \(problem)").font(.caption).foregroundStyle(.orange)
                } else {
                    Text("Nothing happens? Another app may use these keys: change them here.").font(.caption).foregroundStyle(.secondary)
                }
            }
            if let blocked = setup.tryBlocked { Text(blocked).foregroundStyle(.secondary) } else { TryField() }
        } header: {
            VStack(alignment: .leading, spacing: 4) {
                Text("Try it")
                Text(setup.howToTry).font(.body).fontWeight(.regular).foregroundStyle(.secondary)
            }
        }
    }
}

/// Where the first dictation goes. It has the cursor as soon as it is there, and again when the person comes back to it.
private struct TryField: View {
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField("Try it", text: $text, prompt: Text("Your text will be here"), axis: .vertical)
            .labelsHidden()
            .lineLimit(2...6)
            .textFieldStyle(.roundedBorder)
            .focused($focused)
            .onAppear { Task { focused = true } } // a moment later: at once, a window that was open already keeps the cursor out
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in focused = true }
    }
}

/// A row's tick, its number, or a warning.
private struct SetupMark: View {
    let mark: Setup.Mark
    let number: Int

    var body: some View {
        Group {
            switch mark {
            case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, .green).accessibilityLabel("Done")
            case .toDo: Image(systemName: "\(number).circle").foregroundStyle(.secondary).accessibilityLabel("To do")
            case .problem: Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.white, .orange).accessibilityLabel("Needs attention")
            }
        }
        .font(.title2)
    }
}
