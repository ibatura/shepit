import Foundation
import Testing
@testable import Shepit

// When the call panel's countdowns wait for the pointer.
struct PointerHoldTests {
    private let card = CGRect(x: 100, y: 100, width: 320, height: 90)
    private let on = CGPoint(x: 200, y: 150), near = CGPoint(x: 200, y: 90), far = CGPoint(x: 200, y: 20)

    /// The pointer on its way to a button holds the last second; one that has left the card doesn't, however near it stays.
    @Test func itHoldsOnTheWayToTheCardAndNotOnTheWayFromIt() {
        var hold = PointerHold()
        let path = [(far, false), (near, true), (on, true), (near, false), (near, false), (on, true), (far, false), (near, true)]
        for (i, (pointer, holds)) in path.enumerated() {
            let now = hold.holds(pointer, card: card)
            #expect(now == holds, "step \(i)")
        }
    }
}
