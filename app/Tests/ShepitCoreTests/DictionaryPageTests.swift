import Testing
@testable import ShepitCore

/// The Dictionary section as data (dictionary look design §4, §6).
struct DictionaryPageTests {
    private let dictionary = DictionaryFile(
        terms: ["Kubernetes", "Jira"], replace: ["кубернетіс": "Kubernetes", "джира": "Jira"], dropPhrases: ["Дякую"])

    // The page

    @Test func theHeadingsSayWhereEachGroupApplies() {
        let on = DictionaryPage(dictionary: dictionary, meetings: true).parts
        #expect(on == [
            .init(title: "Dictation and meetings", note: nil, groups: [.terms, .replace]),
            .init(title: "Dictation only", note: nil, groups: [.drop]),
        ])
        let off = DictionaryPage(dictionary: dictionary, meetings: false).parts
        #expect(off == [.init(title: "Dictation only", note: "Off for meetings", groups: [.terms, .replace, .drop])])
    }

    @Test func eachGroupCountsWhatItHasAndAnEmptyOneHasNoCount() {
        let page = DictionaryPage(dictionary: dictionary, meetings: true)
        #expect(page.terms.count == "2")
        #expect(page.replace.count == "2 rules")
        #expect(page.drop.count == "1")
        #expect(DictionaryPage(dictionary: DictionaryFile(terms: [], replace: ["a": "b"], dropPhrases: []), meetings: true).replace.count == "1 rule")
        let empty = DictionaryPage(dictionary: .empty, meetings: true)
        #expect(empty.terms.count == nil && empty.replace.count == nil && empty.drop.count == nil)
    }

    @Test func eachGroupSaysWhenItWorksAndWhichEnginesUseIt() {
        let on = DictionaryPage(dictionary: dictionary, meetings: true)
        let off = DictionaryPage(dictionary: dictionary, meetings: false)
        #expect(on.terms.engines == "Whisper only" && on.replace.engines == "Any engine" && on.drop.engines == "Any engine")
        #expect(on.terms.line.hasPrefix("Before recognition") && on.replace.line.hasPrefix("After recognition"))
        #expect(["whisper.cpp", "WhisperKit", "Apple Speech", "Parakeet", "200"].allSatisfy(on.terms.hint.contains))
        #expect(on.replace.hint.contains("meetings") && !off.replace.hint.contains("meetings"))
        #expect(on.terms == off.terms && on.drop == off.drop)
    }

    @Test func rulesAreSortedByWhatIsHeardAsFinderWould() {
        let replace = ["Бета": "B", "альфа": "A", "і": "i", "ї": "yi", "Foo": "F2", "foo": "F1", "a10": "x", "a9": "y"]
        let page = DictionaryPage(dictionary: DictionaryFile(terms: [], replace: replace, dropPhrases: []), meetings: true)
        // localizedStandardCompare never calls two different phrases equal, so the order is the same on every redraw.
        #expect(page.rules.map(\.heard) == ["a9", "a10", "foo", "Foo", "альфа", "Бета", "і", "ї"])
        #expect(page.rules.first == DictionaryPage.Rule(heard: "a9", written: "y"))
    }

    // RuleEdit

    private let jira = DictionaryPage.Rule(heard: "джира", written: "Jira")

    /// Saves the row into the fixture; what the dictionary is then.
    @discardableResult private func save(_ edit: inout RuleEdit) -> DictionaryFile {
        var file = dictionary
        edit.save { try $0(&file) }
        return file
    }

    @Test func openingARuleFillsItsFieldsAndOpeningAnotherDropsTheFirst() {
        var edit = RuleEdit()
        edit.open(jira)
        #expect(edit.row == .rule(jira) && edit.heard == "джира" && edit.written == "Jira")
        edit.written = "JIRA"
        edit.open(nil)
        #expect(edit.row == .new && edit.heard == "" && edit.written == "")
    }

    @Test func aRefusedRuleKeepsItsRowOpenWithItsOwnError() {
        var edit = RuleEdit()
        edit.open(nil)
        edit.heard = "Джира"
        edit.written = "Jira"
        var unchanged = save(&edit)
        #expect(unchanged == dictionary)
        #expect(edit.row == .new)
        #expect(edit.error == DictionaryStoreError.ruleExists("Джира").localizedDescription)
        edit.written = " "
        unchanged = save(&edit)
        #expect(unchanged == dictionary)
        #expect(edit.error == DictionaryStoreError.emptyRule.localizedDescription)
        edit.open(DictionaryPage.Rule(heard: "кубернетіс", written: "Kubernetes"))
        edit.heard = "джира" // another rule's heard phrase
        unchanged = save(&edit)
        #expect(unchanged == dictionary)
        #expect(edit.error == DictionaryStoreError.ruleExists("джира").localizedDescription)
    }

    /// Known bugs design §8: the error was there until the next Save, even with the field fixed.
    @Test(arguments: [\RuleEdit.heard, \.written]) func theNextEditTakesTheErrorAway(field: WritableKeyPath<RuleEdit, String> & Sendable) {
        var edit = RuleEdit()
        edit.open(nil)
        edit.heard = "джира"
        edit.written = "Jira"
        save(&edit)
        let same = edit[keyPath: field]
        edit[keyPath: field] = same // SwiftUI writes the same text back
        #expect(edit.error != nil)
        edit[keyPath: field] += "1"
        #expect(edit.error == nil)
    }

    @Test func savingWithNoRowOpenDoesNothing() {
        var edit = RuleEdit()
        let unchanged = save(&edit)
        #expect(unchanged == dictionary)
        #expect(edit.row == nil && edit.error == nil)
    }

    @Test func aGoodRuleIsWrittenByItsRow() throws {
        var edit = RuleEdit()
        edit.open(jira)
        edit.heard = "Джіра"
        edit.written = "JIRA"
        var saved = save(&edit)
        #expect(saved.replace == ["джіра": "JIRA", "кубернетіс": "Kubernetes"]) // the rule it was opened on is renamed
        #expect(edit.error == nil && edit.row == nil)
        edit.open(nil)
        edit.heard = "терраформ"
        edit.written = "Terraform"
        saved = save(&edit)
        #expect(saved.replace == ["джира": "Jira", "кубернетіс": "Kubernetes", "терраформ": "Terraform"])
    }

    @Test func anUnchangedRuleChangesNothingAndCloses() {
        var edit = RuleEdit()
        edit.open(jira)
        edit.heard = " Джира "
        let unchanged = save(&edit)
        #expect(unchanged == dictionary)
        #expect(edit.row == nil && edit.error == nil)
    }

    @Test func closingAndOpeningClearTheError() {
        var edit = RuleEdit()
        edit.open(nil)
        save(&edit) // both sides empty
        #expect(edit.error != nil)
        edit.close()
        #expect(edit.row == nil && edit.error == nil)
        edit.open(nil)
        save(&edit)
        edit.open(jira)
        #expect(edit.error == nil)
    }

    @Test func aRuleGoneOrChangedInTheFileClosesItsRowAndANewRowStays() {
        var edit = RuleEdit()
        edit.open(jira)
        edit.follow(dictionary)
        #expect(edit.row == .rule(jira))
        var changed = dictionary
        changed.replace["джира"] = "JIRA"
        edit.follow(changed)
        #expect(edit.row == nil)
        edit.open(jira)
        changed.replace["джира"] = nil
        edit.follow(changed)
        #expect(edit.row == nil)
        edit.open(nil)
        edit.follow(.empty)
        #expect(edit.row == .new)
    }
}
