import Testing
@testable import ShepitCore

struct CountedTests {
    @Test(arguments: [(0, "0 meetings"), (1, "1 meeting"), (2, "2 meetings"), (21, "21 meetings")])
    func oneAndTheRest(count: Int, text: String) {
        #expect(counted(count, one: "1 meeting", other: "\(count) meetings") == text)
    }
}
