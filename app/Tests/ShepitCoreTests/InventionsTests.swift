import Testing
@testable import ShepitCore

// Known bugs design §4.3.
struct InventionsTests {
    private func invented(_ text: String, terms: [String] = ["Kubernetes", "pull request", "code review", "GitHub"]) -> Bool {
        Inventions.isInvented(text, terms: terms)
    }

    @Test func aMisheardGoodbyeIsLeftOutOnlyOnItsOwn() {
        #expect(invented(" Увага на екран!") && invented("увага  на екран"))
        #expect(!invented("Увага на екран, зараз покажу.") && !invented("Увага!"))
    }

    @Test func theDictionaryReadBackIsLeftOut() {
        #expect(invented(" pull request, code review, GitHub") && invented("Pull request, code review."))
        #expect(!invented("GitHub") && !invented("code review, pull request") && !invented("pull request, GitHub"))
        #expect(!invented("pull request, code review, GitHub, і все"))
        #expect(!invented("pull request, code review", terms: [])) // the dictionary is off for meetings
    }

    /// People say these all the time, and nothing tells an invented one (§12).
    @Test(arguments: ["Дякую!", "Thank you.", "Okay", "Супер!", ""]) func shortWordsStay(text: String) {
        #expect(!invented(text))
    }
}
