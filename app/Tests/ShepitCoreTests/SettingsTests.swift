import Foundation
import Testing
@testable import ShepitCore

struct SettingsTests {
    @Test func defaultsWhenRawIsEmpty() {
        let (settings, errors) = validateSettings([:])

        #expect(errors.isEmpty)
        #expect(settings?.mode == "toggle")
        #expect(settings?.hotkey == Hotkey(mods: ["alt"], key: "space"))
        #expect(settings?.cancelKey == "escape")
        #expect(settings?.language == "uk")
        #expect(settings?.maxRecordingSeconds == 300)
        #expect(settings?.idleUnloadMinutes == 0)
        #expect(settings?.refocusOriginalApp == true)
        #expect(settings?.restoreClipboard == true)
        #expect(settings?.sounds == true)
        #expect(settings?.stylePrompt.contains("pull request") == true)
        #expect(settings?.engines[.dictation] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        #expect(settings?.engines[.preview] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        #expect(settings?.engines[.meetings] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        #expect(settings?.launchAtLogin == true)
        #expect(settings?.typingSpeedWpm == 40)
        #expect(settings?.collectStats == true)
    }

    @Test func userValuesOverrideDefaultsAndUnknownKeysAreIgnored() {
        let (settings, errors) = validateSettings(["mode": "hold", "language": "auto", "extra": 1])

        #expect(errors.isEmpty)
        #expect(settings?.mode == "hold")
        #expect(settings?.language == "auto")
    }

    @Test func defaultsAreNotMutatedByValidation() {
        let (settings, _) = validateSettings(["hotkey": ["mods": ["cmd"], "key": "x"]])

        #expect(settings?.hotkey.mods == ["cmd"])
        #expect(Settings.defaults.hotkey.mods == ["alt"])
        #expect(Settings.defaults.overlayStyle.look == "card")
    }

    @Test func rejectsIntegerOutsideIntRangeWithoutTrapping() {
        let (settings, errors) = validateSettings(["maxRecordingSeconds": 9.223372036854776e18])

        #expect(settings == nil)
        #expect(errors == [#"settings.json: "maxRecordingSeconds" must be a whole number from 5 to 3600"#])
    }

    @Test func rejectsInvalidSettingsAndSortsErrors() {
        let (settings, errors) = validateSettings([
            "mode": "push",
            "model": 3,
            "serverPort": 80,
            "maxRecordingSeconds": 0,
            "sounds": "yes",
            "stylePrompt": false,
            "idleUnloadMinutes": -1
        ])

        #expect(settings == nil)
        #expect(errors == errors.sorted())
        #expect(errors.count == 6)
        #expect(errors.contains(#"settings.json: "mode" must be one of: toggle, hold"#))
    }

    @Test func rejectsBadHotkeyDefinitions() {
        let (_, badMods) = validateSettings(["hotkey": ["mods": ["super"], "key": "space"]])
        let (_, missingKey) = validateSettings(["hotkey": ["mods": ["alt"]]])
        let (_, wrongShape) = validateSettings(["hotkey": "alt+space"])

        #expect(badMods.contains(#"settings.json: "hotkey.mods" must be a list of: cmd, alt, ctrl, shift"#))
        #expect(missingKey.contains(#"settings.json: "hotkey.key" must be a key name like "space" or "d""#))
        #expect(wrongShape.contains(#"settings.json: "hotkey" must be an object like {"mods": ["alt"], "key": "space"}"#))
    }

    @Test func overlayDefaultsAndOverridesAreValidated() {
        let (defaults, errors) = validateSettings([:])
        #expect(errors.isEmpty)
        #expect(defaults?.overlay == true)
        #expect(defaults?.livePreview == true)
        #expect(defaults?.engines[.preview] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        #expect(defaults?.overlayStyle == .defaults)
        #expect(defaults?.overlayStyle.look == "card")

        let (custom, customErrors) = validateSettings(["overlayStyle": ["position": "top", "showTimer": false, "look": "minimal"]])
        #expect(customErrors.isEmpty)
        #expect(custom?.overlayStyle == OverlayStyle(position: "top", showTimer: false, look: "minimal"))
    }

    /// The look keys before the dictation look (dictation look design §7) are no longer read: values the old rules
    /// refused give no error now.
    @Test func overlayStyleRejectsBadValuesAndWrongShape() {
        let (_, errors) = validateSettings(["overlayStyle": [
            "opacity": 2,
            "meterColor": "red",
            "position": "left",
            "bars": 1,
            "fontSize": 40,
            "width": 100,
            "listeningText": 5,
            "showTimer": "no",
            "doneSeconds": -1,
            "look": "big"
        ]])

        #expect(errors.sorted() == [
            #"settings.json: "overlayStyle.look" must be one of: card, minimal"#,
            #"settings.json: "overlayStyle.position" must be one of: bottom, top, center"#,
            #"settings.json: "overlayStyle.showTimer" must be a boolean"#,
        ])

        let (_, wrongShape) = validateSettings(["overlayStyle": "dark"])
        #expect(wrongShape == [#"settings.json: "overlayStyle" must be an object"#])
    }

    @Test func addWordHotkeyAndMicrophoneDefaultsAndValidation() {
        let (defaults, _) = validateSettings([:])
        #expect(defaults?.addWordHotkey == Hotkey(mods: ["ctrl", "alt"], key: "d"))
        #expect(defaults?.microphone == "")

        let (valid, validErrors) = validateSettings(["addWordHotkey": ["mods": ["cmd", "shift"], "key": "w"]])
        #expect(validErrors.isEmpty)
        #expect(valid?.addWordHotkey.mods == ["cmd", "shift"])

        let (_, invalid) = validateSettings(["addWordHotkey": ["mods": ["meta"], "key": "d"]])
        #expect(invalid.contains { $0.contains("addWordHotkey.mods") })

        let (_, badMicrophone) = validateSettings(["microphone": 3])
        #expect(badMicrophone.contains(#"settings.json: "microphone" must be a string"#))
    }

    @Test func historySettingsDefaultsAndRanges() {
        let (defaults, _) = validateSettings([:])
        #expect(defaults?.saveHistory == true)
        #expect(defaults?.historyDays == 0)
        #expect(defaults?.failedAudioHours == 24)
        #expect(defaults?.historyMenuItems == 10)

        let (valid, validErrors) = validateSettings(["historyMenuItems": 0])
        #expect(validErrors.isEmpty)
        #expect(valid?.historyMenuItems == 0)

        let (_, invalid) = validateSettings(["saveHistory": "no", "historyDays": -1, "failedAudioHours": 1000])
        #expect(invalid.count == 3)
    }

    @Test func enginesDefaultFromLegacyKeys() {
        let (settings, errors) = validateSettings(["model": "large-v3-turbo", "previewModel": "large-v3"])

        #expect(errors.isEmpty)
        #expect(settings?.engines[.dictation] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        #expect(settings?.engines[.preview] == EngineChoice(engine: .whispercpp, model: "large-v3"))
        #expect(settings?.engines[.meetings] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
    }

    @Test func missingEngineTasksFallBackToTheirLegacyKeys() {
        let (settings, errors) = validateSettings([
            "model": "large-v3-turbo",
            "previewModel": "large-v3",
            "engines": ["meetings": ["engine": "whisperkit", "model": "large-v3"]]
        ])

        #expect(errors.isEmpty)
        #expect(settings?.engines[.dictation] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        #expect(settings?.engines[.preview] == EngineChoice(engine: .whispercpp, model: "large-v3"))
        #expect(settings?.engines[.meetings] == EngineChoice(engine: .whisperkit, model: "large-v3"))
    }

    @Test func enginesKeyWinsOverLegacy() {
        let (settings, errors) = validateSettings([
            "model": "not-a-model",
            "previewModel": "also-not-a-model",
            "engines": [
                "dictation": ["engine": "whisperkit", "model": "large-v3"],
                "preview": ["engine": "whispercpp", "model": "large-v3"]
            ]
        ])

        #expect(errors.isEmpty)
        #expect(settings?.engines[.dictation] == EngineChoice(engine: .whisperkit, model: "large-v3"))
        #expect(settings?.engines[.preview] == EngineChoice(engine: .whispercpp, model: "large-v3"))
    }

    @Test func engineChoicesValidateIDsModelsAndTaskNames() {
        let (_, badEngine) = validateSettings(["engines": ["dictation": ["engine": "foo"]]])
        #expect(badEngine == [#"settings.json: "engines.dictation.engine" must be one of: whisperkit, whispercpp, parakeet, apple"#])

        let (_, badModel) = validateSettings(["engines": ["dictation": ["engine": "parakeet", "model": "large-v3"]]])
        #expect(badModel == [#"settings.json: "engines.dictation.model" must be one of: parakeet-tdt-0.6b-v3"#])

        let (apple, appleErrors) = validateSettings(["engines": ["dictation": ["engine": "apple"]]])
        #expect(appleErrors.isEmpty)
        #expect(apple?.engines[.dictation] == EngineChoice(engine: .apple, model: ""))
        let (_, malformedAppleModel) = validateSettings(["engines": ["dictation": ["engine": "apple", "model": true]]])
        #expect(malformedAppleModel == [#"settings.json: "engines.dictation.model" must be one of: "#])

        let (_, unknownTask) = validateSettings(["engines": ["foo": ["engine": "whispercpp", "model": "large-v3"]]])
        #expect(unknownTask == [#"settings.json: "engines" has unknown task "foo"; allowed: dictation, preview, meetings"#])
    }

    @Test func newKeysValidateRangesAndJSONBooleansNotNumbers() {
        for speed in [9, 201] {
            let (_, errors) = validateSettings(["typingSpeedWpm": speed])
            #expect(errors.contains(#"settings.json: "typingSpeedWpm" must be a whole number from 10 to 200"#))
        }
        let (_, badLogin) = validateSettings(["launchAtLogin": 1])
        let (_, badStats) = validateSettings(["collectStats": 0])
        #expect(badLogin.contains(#"settings.json: "launchAtLogin" must be a boolean"#))
        #expect(badStats.contains(#"settings.json: "collectStats" must be a boolean"#))

        let (valid, errors) = validateSettings(["launchAtLogin": false, "collectStats": false, "typingSpeedWpm": 200])
        #expect(errors.isEmpty)
        #expect(valid?.launchAtLogin == false)
        #expect(valid?.collectStats == false)
        #expect(valid?.typingSpeedWpm == 200)
    }

    @Test func meetingDefaults() {
        let settings = validateSettings([:]).0
        #expect(settings?.meetingsFolder == "~/.local/share/dictation/meetings")
        #expect(settings?.meetingFileName == "{date} {time} {title}")
        #expect(settings?.meetingAskTitle == true)
        #expect(settings?.meetingMyName == "")
        #expect(settings?.meetingLanguage == "auto")
        #expect(settings?.meetingLineTime == "clock")
        #expect(settings?.meetingBlocksDictation == false)
        #expect(settings?.meetingDictionary == true)
    }

    @Test func meetingValuesAreAccepted() {
        let (settings, errors) = validateSettings([
            "meetingsFolder": "/Users/me/Vault/Meetings", "meetingFileName": "{year}/{date} {title}",
            "meetingAskTitle": false, "meetingMyName": "Ivan Batura", "meetingLanguage": "uk",
            "meetingBlocksDictation": true, "meetingLineTime": "both", "meetingDictionary": false,
        ])
        #expect(errors.isEmpty)
        #expect(settings?.meetingsFolder == "/Users/me/Vault/Meetings")
        #expect(settings?.meetingFileName == "{year}/{date} {title}")
        #expect(settings?.meetingAskTitle == false)
        #expect(settings?.meetingMyName == "Ivan Batura")
        #expect(settings?.meetingLanguage == "uk")
        #expect(settings?.meetingLineTime == "both")
        #expect(settings?.meetingBlocksDictation == true)
        #expect(settings?.meetingDictionary == false)
        #expect(validateSettings(["meetingsFolder": "~/Notes"]).1.isEmpty)
    }

    @Test func meetingValuesAreRejected() {
        let (settings, errors) = validateSettings([
            "meetingsFolder": "Notes/Meetings", "meetingFileName": "{date}: {room}",
            "meetingAskTitle": "yes", "meetingMyName": 3, "meetingLanguage": "de",
            "meetingBlocksDictation": 1, "meetingLineTime": "none", "meetingDictionary": "yes",
        ])
        #expect(settings == nil)
        #expect(errors == [
            #"settings.json: "meetingAskTitle" must be a boolean"#,
            #"settings.json: "meetingBlocksDictation" must be a boolean"#,
            #"settings.json: "meetingDictionary" must be a boolean"#,
            #"settings.json: "meetingFileName" has unknown placeholder {room}; allowed: {date} {time} {year} {month} {day} {hour} {minute} {weekday} {title} {app}"#,
            #"settings.json: "meetingLanguage" must be one of: uk, en, auto"#,
            #"settings.json: "meetingLineTime" must be one of: clock, start, both"#,
            #"settings.json: "meetingMyName" must be a string"#,
            #"settings.json: "meetingsFolder" must be an absolute path or start with ~/"#,
        ])
        #expect(validateSettings(["meetingsFolder": ""]).1 == [#"settings.json: "meetingsFolder" must be an absolute path or start with ~/"#])
        #expect(validateSettings(["meetingsFolder": "~"]).1.count == 1)
    }

    @Test func callDefaults() {
        let settings = validateSettings([:]).0
        #expect(settings?.callModes == [.teams: .offer, .zoom: .offer, .meet: .offer, .slack: .offer])
        #expect(settings?.callOfferSeconds == 15)
        #expect(settings?.callAutoStartSeconds == 5)
        #expect(settings?.callAutoStopSeconds == 10)
        #expect(settings?.languageForEachMeeting == false)
        #expect(settings?.callLanguages == [:])
    }

    @Test func callValuesAreAccepted() {
        let (settings, errors) = validateSettings([
            "callOffer": false, "callOfferSeconds": 0, "callAutoStart": true,
            "callAutoStartSeconds": 3, "callAutoStopSeconds": 120, "callApps": ["Zoom"],
        ])
        #expect(errors.isEmpty)
        #expect(settings?.callModes == [.teams: .off, .zoom: .off, .meet: .off, .slack: .off]) // offers off
        #expect(settings?.callOfferSeconds == 0)
        #expect(settings?.callAutoStartSeconds == 3)
        #expect(settings?.callAutoStopSeconds == 120)
        #expect(validateSettings(["callAutoStart": true, "callApps": ["Zoom"]]).0?.callModes == [.teams: .off, .zoom: .auto, .meet: .off, .slack: .off])
        #expect(validateSettings(["callOfferSeconds": 5]).0?.callOfferSeconds == 5)
        #expect(validateSettings(["callOfferSeconds": 120]).0?.callOfferSeconds == 120)
        #expect(validateSettings(["callApps": [String]()]).0?.callModes == [.teams: .off, .zoom: .off, .meet: .off, .slack: .off])
        // A pre-0.4.0 file listed its apps: Slack, not in the list, stays Off (Slack calls design §2.1).
        #expect(validateSettings(["callApps": ["Zoom", "Meet"]]).0?.callModes == [.teams: .off, .zoom: .offer, .meet: .offer, .slack: .off])
    }

    @Test func callValuesAreRejected() {
        let offer = #"settings.json: "callOfferSeconds" must be 0 or a whole number from 5 to 120"#
        for bad in [1, 4, 121, -1] { #expect(validateSettings(["callOfferSeconds": bad]).1 == [offer]) }
        let apps = #"settings.json: "callApps" must be a list of: Teams, Zoom, Meet, Slack, each at most once"#
        let badApps: [Any] = [["Webex"], ["Zoom", "Zoom"], "Zoom", [1]]
        for bad in badApps { #expect(validateSettings(["callApps": bad]).1 == [apps]) }
        #expect(validateSettings(["callOffer": 1, "callAutoStart": "yes", "callAutoStartSeconds": 2, "callAutoStopSeconds": 121]).1 == [
            #"settings.json: "callAutoStart" must be a boolean"#,
            #"settings.json: "callAutoStartSeconds" must be a whole number from 3 to 60"#,
            #"settings.json: "callAutoStopSeconds" must be a whole number from 3 to 120"#,
            #"settings.json: "callOffer" must be a boolean"#,
        ])
    }

    // Settings review design §7.2.
    @Test func callModesAndRulesAreRead() {
        let (settings, errors) = validateSettings([
            "callModes": ["Teams": "offer", "Zoom": "off", "Meet": "auto"],
            "callRules": [["app": "Teams", "match": "contains", "text": "Daily scrum", "then": "auto"],
                          ["app": "Meet", "match": "is", "text": "", "then": "off", "language": "en"]],
            "languageForEachMeeting": true, "callLanguages": ["Meet": "uk", "Teams": "en", "Slack": "auto"],
        ])
        #expect(errors.isEmpty)
        #expect(settings?.callModes == [.teams: .offer, .zoom: .off, .meet: .auto, .slack: .offer]) // a file older than Slack
        #expect(settings?.callRules == [CallRule(app: .teams, match: .contains, text: "Daily scrum", then: .auto),
                                        CallRule(app: .meet, match: .is, text: "", then: .off, language: "en")])
        #expect(settings?.languageForEachMeeting == true)
        #expect(settings?.callLanguages == [.meet: "uk", .teams: "en", .slack: "auto"])
        #expect(validateSettings(["callModes": ["Zoom": "auto"], "callApps": ["Teams"]]).0?.callModes == [.teams: .offer, .zoom: .auto, .meet: .offer, .slack: .offer]) // the old keys only without callModes
        #expect(validateSettings([:]).0?.callRules == [])
        #expect(validateSettings(["callModes": [String: String]()]).0?.callModes == [.teams: .offer, .zoom: .offer, .meet: .offer, .slack: .offer])
        #expect(validateSettings(["callModes": ["Slack": "off"]]).0?.callModes == [.teams: .offer, .zoom: .offer, .meet: .offer, .slack: .off])
    }

    @Test func callModesAndRulesAreRejected() {
        let modes = #"settings.json: "callModes" must be an object from an app (Teams, Zoom, Meet, Slack) to auto, offer or off"#
        let badModes: [Any] = [["Webex": "auto"], ["Teams": "start"], ["Teams": 1], ["Teams", "auto"], "auto"]
        for bad in badModes { #expect(validateSettings(["callModes": bad]).1 == [modes]) }
        let rules = #"settings.json: "callRules" must be a list of rules, each with app (Teams, Zoom, Meet, Slack), match (contains, is), text and then (auto, offer, off), and optionally language (uk, en, auto)"#
        let rule: [String: Any] = ["app": "Teams", "match": "contains", "text": "Daily", "then": "auto"]
        let badRules: [Any] = [rule, [rule.merging(["app": "Webex"]) { $1 }], [rule.merging(["match": "starts"]) { $1 }],
                               [rule.merging(["then": "start"]) { $1 }], [rule.merging(["text": 1]) { $1 }], [rule.filter { $0.key != "text" }], ["Teams"]]
        for bad in badRules { #expect(validateSettings(["callRules": bad]).1 == [rules]) }
    }

    // Meeting languages spec §8.
    @Test(arguments: [
        (#"{"languageForEachMeeting": "yes"}"#, #""languageForEachMeeting" must be a boolean"#),
        (#"{"callLanguages": {"Meet": "de"}}"#, #""callLanguages" must be an object from an app (Teams, Zoom, Meet, Slack) to uk, en or auto"#),
        (#"{"callLanguages": {"Skype": "uk"}}"#, #""callLanguages" must be an object from an app (Teams, Zoom, Meet, Slack) to uk, en or auto"#),
        (#"{"callBrowsers": ["com.apple.Safari"]}"#, #""callBrowsers" must be an object from a browser's bundle ID to true or false"#),
        (#"{"callBrowsers": {"com.apple.Safari": 0}}"#, #""callBrowsers" must be an object from a browser's bundle ID to true or false"#),
        (#"{"callLanguages": "uk"}"#, #""callLanguages" must be an object from an app (Teams, Zoom, Meet, Slack) to uk, en or auto"#),
        (#"{"callRules": [{"app": "Teams", "match": "contains", "text": "Sync", "then": "auto", "language": "de"}]}"#,
         #""callRules" must be a list of rules, each with app (Teams, Zoom, Meet, Slack), match (contains, is), text and then (auto, offer, off), and optionally language (uk, en, auto)"#),
    ])
    func meetingLanguageValuesAreRejected(json: String, problem: String) throws {
        let raw = try #require(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        #expect(validateSettings(raw).1 == ["settings.json: " + problem])
    }

    @Test func aHotkeyClashIgnoresModifierOrderAndCaseAndCountsTheCancelKey() {
        var settings = Settings.defaults
        settings.cancelKey = "f5"
        let addWord = settings.addWordHotkey
        #expect(settings.hotkeyClash(Hotkey(mods: addWord.mods.reversed(), key: addWord.key.uppercased()), for: "meetingHotkey")
            == "That is the add-word hotkey")
        #expect(settings.hotkeyClash(Hotkey(mods: [], key: "F5"), for: "meetingHotkey") == "That is the cancel key")
        #expect(settings.hotkeyClash(Hotkey(mods: [], key: "f5"), for: "cancelKey") == nil) // recording the same key again
    }

    @Test func appearanceAndMeetingHotkeyDefaults() {
        let settings = validateSettings([:]).0
        #expect(settings?.theme == "system")
        #expect(settings?.interfaceLanguage == "system")
        #expect(settings?.accentColor == .system)
        #expect(settings?.meetingHotkey == nil)
    }

    @Test func rememberVoicesIsOffByDefaultAndABoolean() {
        #expect(validateSettings([:]).0?.rememberVoices == false)
        #expect(validateSettings(["rememberVoices": true]).0?.rememberVoices == true)
        #expect(validateSettings(["rememberVoices": "yes"]).1 == [#"settings.json: "rememberVoices" must be a boolean"#])
    }

    @Test func appearanceAndMeetingHotkeyValuesAreAccepted() {
        for theme in ["system", "light", "dark"] { #expect(validateSettings(["theme": theme]).0?.theme == theme) }
        for language in InterfaceLanguage.allCases.map(\.rawValue) {
            #expect(validateSettings(["interfaceLanguage": language]).0?.interfaceLanguage == language)
        }
        #expect(ShepitCore.Settings.interfaceLanguages.map(\.value) == InterfaceLanguage.allCases.map(\.rawValue))
        for color in AccentColor.allCases { #expect(validateSettings(["accentColor": color.rawValue]).0?.accentColor == color) }
        #expect(AccentColor.allCases.map(\.rawValue) == ["system", "blue", "purple", "pink", "red", "orange", "yellow", "green", "graphite"])
        // The shown names, apart from what settings.json keeps (interface language design §5.2).
        #expect(AccentColor.allCases.map(\.title) == ["Same as macOS"] + AccentColor.allCases.dropFirst().map(\.rawValue.capitalized))
        #expect(CallRule.Match.allCases.map(\.title) == CallRule.Match.allCases.map(\.rawValue))
        let hotkey: [String: Any] = ["mods": ["ctrl", "alt"], "key": "m"]
        #expect(validateSettings(["meetingHotkey": hotkey]).0?.meetingHotkey == Hotkey(mods: ["ctrl", "alt"], key: "m"))
        let (settings, errors) = validateSettings(["meetingHotkey": NSNull()])
        #expect(errors.isEmpty && settings != nil && settings?.meetingHotkey == nil)
    }

    @Test func everyAccentColourButSystemHasItsMacOSNumber() {
        #expect(AccentColor.system.code == nil)
        let codes = AccentColor.allCases.dropFirst().map(\.code)
        #expect(codes == [4, 5, 6, 0, 1, 2, 3, -1])
    }

    @Test func appearanceAndMeetingHotkeyValuesAreRejected() {
        #expect(validateSettings(["theme": "sepia", "accentColor": "#FF0000", "meetingHotkey": "m", "interfaceLanguage": "fr"]).1 == [
            #"settings.json: "accentColor" must be one of: system, blue, purple, pink, red, orange, yellow, green, graphite"#,
            #"settings.json: "interfaceLanguage" must be one of: system, en, uk"#,
            #"settings.json: "meetingHotkey" must be an object like {"mods": ["alt"], "key": "space"}"#,
            #"settings.json: "theme" must be one of: system, light, dark"#,
        ])
        #expect(validateSettings(["meetingHotkey": ["mods": ["hyper"], "key": "m"]]).1 == [
            #"settings.json: "meetingHotkey.mods" must be a list of: cmd, alt, ctrl, shift"#,
        ])
    }

    @Test func databasesFolderIsTheDataFolderUnlessSet() {
        let home = URL(fileURLWithPath: "/Users/me", isDirectory: true)
        let settings = validateSettings([:]).0
        #expect(settings?.databasesFolder == "~/.local/share/dictation")
        #expect(settings?.databasesFolderURL(home: home).path == "/Users/me/.local/share/dictation")
        #expect(validateSettings(["databasesFolder": "/Volumes/Data/Shepit"]).0?.databasesFolderURL(home: home).path == "/Volumes/Data/Shepit")
        #expect(validateSettings(["databasesFolder": "Data"]).1 == [#"settings.json: "databasesFolder" must be an absolute path or start with ~/"#])
    }

    @Test func meetingsFolderExpandsTildeAndMyNameFallsBackToTheAccountName() {
        var settings = Settings.defaults
        let home = URL(fileURLWithPath: "/Users/me", isDirectory: true)
        #expect(settings.meetingsFolderURL(home: home).path == "/Users/me/.local/share/dictation/meetings")
        settings.meetingsFolder = "/Volumes/Notes/Meetings"
        #expect(settings.meetingsFolderURL(home: home).path == "/Volumes/Notes/Meetings")
        #expect(settings.myName(fullName: "Ivan Batura") == "Ivan Batura")
        settings.meetingMyName = "  Іван  "
        #expect(settings.myName(fullName: "Ivan Batura") == "Іван")
        settings.meetingMyName = "Іван\n Батура"
        #expect(settings.myName(fullName: "Ivan Batura") == "Іван Батура") // one line, as the headers write it
        settings.meetingMyName = " "
        #expect(settings.myName(fullName: "") == "Me")
    }

    @Test func liveDraftNeedsTheSettingAndTheCard() {
        var settings = Settings.defaults
        #expect(settings.liveDraft)
        settings.overlayStyle.look = "minimal"
        #expect(!settings.liveDraft)
        settings.overlayStyle.look = "card"
        settings.livePreview = false
        #expect(!settings.liveDraft)
    }

    /// A file from before the dictation look, with every one of its 15 look keys: it loads as it is, with the card.
    @Test func anOldOverlayStyleStillLoads() {
        let (settings, errors) = validateSettings(["overlayStyle": [
            "position": "top", "width": 560, "opacity": 0.88, "backgroundColor": "#141414", "textColor": "#FFFFFF",
            "fontSize": 14, "listeningText": "Слухаю", "transcribingText": "Розпізнаю…", "doneText": "Готово",
            "showTimer": false, "showMeter": true, "meterColor": "#FF4D4D", "bars": 10, "doneSeconds": 1.0, "messageSeconds": 2.5,
        ]])
        #expect(errors.isEmpty)
        #expect(settings?.overlayStyle == OverlayStyle(position: "top", showTimer: false, look: "card"))
    }

    /// `serverPort` was the old whisper-server's port; nothing reads it now, and a file that still has it loads.
    @Test func aFileWithTheDroppedServerPortLoads() {
        let (settings, errors) = validateSettings(["serverPort": 99999])

        #expect(errors.isEmpty)
        #expect(settings != nil)
    }

    @Test func realUserSettingsFileLoadsAndUnknownKeysAreIgnored() throws {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let exampleURL = repoRoot.appending(path: "examples/settings.json")
        var raw = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: exampleURL)) as? [String: Any])
        raw["foo"] = 1

        #expect(raw["launchAtLogin"] as? Bool == true)
        #expect(raw["typingSpeedWpm"] as? Int == 40)
        #expect(raw["collectStats"] as? Bool == true)
        #expect((raw["engines"] as? [String: [String: String]])?["dictation"] == ["engine": "whispercpp", "model": "large-v3-turbo"])
        #expect((raw["engines"] as? [String: [String: String]])?["preview"] == ["engine": "whispercpp", "model": "large-v3-turbo"])
        #expect((raw["engines"] as? [String: [String: String]])?["meetings"] == ["engine": "whispercpp", "model": "large-v3-turbo"])

        let (settings, errors) = validateSettings(raw)
        #expect(errors.isEmpty)
        #expect(settings?.overlayStyle.look == "card")
        #expect(settings?.engines[.dictation] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        #expect(settings?.engines[.preview] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        #expect(settings?.engines[.meetings] == EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
        #expect(settings?.launchAtLogin == true)
        #expect(settings?.typingSpeedWpm == 40)
        #expect(settings?.collectStats == true)
        #expect(settings?.meetingHotkey == Hotkey(mods: ["ctrl", "alt"], key: "m"))
        #expect(raw["meetingDictionary"] as? Bool == true)
        #expect(settings?.meetingDictionary == true)
        #expect(settings.map { s in CallApp.allCases.map { s.callMode(for: $0) } } == [.offer, .offer, .offer, .offer])
        #expect(settings?.callChoice(app: .teams, name: "Daily Scrum — team") == .auto)
        #expect(raw["languageForEachMeeting"] as? Bool == false && raw["callLanguages"] as? [String: String] == [:])
        #expect(settings?.languageForEachMeeting == false && settings?.callLanguages == [:])
    }
}
