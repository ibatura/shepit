import ShepitCore

/// The first-run setup (first-run wizard design §7): when it opens by itself, and what follows its end.
extension AppHost {
    /// At the start, before anything opens a database, which would mean that someone uses Shepit already: whether the
    /// setup opens by itself. If so, the language a new person most likely dictates in is chosen for them.
    func beginFirstSetup() -> Bool {
        let first = FirstSetup()
        lookups.microphoneNotAsked = Permissions.microphoneNotAsked
        let opens = first.opensByItself(databases: databasesFolder, unfinished: snapshot().setupUnfinished)
        if opens {
            try? first.write(open: true)
            let language = Setup.language(macOS: InterfaceLanguage.macOS)
            if settingsStore.errors.isEmpty, settingsStore.rawValue("language") == nil, language != settings.language { update("language", language) }
        }
        mainWindow.navigation.onSetupLeft = { [unowned self] in
            if $0 == .calls { settingsModel.saveDraft("meetingMyName", \.meetingMyName) }
        }
        mainWindow.navigation.onSetupEnd = { [unowned self] in
            if opens { try? first.write(open: false) }
            syncLoginItem()
        }
        return opens
    }
}
