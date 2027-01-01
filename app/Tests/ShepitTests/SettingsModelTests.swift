import Foundation
import SwiftUI
import Testing
@testable import Shepit
import ShepitCore

@MainActor
struct SettingsModelTests {
    private func makeFile(_ contents: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appending(path: "settings.json")
        try contents.write(to: file, atomically: true, encoding: .utf8)
        return file
    }

    private func json(_ file: URL) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
    }

    @Test func aControlChangeWritesExactlyThatKey() throws {
        let file = try makeFile(#"{"mode":"hold","serverPort":8178,"unknown":{"keep":1}}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        var applied = 0
        model.onChange = { applied += 1 }
        model.set("sounds", false)
        let raw = try json(file)
        #expect(Set(raw.keys) == ["mode", "serverPort", "unknown", "sounds"])
        #expect(raw["sounds"] as? Bool == false && raw["mode"] as? String == "hold")
        #expect(model.settings.sounds == false)
        #expect(applied == 1)
    }

    /// Known bugs design §8: a rule added by hand since the last 2-s poll is refused under the row, not at the window's top.
    @Test func aRuleJustAddedByHandIsRefusedInItsRow() throws {
        let file = try makeFile("{}")
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let dictionary = file.deletingLastPathComponent().appending(path: "dictionary.json")
        let model = SettingsModel(store: SettingsStore(file: file), dictionaryStore: DictionaryStore(file: dictionary))
        var edit = RuleEdit(), applied = 0
        model.onChange = { applied += 1 }
        edit.open(nil)
        edit.heard = "джира"
        edit.written = "Jira"
        try Data(#"{"replace": {"джира": "JIRA"}}"#.utf8).write(to: dictionary)
        edit.save(model.saveRule)
        #expect(edit.row == .new && edit.error != nil && model.lastError == nil)
        #expect(model.dictionary.replace == ["джира": "JIRA"]) // and the list has it
        edit.heard = "джіра"
        model.changeDictionary { try $0.setRule(heard: "", written: "") } // an error at the window's top
        #expect(model.lastError != nil)
        edit.save(model.saveRule)
        #expect(edit.row == nil && model.dictionary.replace == ["джира": "JIRA", "джіра": "Jira"] && applied == 3 && model.lastError == nil)
    }

    @Test func hotkeysAreWrittenInTheFileFormat() throws {
        let file = try makeFile("{}")
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        model.set("hotkey", hotkey: Hotkey(mods: ["cmd", "shift"], key: "d"))
        #expect(try json(file)["hotkey"] as? [String: AnyHashable] == ["mods": ["cmd", "shift"], "key": "d"])
        #expect(model.settings.hotkey == Hotkey(mods: ["cmd", "shift"], key: "d"))
    }

    @Test func aBrokenFileMakesEverythingReadOnly() throws {
        let file = try makeFile(#"{"mode":"hold"}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        try Data("{".utf8).write(to: file)
        store.load()
        model.refresh()
        #expect(model.isReadOnly)
        #expect(model.errors == ["settings.json: parse error at line 1"])
        model.set("mode", "toggle")
        #expect(String(data: try Data(contentsOf: file), encoding: .utf8) == "{")
    }

    @Test func anInvalidValueIsRefusedAndShown() throws {
        let file = try makeFile("{}")
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        model.set("typingSpeedWpm", 500)
        #expect(model.lastError?.contains("typingSpeedWpm") == true)
        #expect(try json(file).isEmpty)
    }

    @Test func handEditsReachAnOpenWindow() throws {
        let file = try makeFile(#"{"mode":"toggle"}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        try #"{"mode":"hold"}"#.write(to: file, atomically: true, encoding: .utf8)
        store.load()
        model.refresh()
        #expect(model.settings.mode == "hold")
    }

    /// The example holds every kind of key; `foo` stands for one this version doesn't know. Never the author's own file:
    /// one a newer build wrote failed this test on every older branch.
    @Test func aFullFileRoundTripsWithoutLosingKeys() throws {
        var repo = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { repo.deleteLastPathComponent() }
        var raw = try json(repo.appending(path: "examples/settings.json"))
        raw["foo"] = ["keep": 1]
        let file = try makeFile(String(decoding: JSONSerialization.data(withJSONObject: raw), as: UTF8.self))
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        #expect(store.load())
        let before = try json(file)
        SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json"))).set("sounds", !(before["sounds"] as? Bool ?? true))
        let after = try json(file)
        #expect(Set(after.keys) == Set(before.keys).union(["sounds"]))
        for key in before.keys where key != "sounds" {
            #expect((after[key] as? NSObject)?.isEqual(before[key]) == true, "\(key) changed")
        }
    }

    @Test func aStyleChangeKeepsTheOtherStyleFields() throws {
        let file = try makeFile(#"{"overlayStyle":{"width":700,"custom":1}}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        model.setStyle("look", "minimal")
        let style = try #require(try json(file)["overlayStyle"] as? [String: Any])
        #expect(Set(style.keys) == ["width", "custom", "look"]) // an old key and an unknown one stay
        #expect(style["width"] as? Int == 700 && style["custom"] as? Int == 1 && style["look"] as? String == "minimal")
        #expect(model.settings.overlayStyle.look == "minimal")
    }

    private func dictionaryModel(_ contents: String) throws -> (SettingsModel, URL) {
        let file = try makeFile("{}")
        let dictionary = file.deletingLastPathComponent().appending(path: "dictionary.json")
        try contents.write(to: dictionary, atomically: true, encoding: .utf8)
        let store = SettingsStore(file: file)
        store.load()
        let dictionaryStore = DictionaryStore(file: dictionary)
        dictionaryStore.load()
        return (SettingsModel(store: store, dictionaryStore: dictionaryStore), dictionary)
    }

    // What a change does to the dictionary is tested in DictionaryStoreTests.

    @Test func aDictionaryChangeIsWrittenAndShown() throws {
        let (model, file) = try dictionaryModel(#"{"terms":["A","B","C"],"replace":{"x":"y"},"note":1}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        model.changeDictionary { $0.move(term: "C", to: "A") }
        let raw = try json(file)
        #expect(raw["terms"] as? [String] == ["C", "A", "B"])
        #expect(raw["replace"] as? [String: String] == ["x": "y"] && raw["note"] as? Int == 1)
        #expect(model.dictionary.terms == ["C", "A", "B"] && model.lastError == nil)
    }

    @Test func aRefusedDictionaryChangeIsShownAndTheFileIsUnchanged() throws {
        let (model, file) = try dictionaryModel(#"{"replace":{"x":"y"}}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let before = try Data(contentsOf: file)
        model.changeDictionary { try $0.setRule(heard: "кубер", written: "  ") }
        #expect(model.lastError == "A replace rule needs both what was heard and the correct spelling")
        #expect(try Data(contentsOf: file) == before)
    }

    @Test func aBrokenDictionaryIsReadOnly() throws {
        let (model, file) = try dictionaryModel(#"{"terms":"oops"}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        #expect(model.dictionaryIsReadOnly)
        model.changeDictionary { $0.terms = ["A"] }
        #expect(String(data: try Data(contentsOf: file), encoding: .utf8) == #"{"terms":"oops"}"#)
    }

    @Test func choosingAnEngineWritesAllTasksAndDropsLegacyKeys() throws {
        let file = try makeFile(#"{"model":"large-v3","previewModel":"large-v3-turbo","sounds":false}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        model.setEngine(.meetings, EngineChoice(engine: .parakeet, model: "parakeet-tdt-0.6b-v3"))
        let raw = try json(file)
        #expect(raw["model"] == nil && raw["previewModel"] == nil && raw["sounds"] as? Bool == false)
        #expect(raw["engines"] as? [String: [String: String]] == [
            "dictation": ["engine": "whispercpp", "model": "large-v3"],
            "preview": ["engine": "whispercpp", "model": "large-v3-turbo"],
            "meetings": ["engine": "parakeet", "model": "parakeet-tdt-0.6b-v3"],
        ])
    }

    @Test func callAndMeetingKeysAreInTheMeetingsSection() {
        #expect(SettingsModel.Section.meetings.keys == ["callOffer", "callOfferSeconds", "callAutoStart", "callAutoStartSeconds", "callAutoStopSeconds", "callApps", "callModes",
                                                        "callLanguages", "callBrowsers", "callRules", "meetingsFolder", "meetingFileName", "meetingAskTitle", "meetingMyName", "meetingLanguage",
                                                        "languageForEachMeeting", "meetingDictionary", "meetingLineTime", "meetingBlocksDictation"])
    }

    @Test func theDictationLanguageAndThePanelAreInTheDictationSection() {
        #expect(SettingsModel.Section.dictation.keys == ["language", "microphone", "maxRecordingSeconds", "stylePrompt", "refocusOriginalApp", "restoreClipboard",
                                                         "overlay", "livePreview", "overlayStyle"])
    }

    @Test func aNumberMenuKeepsAValueFromTheFile() {
        #expect(NumberMenu.values([0, 5, 15, 30], current: 15) == [0, 5, 15, 30])
        #expect(NumberMenu.values([0, 5, 15, 30], current: 7) == [0, 5, 7, 15, 30])
    }

    // Settings review design §7.2–7.3.
    @Test func theFirstChoiceWritesEveryAppsChoiceAndDropsTheOldKeys() throws {
        let file = try makeFile(#"{"callApps":["Teams","Zoom"],"callAutoStart":true,"callOfferSeconds":20}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        model.setCallMode(.zoom, .offer)
        #expect(model.lastError == nil)
        #expect(model.settings.callModes == [.teams: .auto, .zoom: .offer, .meet: .off, .slack: .off])
        let written = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
        #expect(written["callApps"] == nil && written["callAutoStart"] == nil && written["callOfferSeconds"] as? Int == 20)

        let rules = [CallRule(app: .teams, match: .is, text: "Daily scrum", then: .off, language: "en"), CallRule(app: .meet, match: .contains, text: "", then: .auto)]
        model.setCallRules(rules)
        #expect(model.lastError == nil && model.settings.callRules == rules)
        #expect((try json(file)["callRules"] as? [[String: String]])?.map { $0["language"] } == ["en", nil]) // only when set

        // Meeting languages spec §8: Main language takes the app out of `callLanguages`.
        model.setCallLanguage(.meet, "uk")
        model.setCallLanguage(.teams, "en")
        #expect(model.lastError == nil && model.settings.callLanguages == [.meet: "uk", .teams: "en"])
        model.setCallLanguage(.meet, nil)
        #expect(try json(file)["callLanguages"] as? [String: String] == ["Teams": "en"])
    }

    // Meet in other browsers design §8: a supported browser is in the file only while it is off, an added one always.
    @Test func aBrowserIsWrittenOnlyWhenTheFileHasToSayIt() throws {
        let file = try makeFile(#"{"sounds":false}"#)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        func written() throws -> [String: Bool]? { try json(file)["callBrowsers"] as? [String: Bool] }
        model.setBrowser("com.apple.Safari", false)
        #expect(try written() == ["com.apple.Safari": false])
        model.setBrowser("com.example.browser", true) // added
        model.setBrowser("com.apple.Safari", true)
        #expect(try written() == ["com.example.browser": true])
        model.setBrowser("com.example.browser", false)
        #expect(try written() == ["com.example.browser": false])
        model.removeBrowser("com.example.browser")
        #expect(try json(file)["callBrowsers"] == nil && json(file)["sounds"] as? Bool == false && model.lastError == nil)
    }

    // First-run wizard design §4.2: one choice for every app, and a name typed on a page that was left.
    @Test func theSetupsCallsPageWritesOneKeyAtATime() throws {
        let file = try makeFile("{}")
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        model.drafts.keep("meetingMyName", saved: "", draft: "left in Settings")
        model.saveSetupName() // nothing typed here
        #expect(try json(file).isEmpty)
        model.setCallModes(.auto)
        #expect(try json(file) as? [String: [String: String]] == ["callModes": ["Teams": "auto", "Zoom": "auto", "Meet": "auto", "Slack": "auto"]])
        model.drafts.keep(SettingsModel.setupNameDraft, saved: "", draft: "Olena")
        model.saveSetupName()
        #expect(try json(file)["meetingMyName"] as? String == "Olena" && model.settings.meetingMyName == "Olena")
        model.set("meetingMyName", "") // erased later in Settings: the old draft doesn't come back
        model.saveSetupName()
        #expect(model.settings.meetingMyName.isEmpty)
    }

    /// A rule's typed name that isn't saved is kept by the rule's place, so a change of the list takes it along.
    @Test func aRulesTypedNameGoesWithItAndEndsWithIt() throws {
        let file = try makeFile("{}")
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let model = SettingsModel(store: SettingsStore(file: file), dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        func typed() -> [String?] {
            model.settings.callRules.enumerated().map { model.drafts.draft(SettingsModel.ruleDraftKey($0, $1), saved: $1.text) }
        }
        func type(_ text: String, at index: Int) {
            let rule = model.settings.callRules[index]
            model.drafts.keep(SettingsModel.ruleDraftKey(index, rule), saved: rule.text, draft: text)
        }
        let named = CallRule(app: .teams, match: .contains, text: "Planning", then: .auto)
        let new = CallRule(app: .teams, match: .contains, text: "", then: .off)
        model.setCallRules([named, new, new])
        type("Standup", at: 1)
        type("Retro", at: 2)

        model.editCallRules { $0.swapAt(1, 2) } // two equal rules: only the typed names tell them apart
        #expect(typed() == [nil, "Retro", "Standup"])
        model.editCallRules { $0.swapAt(0, 1) }
        #expect(typed() == ["Retro", nil, "Standup"])
        model.editCallRules { $0.remove(at: 1) }
        #expect(typed() == ["Retro", "Standup"])
        #expect(model.settings.callRules == [new, new]) // typed, not saved

        // Saved, removed and added again in the same place: the old name must not come back.
        var saved = new
        saved.text = "Retro"
        model.editCallRules { $0[0] = (saved, nil) }
        #expect(model.settings.callRules == [saved, new] && typed() == [nil, "Standup"])
        model.editCallRules { $0.remove(at: 0) }
        model.editCallRules { $0.remove(at: 0) }
        model.editCallRules { $0.append((new, nil)) }
        #expect(model.settings.callRules == [new] && typed() == [nil])

        // A change that can't be written leaves the rules and the typed names as they are.
        model.setCallRules([named, new])
        type("Standup", at: 1)
        try Data("{".utf8).write(to: file)
        model.editCallRules { $0.remove(at: 0) }
        #expect(model.settings.callRules == [named, new] && typed() == [nil, "Standup"])
    }

    @Test func settingsSectionsInTheWindowsOrderAndEveryKeyOnExactlyOne() {
        #expect(SettingsModel.Section.allCases.map(\.rawValue) == [
            "General", "Hotkeys", "Dictation", "Meetings", "Engines and models", "History and privacy", "Appearance",
        ])
        #expect(SettingsModel.Section.allCases.allSatisfy { !$0.line.isEmpty })
        let keys = SettingsModel.Section.allCases.flatMap(\.keys)
        #expect(Set(keys).count == keys.count)
        // model and previewModel only fill in engines for an old file; Remember voices is in People.
        #expect(Set(keys) == Set(ShepitCore.Settings.fileKeys).subtracting(["model", "previewModel", "rememberVoices"]))
    }

    @Test func theWindowRemembersItsSections() throws {
        let defaults = testDefaults()
        let store = MeetingStore(file: FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).sqlite")) // never written
        func navigation() -> WindowNavigation {
            WindowNavigation(meetings: MeetingsModel(store: store, settings: { .defaults }, defaults: defaults),
                             people: PeopleModel(store: store, settings: { .defaults }, defaults: defaults), defaults: defaults)
        }
        #expect(navigation().section == .home)
        #expect(navigation().settingsSection == .general)
        #expect(!navigation().sidebarCollapsed)

        navigation().openSettings(.meetings)
        navigation().sidebarCollapsed = true
        let again = navigation()
        #expect(again.section == .settings && again.settingsSection == .meetings && again.sidebarCollapsed)

        defaults.set("Overlay", forKey: "settingsSection") // pages the settings review merged into others
        #expect(navigation().settingsSection == .dictation)
        defaults.set("Calls", forKey: "settingsSection")
        #expect(navigation().settingsSection == .meetings)

        defaults.set("Gone", forKey: "windowSection") // a section a later version dropped
        defaults.set("Statistics", forKey: "settingsSection")
        let unknown = navigation()
        #expect(unknown.section == .home && unknown.settingsSection == .general)
    }

    @Test func theMeetingHotkeyIsSetRefusedOnAClashAndRemoved() throws {
        let file = try makeFile(#"{"sounds": false}"#)
        let store = SettingsStore(file: file)
        store.load()
        let model = SettingsModel(store: store, dictionaryStore: DictionaryStore(file: file.deletingLastPathComponent().appending(path: "dictionary.json")))
        #expect(model.settings.hotkeyClash(model.settings.hotkey, for: "meetingHotkey") == "That is the dictation hotkey")
        // The same keys, whatever order the file lists the modifiers in.
        #expect(model.settings.hotkeyClash(Hotkey(mods: ["alt", "ctrl"], key: "d"), for: "meetingHotkey") == "That is the add-word hotkey")
        #expect(model.settings.hotkeyClash(model.settings.hotkey, for: "hotkey") == nil) // recording the same keys again
        let hotkey = Hotkey(mods: ["ctrl", "alt"], key: "m")
        #expect(model.settings.hotkeyClash(hotkey, for: "meetingHotkey") == nil)

        model.set("meetingHotkey", hotkey: hotkey)
        #expect(model.settings.meetingHotkey == hotkey)
        #expect(model.settings.hotkeyClash(hotkey, for: "hotkey") == "That is the meeting transcript hotkey")
        model.remove("meetingHotkey")
        #expect(model.lastError == nil && model.settings.meetingHotkey == nil)
        #expect(try json(file).keys.sorted() == ["sounds"])
    }
}
