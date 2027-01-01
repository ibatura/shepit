import Foundation
import Testing
@testable import ShepitCore

/// A state machine with a clock in seconds.
struct Machine {
    var offer = CallOffer()
    var settings = Settings.defaults
    var log: [CallOffer.Effect] = []

    @discardableResult mutating func send(_ event: CallOffer.Event, at seconds: Double, pointer: Bool = false) -> [CallOffer.Effect] {
        let effects = offer.handle(event, at: Date(timeIntervalSinceReferenceDate: seconds), settings: settings, pointerOnPanel: pointer)
        log += effects
        return effects
    }

    /// Teams takes the microphone at 0 and the offer is up at 3.
    mutating func teamsCall() {
        send(.took(.app(.teams), pid: 1), at: 0)
        send(.tick, at: 3)
    }

    /// Lets the seconds pass, with every look answered at once that it saw no call; when each app was looked at.
    mutating func looksThatSeeNothing(_ seconds: ClosedRange<Int>) -> [CallApp: [Int]] {
        var looks: [CallApp: [Int]] = [:]
        for second in seconds {
            for case .lookFor(let app, let browser) in send(.tick, at: Double(second)) {
                looks[app, default: []].append(second)
                send(.found(app, false, browser: browser), at: Double(second))
            }
        }
        return looks
    }

    var panel: CallOffer.Panel? { offer.panel }
}
