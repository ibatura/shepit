import AppKit

/// Dialogs of their own, not sheets on the window: the meeting's name, Add word, an error, Quit during a transcript.
@MainActor
extension NSAlert {
    /// Runs the dialog in front of every app, and keeps it there. macOS can refuse `activate`, and puts a modal dialog
    /// among the ordinary windows once another app is active: the name dialog then sat unseen behind the app in front,
    /// and Shepit seemed to hang (the author, 2026-12-24).
    func runInFront() -> NSApplication.ModalResponse {
        NSApp.activate(ignoringOtherApps: true) // as MainWindow.show
        let window = window
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary] // also over a call in full screen
        // From inside the dialog's own loop: runModal sets the level itself as it starts.
        RunLoop.main.perform(inModes: [.modalPanel]) {
            MainActor.assumeIsolated { Dialogs.raise(window) }
        }
        return runModal()
    }

    /// The same for a dialog opened from a task, with the rest of Shepit working under it.
    func ask() async -> NSApplication.ModalResponse {
        await Dialogs.outsideTasks { self.runInFront() }
    }
}

@MainActor
enum Dialogs {
    /// Runs `work`, which waits in a run loop of its own, as a dialog does. Called straight from a task it would hold the
    /// main actor until it ends: no dictation, no transcript, no panel until the dialog is answered.
    static func outsideTasks<T: Sendable>(_ work: @escaping @MainActor () -> T) async -> T {
        await withCheckedContinuation { done in
            RunLoop.main.perform(inModes: [.default, .modalPanel]) { // not while a menu is open
                MainActor.assumeIsolated { done.resume(returning: work()) }
            }
        }
    }

    /// Brings the dialog that waits for an answer to the front; false when there is none.
    @discardableResult static func showOpen() -> Bool {
        guard let window = NSApp.modalWindow else { return false }
        NSApp.activate(ignoringOtherApps: true)
        raise(window)
        return true
    }

    fileprivate static func raise(_ window: NSWindow) {
        window.level = .floating
        window.orderFrontRegardless()
    }
}
