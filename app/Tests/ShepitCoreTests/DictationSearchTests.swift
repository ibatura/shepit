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
}
