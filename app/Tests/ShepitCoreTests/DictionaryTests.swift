import Foundation
import Testing
@testable import ShepitCore

// Ported case-for-case from tests/test_dictionary.lua.
struct DictionaryTests {
    private func replace(_ text: String, _ rules: [String: String]) -> String {
        DictionaryRules.applyReplacements(text, rules).text
    }

    // estimateTokens / buildPrompt

    @Test func estimateTokensCountsASCIIAndNonASCIIWordsDifferently() {
        #expect(DictionaryRules.estimateTokens("Hello world") == 3)
        #expect(DictionaryRules.estimateTokens("Привіт world") == 4.5)
        #expect(DictionaryRules.estimateTokens("") == 0)
    }

    @Test func buildPromptJoinsStyleAndTerms() {
        #expect(DictionaryRules.buildPrompt(style: "Стиль.", terms: ["Kubernetes", "pull request"], maxTokens: 200)
            == "Стиль. Kubernetes, pull request")
    }

    @Test func buildPromptWithEmptyStyleOrNoTerms() {
        #expect(DictionaryRules.buildPrompt(style: "", terms: ["A", "B"], maxTokens: 200) == "A, B")
        #expect(DictionaryRules.buildPrompt(style: "Стиль.", terms: [], maxTokens: 200) == "Стиль.")
        #expect(DictionaryRules.buildPrompt(style: "", terms: [], maxTokens: 200) == "")
    }

    @Test func buildPromptDropsTermsFromTheEndWhenOverBudget() {
        // style 3 + one 1.5 + two 1.5 = 6 fits; three would make 7.5
        #expect(DictionaryRules.buildPrompt(style: "Слово", terms: ["one", "two", "three"], maxTokens: 6) == "Слово one, two")
    }

    @Test func buildPromptStopsAtFirstTermThatDoesNotFit() {
        #expect(DictionaryRules.buildPrompt(style: "Слово", terms: ["one", "довгий термін", "x"], maxTokens: 6) == "Слово one")
    }

    // The Dictionary section dims the terms past this count (Dictations and Dictionary design §6).
    @Test func fittingTermsCountsWhatThePromptTakes() {
        #expect(DictionaryRules.fittingTerms(style: "Слово", terms: ["one", "two", "three"], maxTokens: 6) == 2)
        #expect(DictionaryRules.fittingTerms(style: "", terms: ["one", "two", "three"], maxTokens: 6) == 3)
        #expect(DictionaryRules.fittingTerms(style: "", terms: [], maxTokens: 6) == 0)
    }

    @Test func aTermLongerThanTheWholeLimitStopsTheCount() {
        #expect(DictionaryRules.fittingTerms(style: "", terms: ["one two three four five", "x"], maxTokens: 6) == 0)
        #expect(DictionaryRules.buildPrompt(style: "", terms: ["one two three four five", "x"], maxTokens: 6) == "")
        #expect(DictionaryRules.fittingTerms(style: "Слово", terms: ["one", "довгий термін", "x"], maxTokens: 6) == 1)
    }

    // applyReplacements

    @Test func replacesCaseInsensitivelyCyrillicIncludedValueVerbatim() {
        #expect(replace("Відкрив Пул Реквест сьогодні", ["пул реквест": "pull request"]) == "Відкрив pull request сьогодні")
    }

    @Test func matchesWholeWordsOnly() {
        #expect(replace("пул і пулемет", ["пул": "pool"]) == "pool і пулемет")
    }

    @Test func apostropheCountsAsPartOfAWord() {
        #expect(replace("з'їв з’їв зʼїв їв", ["їв": "X"]) == "з'їв з’їв зʼїв X")
    }

    @Test func matchesNextToGuillemetsPunctuationAndEmoji() {
        #expect(replace("«Кубернетіс», кубернетіс🙂 (кубернетіс).", ["кубернетіс": "Kubernetes"])
            == "«Kubernetes», Kubernetes🙂 (Kubernetes).")
    }

    @Test func longestKeyWinsAtAPosition() {
        #expect(replace("пул реквест і пул", ["пул": "pool", "пул реквест": "pull request"]) == "pull request і pool")
    }

    @Test func outputOfOneRuleIsNotReMatchedByAnother() {
        #expect(replace("пул реквест", ["пул реквест": "pull request", "pull": "XX"]) == "pull request")
    }

    @Test func emptyKeysAreIgnoredAndEmptyReplaceTableIsANoOp() {
        #expect(replace("текст", ["": "X"]) == "текст")
        #expect(replace("текст", [:]) == "текст")
    }

    // Swift strings can't hold invalid UTF-8 (decoding turns it into U+FFFD), so the Lua
    // "invalid UTF-8 does not crash" case checks replacement characters instead.
    @Test func replacementCharactersDoNotBreakMatching() {
        #expect(replace("пул \u{FFFD}\u{FFFD} пул", ["пул": "pool"]) == "pool \u{FFFD}\u{FFFD} pool")
    }

    @Test func firedTermsListEveryMatch() {
        let result = DictionaryRules.applyReplacements("пул і кубер і пул", ["пул": "pool", "кубер": "Kuber", "x": "y"])
        #expect(result.fired == ["pool", "Kuber", "pool"])
    }

    /// Known bugs design §8: a rule's word in small letters took a sentence's capital away.
    @Test(arguments: [
        ("Коміт готовий. Коміт тут! Коміт? Коміт… Коміт", "Commit готовий. Commit тут! Commit? Commit… Commit"),
        ("«Коміт» готовий", "«Commit» готовий"), ("Роблю Коміт, потім коміт", "Роблю commit, потім commit"), ("коміт. коміт", "commit. commit"),
        ("Гітхаб упав. Айфон теж", "GitHub упав. iPhone теж"), ("Пул реквест відкрито", "Pull request відкрито"),
    ]) func aSentenceKeepsItsCapital(text: String, result: String) {
        let rules = ["коміт": "commit", "гітхаб": "GitHub", "айфон": "iPhone", "пул реквест": "pull request"]
        #expect(replace(text, rules) == result)
        #expect(DictionaryRules.applyReplacements(text, rules).fired.allSatisfy(rules.values.contains)) // as the rule has it
    }

    /// Known bugs design §8: only a hand edit of the file makes these.
    @Test func aHandEditedFileHasEachTermOnceAndTwinRulesAreOne() throws {
        let (dictionary, errors) = validateDictionary(["terms": ["GitHub", "Jira", "GitHub"], "dropPhrases": ["а", "а"]])
        #expect(errors.isEmpty && dictionary?.terms == ["GitHub", "Jira"] && dictionary?.dropPhrases == ["а"])
        let twins = DictionaryFile(terms: [], replace: ["Foo": "Bar", "foo": "Baz", "x": "y"], dropPhrases: [])
        var edited = twins
        try edited.setRule(heard: "Foo", written: "Qux", replacing: "Foo")
        #expect(edited.replace == ["foo": "Qux", "x": "y"])
        edited = twins
        try edited.setRule(heard: "fool", written: "Bar", replacing: "Foo") // another phrase now: the twin stays
        #expect(edited.replace == ["fool": "Bar", "foo": "Baz", "x": "y"])
        #expect(throws: DictionaryStoreError.ruleExists("X")) { try edited.setRule(heard: "X", written: "z", replacing: "foo") }
        #expect(throws: DictionaryStoreError.ruleExists("foo")) { try edited.setRule(heard: "foo", written: "z") }
    }

    // stripHallucinations

    @Test func dropsOutputThatIsEntirelyAKnownPhrase() {
        #expect(DictionaryRules.stripHallucinations("Дякую за перегляд!", extra: []) == "")
        #expect(DictionaryRules.stripHallucinations("  thanks for watching.  ", extra: []) == "")
    }

    @Test func dropsAKnownPhraseAsTheFinalSentenceOnly() {
        #expect(DictionaryRules.stripHallucinations("Зробив деплой. Дякую за перегляд!", extra: []) == "Зробив деплой.")
        #expect(DictionaryRules.stripHallucinations("Дякую за перегляд! Зробив деплой.", extra: [])
            == "Дякую за перегляд! Зробив деплой.")
    }

    @Test func dropsPhrasePrefixesLikeSubtitlesMadeByCommunity() {
        #expect(DictionaryRules.stripHallucinations("Готово. Субтитри зроблено спільнотою Amara.org", extra: []) == "Готово.")
    }

    @Test func dropsRepeatedTrailingHallucinationsAndEllipsisSeparatedOnes() {
        #expect(DictionaryRules.stripHallucinations("Готово… Дякую за перегляд! Дякую за перегляд!", extra: []) == "Готово…")
    }

    @Test func usesExtraPhrasesFromTheDictionary() {
        #expect(DictionaryRules.stripHallucinations("Текст. Бла бла.", extra: ["бла бла"]) == "Текст.")
    }

    @Test func removesBlankAudioStyleTags() {
        #expect(DictionaryRules.stripHallucinations("[BLANK_AUDIO]", extra: []) == "")
        #expect(DictionaryRules.stripHallucinations("Привіт [MUSIC] світ", extra: []) == "Привіт  світ")
    }

    // process

    @Test func processStripsReplacesAndTidiesWhitespace() {
        let dict = DictionaryFile(terms: [], replace: ["гіт хаб": "GitHub"], dropPhrases: [])
        #expect(DictionaryRules.process("  Запушив у гіт хаб [BLANK_AUDIO]  зміни. Дякую за перегляд! ", dict).text
            == "Запушив у GitHub зміни.")
    }

    @Test func processToleratesEmptyDictionary() {
        #expect(DictionaryRules.process(" текст ", .empty).text == "текст")
    }

    // validateDictionary (from tests/test_config.lua)

    @Test func dictionaryDefaultsToEmptyListsAndMaps() {
        let (dict, errors) = validateDictionary([:])
        #expect(errors.isEmpty)
        #expect(dict == .empty)
    }

    @Test func dictionaryAcceptsValidContent() {
        let (dict, errors) = validateDictionary(["terms": ["Kubernetes"], "replace": ["пул": "pool"], "dropPhrases": ["бла"]])
        #expect(errors.isEmpty)
        #expect(dict == DictionaryFile(terms: ["Kubernetes"], replace: ["пул": "pool"], dropPhrases: ["бла"]))
    }

    @Test func dictionaryRejectsWrongShapes() {
        let (dict, errors) = validateDictionary(["terms": [1], "replace": ["a": 2], "dropPhrases": "x"])
        #expect(dict == nil)
        #expect(errors == [
            #"dictionary.json: "terms" must be a list of strings"#,
            #"dictionary.json: "dropPhrases" must be a list of strings"#,
            #"dictionary.json: "replace" must map strings to strings"#
        ])
    }

    // MeetingDictionary (dictionary look design §5)

    private let dictionary = DictionaryFile(terms: ["Kubernetes", "Jira"], replace: ["кубернетіс": "Kubernetes"], dropPhrases: ["Дякую"])

    private func request(_ meeting: MeetingDictionary) -> TranscriptionRequest {
        meeting.apply(to: TranscriptionRequest(samples: [], language: .auto, prompt: "style, terms", wantSegments: true, englishPrompt: "terms"))
    }

    private func finish(_ meeting: MeetingDictionary, _ segments: [String]) -> Transcript {
        meeting.finish(Transcript(text: segments.joined(separator: " "),
                                  segments: segments.map { Segment(text: $0, start: 0, end: 1) }, detectedLanguage: nil))
    }

    @Test func aMeetingWithTheSwitchOnGetsDictationsPromptForEachPart() {
        let request = request(MeetingDictionary(dictionary, on: true))
        #expect(request.prompt(for: "uk") == "style, terms")
        #expect(request.prompt(for: "en") == "terms")
    }

    @Test func aMeetingWithTheSwitchOffGetsNoPromptForAnyPart() {
        let request = request(MeetingDictionary(dictionary, on: false))
        #expect(request.prompt == "")
        #expect(request.englishPrompt == "") // nil would fall back to `prompt` (TranscriptionRequest.prompt(for:))
    }

    @Test func replaceRulesFireInAMeetingOnlyWithTheSwitchOn() {
        let segments = ["Деплой у кубернетіс.", "Добре."]
        let on = finish(MeetingDictionary(dictionary, on: true), segments)
        #expect(on.segments.map(\.text) == ["Деплой у Kubernetes.", "Добре."])
        #expect(on.text == "Деплой у Kubernetes. Добре.")
        let off = finish(MeetingDictionary(dictionary, on: false), segments)
        #expect(off.segments.map(\.text) == segments)
        #expect(off.text == "Деплой у кубернетіс. Добре.")
    }

    @Test func aMeetingDropsTheBuiltInPhrasesWithTheSwitchOnOrOff() {
        for on in [true, false] {
            #expect(finish(MeetingDictionary(dictionary, on: on), ["Добре. Дякую за перегляд!"]).segments.map(\.text) == ["Добре."])
        }
    }

    @Test func theUsersDropPhrasesApplyToDictationButNotToMeetings() {
        let text = "Добре. Дякую за допомогу."
        #expect(finish(MeetingDictionary(dictionary, on: true), [text]).segments.map(\.text) == [text])
        #expect(DictionaryRules.process(text, dictionary).text == "Добре.")
    }
}
