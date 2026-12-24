import AppKit
import Testing
@testable import Shepit

// Dialogs opened from a task (AppHost: the meeting's name, Add word). No window is shown: a run loop stands in for one.
@MainActor
struct DialogsTests {
    /// Runs the main run loop as a dialog does, until `done`; long enough for a busy test run.
    private static func wait(_ mode: RunLoop.Mode = .default, until done: () -> Bool) {
        let end = Date().addingTimeInterval(20)
        while !done(), Date() < end { RunLoop.main.run(mode: mode, before: Date().addingTimeInterval(0.05)) }
    }

    /// Dictation, a transcript and the panels are tasks on the main actor: they go on while a dialog waits.
    @Test(.timeLimit(.minutes(1))) func tasksRunWhileADialogWaits() async {
        var worked = false
        let seen = await Dialogs.outsideTasks {
            Task { worked = true }
            Self.wait { worked }
            return worked
        }
        #expect(seen)
    }

    /// A second dialog (an error while the name dialog is open) opens over the first, and each gets its own answer.
    @Test(.timeLimit(.minutes(1))) func aDialogCanOpenOverAnother() async {
        var inner: Int?
        let outer = await Dialogs.outsideTasks {
            Task { inner = await Dialogs.outsideTasks { 2 } }
            Self.wait { inner != nil }
            return 1
        }
        #expect(outer == 1)
        #expect(inner == 2)
    }

    /// So do the clocks and limits: a transcript's second, a dictation's longest time, the panel's meter.
    @Test(.timeLimit(.minutes(1))) func timersRunWhileADialogWaits() async {
        var once = 0, ticks = 0
        let after = TimerBox(after: 0.01) { once += 1 }, repeating = TimerBox(repeating: 0.01) { ticks += 1 }
        // Outside the tasks, as the tests above wait for one and can run inside this loop.
        await Dialogs.outsideTasks { Self.wait(.modalPanel) { once >= 1 && ticks >= 2 } }
        after.cancel()
        repeating.cancel()
        #expect(once == 1)
        #expect(ticks >= 2)
    }
}
