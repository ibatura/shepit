import AppKit
import Testing
@testable import Shepit

// Dialogs opened from a task (AppHost: the meeting's name, Add word). No window is shown: a run loop stands in for one.
@MainActor
struct DialogsTests {
    /// Dictation, a transcript and the panels are tasks on the main actor: they go on while a dialog waits.
    @Test(.timeLimit(.minutes(1))) func tasksRunWhileADialogWaits() async {
        var worked = false
        let seen = await Dialogs.outsideTasks {
            Task { worked = true }
            let end = Date().addingTimeInterval(2)
            while !worked, Date() < end { RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05)) }
            return worked
        }
        #expect(seen)
    }

    /// A second dialog (an error while the name dialog is open) opens over the first, and each gets its own answer.
    @Test(.timeLimit(.minutes(1))) func aDialogCanOpenOverAnother() async {
        var inner: Int?
        let outer = await Dialogs.outsideTasks {
            Task { inner = await Dialogs.outsideTasks { 2 } }
            let end = Date().addingTimeInterval(2)
            while inner == nil, Date() < end { RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05)) }
            return 1
        }
        #expect(outer == 1)
        #expect(inner == 2)
    }
}
