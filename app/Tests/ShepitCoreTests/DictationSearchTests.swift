import Foundation
import Testing
@testable import ShepitCore

// Dictations look design §5: the typed text found as one phrase, regardless of case, with ’ ʼ and ' taken as one.
struct DictationSearchTests {
    /// What each find picks out of the original text.
    private func found(_ query: String, in text: String) -> [String] {
        DictationSearch.ranges(of: query, in: text).map { String(text[$0]) }
    }

    @Test func caseDoesNotCount() {
        #expect(found("звіт", in: "Звіт і ЗВІТ") == ["Звіт", "ЗВІТ"])
        #expect(found("report", in: "The Report") == ["Report"])
    }

    @Test func aFindAfterAnApostropheIsWhereItIs() {
        #expect(found("звіт", in: "м’який звіт") == ["звіт"])
        #expect(found("звіт", in: "пʼять звітів") == ["звіт"])
        #expect(found("ять", in: "п’ять") == ["ять"])
        #expect(found("звіт", in: "😀 п’ять звітів") == ["звіт"]) // an emoji is two units of UTF-16
    }

    @Test func eachApostropheFindsTheOthers() {
        #expect(found("п’ять", in: "п'ять, пʼять, п’ять") == ["п'ять", "пʼять", "п’ять"])
        #expect(found("п'ять", in: "пʼять") == ["пʼять"])
        #expect(found("п’ять", in: "П'ЯТЬ") == ["П'ЯТЬ"])
    }

    @Test func lettersWithMarksAreLettersOfTheirOwn() {
        #expect(found("мій", in: "міи").isEmpty)
        #expect(found("їжа", in: "іжа").isEmpty)
        #expect(found("й", in: "мі\u{0438}\u{0306}") == ["й"]) // й typed as и and a breve
    }

    @Test func theQueryIsOnePhraseAsTyped() {
        #expect(found("звіт готовий", in: "Звіт готовий, а звіт ще не готовий") == ["Звіт готовий"])
        #expect(found("готовий звіт", in: "Звіт готовий").isEmpty)
    }

    @Test func twoFindsInOneTextAndNoneForAnEmptyQuery() {
        #expect(found("так", in: "так, так") == ["так", "так"])
        #expect(found("", in: "так").isEmpty)
        #expect(found("  ", in: "так  так").isEmpty)
    }

    @Test func aFindIsPlacedInItsDictationAndTheStepsWrap() {
        let finds = [2, 1, 3] // each found dictation's finds, newest first
        #expect(DictationSearch.step(0, in: finds) == .init(index: 0, entry: 0, find: 0))
        #expect(DictationSearch.step(2, in: finds) == .init(index: 2, entry: 1, find: 0))
        #expect(DictationSearch.step(5, in: finds) == .init(index: 5, entry: 2, find: 2))
        #expect(DictationSearch.step(6, in: finds) == .init(index: 0, entry: 0, find: 0)) // after the last, the first
        #expect(DictationSearch.step(-1, in: finds) == .init(index: 5, entry: 2, find: 2)) // before the first, the last
        #expect(DictationSearch.step(13, in: finds) == .init(index: 1, entry: 0, find: 1))
        #expect(DictationSearch.step(2, in: [2, 0, 1]) == .init(index: 2, entry: 2, find: 0))
        #expect(DictationSearch.step(0, in: []) == nil)
    }

    private func entry(_ id: Int, _ text: String) -> DictationStore.Entry {
        .init(id: id, time: Date(timeIntervalSince1970: Double(id)), appName: nil, appBundleID: nil, text: text, words: 1)
    }

    /// Results for "звіт" with 2, 1 and 1 finds, newest first.
    private func results() -> DictationSearch.Results {
        .init(query: "звіт", found: [.init(entry: entry(3, "звіт, звіт"), finds: 2), .init(entry: entry(2, "звіт"), finds: 1),
                                     .init(entry: entry(1, "звіт"), finds: 1)])
    }

    @Test func resultsStartOnTheNewestFindAndStepBothWays() {
        var results = results()
        #expect(results.total == 4 && results.current == .init(index: 0, entry: 0, find: 0) && results.currentID == 3)
        results.step(by: -1)
        #expect(results.current == .init(index: 3, entry: 2, find: 0) && results.currentID == 1)
        results.step(by: 1)
        #expect(results.current == .init(index: 0, entry: 0, find: 0))
        var none = DictationSearch.Results(query: "звіт", found: [])
        none.step(by: 1)
        #expect(none.total == 0 && none.current == nil && none.currentID == nil)
    }

    @Test func aNewDictationWithTheTextGoesOnTopAndTheCurrentFindStaysOnItsWord() {
        var results = results()
        results.step(by: 2) // the dictation with id 2
        results.added(entry(4, "без збігів"))
        #expect(results.found.count == 3)
        results.added(entry(5, "Звіт"))
        #expect(results.found.map(\.entry.id) == [5, 3, 2, 1])
        #expect(results.current == .init(index: 3, entry: 2, find: 0) && results.currentID == 2)
    }

    @Test func aDeletedDictationLeavesAndTheCurrentFindStaysOrTheNextTakesItsPlace() {
        var results = results()
        results.step(by: 2) // id 2
        results.deleted(3) // before it
        #expect(results.current == .init(index: 0, entry: 0, find: 0) && results.currentID == 2)
        results.deleted(2) // the current one: the next takes its place
        #expect(results.currentID == 1)
        results.deleted(9) // not found: nothing changes
        #expect(results.found.map(\.entry.id) == [1])
        results.deleted(1)
        #expect(results.found.isEmpty && results.current == nil)
        var last = self.results()
        last.step(by: -1) // id 1, the last
        last.deleted(1) // the previous takes its place
        #expect(last.currentID == 2)
    }
}
