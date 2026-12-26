import Foundation
import ShepitCore

/// What the window needs from the app besides the settings themselves.
@MainActor
struct WindowActions {
    var microphones: () -> [String]
    /// Runs an action the menu also has (reload, open history, start and stop a meeting, copy).
    var perform: (AppAction) -> Void
    var hotkeyProblem: () -> String?
    var openSettingsFile: () -> Void
    var openDictionaryFile: () -> Void
    /// The Add word dialog with nothing selected.
    var addWord: () -> Void
    var openDataFolder: () -> Void
    var clearStatistics: () -> Void
    var setLaunchAtLogin: (Bool) -> String?
    /// Makes macOS ask for the calls' sound; returns why it couldn't.
    var askForCallSound: () async -> String?
    /// The shortcut recorder turns the global hotkeys off while it listens, and back on after.
    var suspendHotkeys: () -> Void
    var resumeHotkeys: () -> Void
    /// Shows the panel with sample text in the current style.
    var previewOverlay: () -> Void
    /// Why this engine can't do the configured language, or nil when it can.
    var languageNote: (EngineChoice, String) async -> String?
    var downloads: ModelDownloads
}
