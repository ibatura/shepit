import SwiftUI
import ShepitCore

/// Dictation's Panel part (settings review design §4; dictation look design §7): the floating panel shown while you
/// dictate. It was the Overlay page until the settings review, and had three parts until the dictation look.
struct DictationPanelSections: View {
    let model: SettingsModel
    let actions: WindowActions

    var body: some View {
        Section("Panel") {
            Hinted(hint: "Show the floating panel while you dictate: recording, transcribing, the live draft. With this off, short notices are shown instead") {
                Toggle("Show panel", isOn: model.binding("overlay", \.overlay))
            }
            Hinted(hint: "Card shows the title, the time and the live draft; Minimal only the meter and the time") {
                Picker("Style", selection: model.styleBinding("look", \.look)) {
                    Text("Card").tag("card")
                    Text("Minimal").tag("minimal")
                }
                .pickerStyle(.segmented)
            }
            Hinted(hint: minimal ? "Minimal shows no draft." : "Show draft text while you speak. Needs the draft engine downloaded; uses extra memory") {
                Toggle("Live draft", isOn: model.binding("livePreview", \.livePreview))
                    .disabled(minimal)
            }
            Hinted(hint: "Where on the screen with the active window") {
                Picker("Position", selection: model.styleBinding("position", \.position)) {
                    Text("Bottom").tag("bottom")
                    Text("Top").tag("top")
                    Text("Center").tag("center")
                }
                .pickerStyle(.segmented)
            }
            Hinted(hint: "Show the recording time") {
                Toggle("Timer", isOn: model.styleBinding("showTimer", \.showTimer))
            }
            Button("Preview", action: actions.previewOverlay)
        }
    }

    private var minimal: Bool { model.settings.overlayStyle.look == "minimal" }
}
