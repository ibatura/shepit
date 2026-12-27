import Foundation
import ShepitCore

/// The first-run setup (first-run wizard design §7): when it opens by itself, and what follows its end.
extension AppHost {
    /// At the start, before anything opens a database, which would mean that someone uses Shepit already: whether the
    /// setup opens by itself. If so, the language a new person most likely dictates in is chosen for them.
    func beginFirstSetup() -> Bool {
        let first = FirstSetup()
        func write(open: Bool) {
            do { try first.write(open: open) } catch { NSLog("Shepit first-setup: %@", loggable(error)) }
        }
        lookups.microphoneNotAsked = Permissions.microphoneNotAsked
        // With an error in settings.json the databases' folder and the engines aren't known, so nobody is taken for new.
        let opens = settingsStore.errors.isEmpty && first.opensByItself(databases: databasesFolder, unfinished: snapshot().setupUnfinished)
        if opens {
            write(open: true)
            let language = Setup.language(macOS: InterfaceLanguage.macOS)
            if settingsStore.rawValue("language") == nil, language != settings.language { update("language", language) }
        }
        mainWindow.navigation.onSetupLeft = { [unowned self] in
            if $0 == .calls { settingsModel.saveSetupName() }
        }
        mainWindow.navigation.onSetupEnd = { [unowned self] in
            if opens || first.isOpen { write(open: false) } // left open by an earlier start, too
            syncLoginItem()
        }
        return opens
    }

    /// macOS asks for the calls' sound only when something starts to listen to it (§8): this does for a moment, and keeps
    /// nothing. Returns why it couldn't.
    static func askForCallSound() async -> String? {
        let tap = CallTap()
        do {
            try tap.start()
        } catch {
            return String(localized: "Can't record call audio (\(String(describing: error))). Allow Shepit in System Settings → Privacy & Security → Screen & System Audio Recording.")
        }
        try? await Task.sleep(for: .seconds(2))
        tap.stop()
        return nil
    }
}
