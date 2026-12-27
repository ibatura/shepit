import AppKit
import SwiftUI
import ShepitCore

struct GeneralSection: View {
    let model: SettingsModel
    let actions: WindowActions
    @State private var loginProblem: String?

    var body: some View {
        Section {
            Hinted(verbatim: loginProblem ?? String(localized: "Start Shepit when you log in")) {
                Toggle("Launch at login", isOn: Binding(get: { model.settings.launchAtLogin }, set: { on in
                    model.set("launchAtLogin", on)
                    loginProblem = actions.setLaunchAtLogin(on)
                }))
            }
            Hinted(hint: "Start / done / error sounds") {
                Toggle("Sounds", isOn: model.binding("sounds", \.sounds))
            }
            LabeledContent {
                Button("Open…") { actions.perform(.openSetup) }
            } label: {
                Hinted(hint: "The pages of the first start: the speech model, permissions, calls, what Shepit keeps") { Text("Set up Shepit") }
            }
        }
        Section("Files") {
            HStack {
                Button("Open settings file", action: actions.openSettingsFile)
                Button("Reload settings") { actions.perform(.reloadConfig) }
                    .help("Reads settings.json again after you edit it by hand")
                Button("Open data folder", action: actions.openDataFolder)
            }
        }
    }
}

struct HotkeysSection: View {
    let model: SettingsModel
    let actions: WindowActions

    var body: some View {
        Section {
            Hinted(hint: "Toggle: press to start, press to stop. Hold: speak while holding the key") {
                ChoicePicker(title: "Mode", choices: ShepitCore.Settings.modes, selection: model.binding("mode", \.mode))
                    .pickerStyle(.segmented)
            }
            Hinted(verbatim: clash("hotkey", model.settings.hotkey) ?? String(localized: "The dictation hotkey")) {
                ShortcutField(title: "Dictation hotkey", hotkey: model.settings.hotkey, allowsModifiers: true, actions: actions,
                              refuse: { model.settings.hotkeyClash($0, for: "hotkey") }) {
                    model.set("hotkey", hotkey: $0)
                }
            }
            Hinted(verbatim: clash("cancelKey", Hotkey(mods: [], key: model.settings.cancelKey))
                ?? String(localized: "Cancels a recording. Only active while recording, so it works normally otherwise")) {
                ShortcutField(title: "Cancel key", hotkey: Hotkey(mods: [], key: model.settings.cancelKey), allowsModifiers: false, actions: actions,
                              refuse: { model.settings.hotkeyClash($0, for: "cancelKey") }) {
                    model.set("cancelKey", $0.key)
                }
            }
            Hinted(verbatim: clash("addWordHotkey", model.settings.addWordHotkey) ?? String(localized: "Adds the selected word to the dictionary")) {
                ShortcutField(title: "Add-word hotkey", hotkey: model.settings.addWordHotkey, allowsModifiers: true, actions: actions,
                              refuse: { model.settings.hotkeyClash($0, for: "addWordHotkey") }) {
                    model.set("addWordHotkey", hotkey: $0)
                }
            }
            Hinted(verbatim: clash("meetingHotkey", model.settings.meetingHotkey)
                ?? String(localized: "Starts a meeting transcript, or stops the running one. No shortcut until you record one")) {
                ShortcutField(title: "Meeting transcript hotkey", hotkey: model.settings.meetingHotkey, allowsModifiers: true, actions: actions,
                              refuse: { model.settings.hotkeyClash($0, for: "meetingHotkey") }, onRemove: { model.remove("meetingHotkey") }) {
                    model.set("meetingHotkey", hotkey: $0)
                }
            }
            if let problem = actions.hotkeyProblem() {
                Text("⚠ \(problem)").foregroundStyle(.orange)
            }
        }
    }

    /// The hint under a field whose keys another hotkey also has (a hand edit of settings.json).
    private func clash(_ key: String, _ hotkey: Hotkey?) -> String? {
        hotkey.flatMap { model.settings.hotkeyClash($0, for: key) }.map { "⚠ \($0)" }
    }
}

/// Click, then press the keys, or Esc to leave them as they were (the cancel key's own field records Esc). The global hotkeys
/// are off meanwhile, so pressing the current one records it.
struct ShortcutField: View {
    let title: LocalizedStringResource
    /// nil: no shortcut set.
    let hotkey: Hotkey?
    let allowsModifiers: Bool
    let actions: WindowActions
    /// Why a recorded shortcut can't be used, or nil when it can.
    var refuse: (Hotkey) -> String? = { _ in nil }
    /// Its button says Change, beside the keys, for someone who has never seen one.
    var saysChange = false
    /// Set for a shortcut that may be absent: shows Remove.
    var onRemove: (() -> Void)?
    let onChange: (Hotkey) -> Void
    @State private var monitor: Any?
    @State private var problem: String?

    var body: some View {
        LabeledContent {
            HStack {
                if let problem { Text(problem).foregroundStyle(.orange).font(.caption) }
                if saysChange { // drawn as a key
                    Text(label).fontWeight(.medium).foregroundStyle(.primary)
                        .padding(.horizontal, 7).padding(.vertical, 2)
                        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.separator))
                }
                Button(monitor != nil ? pressKeys : saysChange ? String(localized: "Change") : label) {
                    monitor == nil ? start() : stop()
                }
                .frame(minWidth: saysChange ? nil : 150)
                if let onRemove, hotkey != nil, monitor == nil { Button("Remove", action: onRemove) }
            }
        } label: {
            Text(title)
        }
        .onDisappear(perform: stop)
        // The window is kept when it closes, so the field doesn't disappear: closing must end the recording as well,
        // or the monitor would go on taking keys typed in Shepit's dialogs.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { _ in stop() }
    }

    private var label: String {
        hotkey.map(KeyNames.symbols) ?? String(localized: "Record shortcut")
    }

    private var pressKeys: String {
        allowsModifiers ? String(localized: "Press keys… (Esc to cancel)") : String(localized: "Press keys… (click to stop)")
    }

    private func start() {
        problem = nil
        actions.suspendHotkeys()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard let key = KeyNames.name(forKeyCode: UInt32(event.keyCode)) else {
                problem = String(localized: "That key can't be used")
                return nil
            }
            let flags = event.modifierFlags
            let mods = [(NSEvent.ModifierFlags.control, "ctrl"), (.option, "alt"), (.shift, "shift"), (.command, "cmd")]
                .filter { flags.contains($0.0) }.map(\.1)
            if allowsModifiers, mods.isEmpty, !KeyNames.isFunctionKey(key) {
                if key == "escape" { stop() } else { problem = String(localized: "Add ⌃, ⌥, ⇧ or ⌘") }
                return nil
            }
            let recorded = Hotkey(mods: allowsModifiers ? mods : [], key: key)
            if let reason = refuse(recorded) {
                problem = reason
                return nil
            }
            onChange(recorded)
            stop()
            return nil
        }
    }

    private func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        problem = nil // about keys that are no longer asked for
        actions.resumeHotkeys()
    }
}

struct DictationSection: View {
    let model: SettingsModel
    let actions: WindowActions

    var body: some View {
        Section("Dictation") {
            Hinted(hint: "Keep Ukrainian for Ukrainian with English terms. Auto-detect may translate your speech into one language") {
                ChoicePicker(title: "Dictation language", choices: ShepitCore.Settings.languages, selection: model.binding("language", \.language))
            }
            Hinted(hint: "System default follows the macOS input. If the chosen device isn't connected, the default is used and the panel says so") {
                Picker("Microphone", selection: Binding(get: { model.settings.microphone }, set: { model.set("microphone", $0) })) {
                    Text("System default").tag("")
                    ForEach(Microphones.choices(connected: actions.microphones(), configured: model.settings.microphone), id: \.self) { Text($0).tag($0) }
                }
            }
            Hinted(hint: "Recording stops and is transcribed automatically after this long") {
                // In seconds, not minutes (the author, 2026-11-23).
                NumberMenu(title: "Max recording length", values: [30, 60, 90, 120, 180, 300, 600, 900, 1800, 3600],
                           selection: model.binding("maxRecordingSeconds", \.maxRecordingSeconds)) { StatusText.secondCount($0) }
            }
        }
        Section("Text") {
            Hinted(hint: "Example text the engine imitates. Keep English terms in Latin script here — this is what makes it write pull request instead of «пул реквест». Also used in meetings while Use the dictionary and style prompt is on (Settings → Meetings)") {
                VStack(alignment: .leading) {
                    Text("Style prompt")
                    SettingField(saved: model.settings.stylePrompt, drafts: model.drafts, keep: "stylePrompt", axis: .vertical) {
                        model.set("stylePrompt", $0)
                    }
                }
            }
            Hinted(hint: "Paste into the app you started in, even if you switched apps while speaking") {
                Toggle("Paste into the original app", isOn: model.binding("refocusOriginalApp", \.refocusOriginalApp))
            }
            Hinted(hint: "Put your previous clipboard back after pasting") {
                Toggle("Restore clipboard", isOn: model.binding("restoreClipboard", \.restoreClipboard))
            }
        }
        DictationPanelSections(model: model, actions: actions)
    }
}

struct HistoryPrivacySection: View {
    let model: SettingsModel
    let actions: WindowActions

    var body: some View {
        Section("Dictations") {
            Group {
                Hinted(hint: "Keep every dictation in history, with the app it went to. With this off nothing new is kept") {
                    Toggle("Save history", isOn: model.binding("saveHistory", \.saveHistory))
                }
                Hinted(hint: "History entries older than this are deleted") {
                    NumberMenu(title: "Keep history", values: [0, 7, 30, 90, 180, 365, 730],
                               selection: model.binding("historyDays", \.historyDays)) { $0 == 0 ? String(localized: "Forever") : StatusText.days($0) }
                }
                Hinted(hint: "How many recent dictations the Recent dictations submenu shows") {
                    NumberMenu(title: "Recent menu items", values: [0, 5, 10, 15, 20],
                               selection: model.binding("historyMenuItems", \.historyMenuItems)) { $0 == 0 ? String(localized: "None: the submenu is hidden") : "\($0)" }
                }
                Hinted(hint: "How long the audio of a failed dictation, or of a call whose people weren't told apart (a day at most), is kept so you can retry") {
                    NumberMenu(title: "Keep failed audio", values: [0, 1, 6, 24, 72, 168],
                               selection: model.binding("failedAudioHours", \.failedAudioHours)) { $0 == 0 ? String(localized: "Delete at once") : StatusText.hours($0) }
                }
            }
            .disabled(model.isReadOnly)
            Button("Clear history…") { actions.perform(.clearHistory) }
        }
        Section("Statistics") {
            Group {
                Hinted(hint: "Record usage statistics on this Mac: numbers only, never what you dictated") {
                    Toggle("Collect statistics", isOn: model.binding("collectStats", \.collectStats))
                }
                Hinted(hint: "Your typing speed, for “time saved” in Statistics") {
                    NumberMenu(title: "Typing speed", values: [20, 30, 40, 50, 60, 70, 80, 100],
                               selection: model.binding("typingSpeedWpm", \.typingSpeedWpm)) { String(localized: "\($0) words per minute") }
                }
            }
            .disabled(model.isReadOnly)
            Button("Clear statistics…", action: actions.clearStatistics)
        }
        Section("Voices") {
            Text("Remember voices and the saved voice prints are in People, in the sidebar.").foregroundStyle(.secondary)
        }
        Section("Databases") {
            FolderRow(model: model, key: "databasesFolder", path: \.databasesFolder, url: { $0.databasesFolderURL(home: Paths.home) },
                      hint: "Where dictations, meetings and statistics are kept. Used from the next start of Shepit; files already there are not moved. A synced folder (iCloud) uploads them")
                .disabled(model.isReadOnly)
        }
    }
}
