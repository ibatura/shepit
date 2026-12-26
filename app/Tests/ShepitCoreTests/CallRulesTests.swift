import Testing
@testable import ShepitCore

private func settings(_ change: (inout Settings) -> Void) -> Settings {
    var settings = Settings.defaults
    change(&settings)
    return settings
}

// Settings review design §7.1–7.2.
struct CallRulesTests {
    @Test func withoutCallModesEachAppsChoiceComesFromTheOldKeys() {
        func modes(_ raw: [String: Any]) -> [CallMode]? { validateSettings(raw).0.map { CallApp.allCases.map($0.callMode) } }
        #expect(modes([:]) == [.offer, .offer, .offer, .offer])
        #expect(modes(["callAutoStart": true]) == [.auto, .auto, .auto, .auto])
        #expect(modes(["callApps": ["Teams"]]) == [.offer, .off, .off, .off])
        // An old file gave a call no panel with offers off, Start automatically or not.
        #expect(modes(["callOffer": false]) == [.off, .off, .off, .off])
        #expect(modes(["callOffer": false, "callAutoStart": true]) == [.off, .off, .off, .off])
    }

    // A file older than an app reads it as Offer (Slack calls design §2.1).
    @Test func callModesWinOverTheOldKeysAndAMissingAppIsOffer() {
        let modes = validateSettings(["callModes": ["Teams": "auto", "Zoom": "offer"], "callOffer": false]).0
        #expect(modes.map { CallApp.allCases.map($0.callMode) } == [.auto, .offer, .offer, .offer])
    }

    @Test func theAppsHaveOneChoiceOnlyWhenAllHaveIt() {
        #expect(Settings.defaults.callModeForAll == .offer)
        #expect(settings { $0.callModes = [:] }.callModeForAll == .off)
        #expect(settings { $0.callModes[.slack] = .auto }.callModeForAll == nil)
    }

    @Test func theFirstMatchingRuleOfTheAppDecides() {
        let rules = settings {
            $0.callModes = [.teams: .offer, .zoom: .offer, .meet: .off]
            $0.callRules = [CallRule(app: .zoom, match: .contains, text: "scrum", then: .off),
                            CallRule(app: .teams, match: .contains, text: "Daily", then: .auto),
                            CallRule(app: .teams, match: .is, text: "daily scrum", then: .off),
                            CallRule(app: .teams, match: .contains, text: "", then: .off),
                            CallRule(app: .meet, match: .contains, text: "Sync", then: .auto)]
        }
        #expect(rules.callChoice(app: .teams, name: "Weekly sync") == .offer)
        #expect(rules.callChoice(app: .teams, name: "Team DAILY scrum") == .auto)
        #expect(rules.callChoice(app: .teams, name: nil) == .offer)
        #expect(rules.callChoice(app: .zoom, name: "Daily Scrum") == .off)
        #expect(rules.callChoice(app: .meet, name: "Sync") == .off) // Off ignores the app's rules
        let exact = settings { $0.callRules = [CallRule(app: .teams, match: .is, text: "Daily scrum", then: .auto)] }
        #expect(exact.callChoice(app: .teams, name: " daily SCRUM ") == .auto)
        #expect(exact.callChoice(app: .teams, name: "Daily scrum 2") == .offer)
        let cyrillic = settings { $0.callRules = [CallRule(app: .teams, match: .contains, text: "щоденний", then: .off)] }
        #expect(cyrillic.callChoice(app: .teams, name: "Щоденний скрам") == .off)
    }

    // Meeting languages spec §5: the first matching rule's language, then the app's, then the main one.
    @Test func aCallsLanguageComesFromItsRuleThenItsAppThenTheMainLanguage() {
        let on = settings {
            $0.meetingLanguage = "auto"
            $0.languageForEachMeeting = true
            $0.callModes = [.teams: .offer, .zoom: .offer, .meet: .off]
            $0.callLanguages = [.teams: "en", .meet: "uk"]
            $0.callRules = [CallRule(app: .zoom, match: .contains, text: "Weekly", then: .auto, language: "uk"),
                            CallRule(app: .teams, match: .contains, text: "Retro", then: .auto),
                            CallRule(app: .teams, match: .contains, text: "Sync", then: .offer, language: "uk"),
                            CallRule(app: .teams, match: .contains, text: "Retro", then: .offer, language: "auto"),
                            CallRule(app: .meet, match: .contains, text: "Sync", then: .auto, language: "en")]
        }
        #expect(on.callLanguage(app: .teams, name: "Weekly") == "en") // the app's; Zoom's rule is passed over
        #expect(on.callLanguage(app: .teams, name: "Sync with US") == "uk") // the rule's over the app's
        #expect(on.callLanguage(app: .teams, name: "Sprint retro") == "en") // the first match has none, a later one's doesn't count
        #expect(on.callLanguage(app: .teams, name: nil) == "en")
        #expect(on.callLanguage(app: .zoom, name: "Daily") == "auto") // no rule matches, no app language: the main
        #expect(on.callLanguage(app: .zoom, name: "Weekly") == "uk")
        #expect(on.callLanguage(app: .meet, name: "Sync") == "uk") // Off ignores its rules, keeps its language
        #expect(on.callLanguage(app: nil, name: "Sync") == "auto")
        var rulesOnly = on
        rulesOnly.callLanguages = [:]
        #expect(rulesOnly.callLanguage(app: .teams, name: "Weekly") == "auto")
        #expect(rulesOnly.callLanguage(app: .teams, name: nil) == "auto")
        var off = on
        off.languageForEachMeeting = false
        #expect(off.callLanguage(app: .teams, name: "Sync with US") == "auto")
        #expect(off.callLanguage(app: .meet, name: nil) == "auto")
        #expect(Settings.languageTitle("en") == "English")
    }
}
