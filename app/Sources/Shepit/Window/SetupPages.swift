import SwiftUI
import ShepitCore

/// Page 2 of the setup: calls (first-run wizard design §4.2). Its controls write what those of Settings write.
struct SetupCallsPage: View {
    let model: SettingsModel
    let actions: WindowActions
    let live: WindowModel

    var body: some View {
        let settings = model.settings, all = settings.callModeForAll
        let failed = if case .failed = live.callSound { true } else { false }
        Section {
            Group {
                LabeledContent {
                    Picker("When a call starts", selection: Binding(get: { all }, set: { if let mode = $0 { model.setCallModes(mode) } })) {
                        ForEach(CallMode.allCases, id: \.self) { Text($0.title).tag(CallMode?.some($0)) }
                        if all == nil { Text("Different for each app").tag(CallMode?.none) }
                    }
                    .labelsHidden()
                    .fixedSize()
                } label: {
                    Text("When a call starts")
                    Text(verbatim: [CallApp.allCases.map(\.title).joined(separator: ", "), all?.about(autoStartSeconds: settings.callAutoStartSeconds)]
                        .compactMap { $0 }.joined(separator: "\n"))
                }
                LabeledContent {
                    SettingField(saved: settings.meetingMyName, drafts: model.drafts, keep: SettingsModel.setupNameDraft, prompt: settings.myName()) { model.set("meetingMyName", $0) }
                } label: {
                    Text("Your name")
                    Text("In transcripts")
                }
                LabeledContent {
                    Button("Choose…") { FolderRow.choose(model, "meetingsFolder", now: settings.meetingsFolderURL(home: Paths.home)) }
                } label: {
                    Text("Folder for notes")
                    if settings.meetingsFolder == ShepitCore.Settings.defaults.meetingsFolder {
                        Text("On this Mac")
                    } else {
                        Text(verbatim: settings.meetingsFolder + "\n" + String(localized: "A synced folder (iCloud) uploads the notes"))
                    }
                }
            }
            .disabled(model.isReadOnly) // not the sound of the call: it writes no setting
            LabeledContent {
                HStack {
                    if live.callSound != .asked {
                        Button(failed ? "Try again" : "Allow…") {
                            live.callSound = .asking
                            Task { live.callSound = await actions.askForCallSound().map(CallSound.failed) ?? .asked }
                        }
                        .disabled(live.callSound == .asking || live.home.meeting.recording)
                        .prominent(live.waits(.calls))
                    }
                    if failed || live.callSound == .asked { Button("Open…", action: Permissions.openCallSound) }
                }
            } label: {
                Text("Sound of the call")
                switch live.callSound {
                case .notAsked, .asking: Text("So a transcript has the others too, not only you")
                case .asked: Text("If macOS asked, press Allow there. Shepit can't see the answer: you can check it in System Settings")
                case .failed(let problem): Text("⚠ \(problem)").foregroundStyle(.orange)
                }
            }
            Toggle(isOn: model.binding("rememberVoices", \.rememberVoices)) {
                Text("Remember voices")
                Text("To name people by their voice in later calls. Voice prints stay on this Mac")
            }
            .disabled(model.isReadOnly)
        } footer: {
            CallsAccessibilityNote(settings: settings).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Page 3 of the setup: what Shepit keeps, and where it goes when the window is closed (§4.3).
struct SetupPrivacyPage: View {
    let model: SettingsModel

    var body: some View {
        Section {
            Toggle(isOn: model.binding("saveHistory", \.saveHistory)) {
                Text("Dictation history")
                if model.settings.saveHistory {
                    Text("Keeps the text you dictated, so nothing is lost")
                } else { // a first dictation on page 1 is kept already
                    Text("Nothing new is kept. What you dictated before is in Dictations: delete it there")
                }
            }
            Toggle(isOn: model.binding("collectStats", \.collectStats)) {
                Text("Statistics")
                Text("Only numbers: how many words, how many calls")
            }
            Toggle("Launch at login", isOn: model.binding("launchAtLogin", \.launchAtLogin)) // followed when the setup ends (§7.4)
        } footer: {
            VStack(alignment: .leading, spacing: 12) {
                Text("Everything is kept on this Mac. Shepit uses the internet only when you press Download.")
                if model.settings.meetingsFolder != ShepitCore.Settings.defaults.meetingsFolder { Text("A synced folder (iCloud) uploads the notes") }
                Text("Shepit stays in the menu bar, at the top of the screen. Open Shepit again to see this window.")
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
