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

    var panel: CallOffer.Panel? { offer.panel }
}
