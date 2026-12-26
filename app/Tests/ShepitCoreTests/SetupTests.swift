import Foundation
import Testing
@testable import ShepitCore

private let turbo = DownloadItem.engine(EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
private let models = [turbo, .meeting(.vad), .meeting(.diarization)]

/// A new person's Mac: no model, nothing allowed.
private func setup(_ change: (inout AppSnapshot) -> Void = { _ in }) -> Setup {
    var view = AppSnapshot()
    view.meetingModels = []
    view.microphoneNotAsked = true
    view.accessibilityGranted = false
    change(&view)
    return Setup.build(view)
}

private func ready(_ view: inout AppSnapshot) {
    view.downloaded = [EngineChoice(engine: .whispercpp, model: "large-v3-turbo")]
    view.meetingModels = MeetingModel.allCases
    view.microphoneNotAsked = false
    view.accessibilityGranted = true
}

private func download(_ bytes: Int64 = 640_000_000, _ problem: DownloadProblem? = nil, _ items: [DownloadItem] = models) -> ModelDownload {
    var download = ModelDownload(items)
    download.came(.init(received: bytes), of: items[0])
    if let problem { download.stopped(problem) }
    return download
}

// First-run wizard design §4.1, §5, §7.
struct SetupTests {
    @Test func aNewPersonsPage() {
        let page = setup()
        #expect(page.rows == [
            Setup.Row(mark: .toDo, title: "Speech model", detail: "Turns speech into text on this Mac. 1.65 GB, once",
                      button: .init(title: "Download", action: .downloadModels), waits: true),
            Setup.Row(mark: .toDo, title: "Microphone", detail: "So Shepit can hear you", button: .init(title: "Allow…", action: .grantMicrophone), waits: true),
            Setup.Row(mark: .toDo, title: "Accessibility", detail: "To put the text where the cursor is. Without it the text waits on the clipboard",
                      button: .init(title: "Allow…", action: .grantAccessibility), waits: true),
        ])
        #expect(page.next == 0)
        let all = setup(ready)
        #expect(all.rows.map(\.mark) == [.done, .done, .done])
        #expect(all.rows.map(\.detail) == ["Downloaded", "Allowed", "Allowed"])
        #expect(all.rows.allSatisfy { $0.button == nil } && all.next == nil && all.tryBlocked == nil)
    }

    @Test func theModelsRowInEachState() {
        func row(_ change: @escaping (inout AppSnapshot) -> Void) -> Setup.Row { setup(change).rows[0] }
        let running = row { $0.download = download() }
        #expect(running.detail == "640 MB of 1.65 GB" && running.mark == .toDo && !running.waits)
        #expect(running.button == .init(title: "Cancel", action: .cancelDownload))
        #expect(running.bar.map { ($0 * 100).rounded() } == 39)
        let offline = row { $0.download = download(640_000_000, .offline) }
        #expect(offline.detail == "No internet connection. 640 MB is here already" && offline.mark == .problem && offline.waits && offline.bar != nil)
        #expect(offline.button == .init(title: "Continue", action: .downloadModels))
        let full = row { $0.download = download(640_000_000, .noSpace) }
        #expect(full.detail == "Not enough space on the disk: 1.65 GB is needed" && full.bar == nil && full.button?.title == "Try again")
        // Engines and models downloads one nobody needs here: shown while it runs, its trouble isn't this row's.
        let other = DownloadItem.engine(EngineChoice(engine: .whisperkit, model: "large-v3"))
        #expect(row { $0.download = download(0, nil, [other]) }.button?.action == .cancelDownload)
        #expect(row { $0.download = download(0, .offline, [other]) }.button?.title == "Download")
        #expect(row { ready(&$0); $0.download = download(0, nil, [other]) }.mark == .done)
        let developers = row { $0.canDownload = false }
        #expect(developers.detail == "This build can't download models" && developers.button == nil && !developers.waits)
    }

    @Test func theBlueButtonIsOnTheFirstRowThatWaits() {
        #expect(setup { $0.download = download() }.next == 1) // a model on its way needs nobody
        #expect(setup { $0.download = download(); $0.microphoneNotAsked = false }.next == 2)
        #expect(setup { $0.download = download(); $0.microphoneNotAsked = false; $0.accessibilityGranted = true }.next == nil)
        #expect(setup { $0.download = download(1, .server) }.next == 0)
        #expect(setup { $0.canDownload = false }.next == 1)
        let refused = setup { ready(&$0); $0.microphoneDenied = true }
        #expect(refused.next == 1 && refused.rows[1].mark == .problem)
        #expect(refused.rows[1].detail == "Refused. Turn Shepit on in System Settings" && refused.rows[1].button == .init(title: "Open…", action: .grantMicrophone))
    }

    @Test func tryingIt() {
        #expect(setup().tryBlocked == "You can try it as soon as the model is downloaded")
        #expect(setup { $0.download = download() }.tryBlocked == "You can try it as soon as the model is downloaded")
        #expect(setup { ready(&$0); $0.microphoneNotAsked = true }.tryBlocked == "You can try it as soon as the microphone is allowed")
        #expect(setup { ready(&$0); $0.microphoneDenied = true }.tryBlocked == "You can try it as soon as the microphone is allowed")
        #expect(setup { ready(&$0); $0.meetingModels = []; $0.accessibilityGranted = false }.tryBlocked == nil) // dictation needs neither
        #expect(setup().howToTry == "Press ⌥Space, say something, and press it again. It works the same in any app.")
        let other = setup { $0.settings.mode = "hold"; $0.settings.hotkey = Hotkey(mods: ["ctrl", "cmd"], key: "f5"); $0.dictationHotkeyRefused = true }
        #expect(other.howToTry == "Hold ⌃⌘F5, say something, and let it go. It works the same in any app." && other.hotkeyProblem == "These keys can't be used: choose others here")
        #expect(setup { $0.hotkeyProblem = "cannot bind addWordHotkey" }.hotkeyProblem == nil) // Home and the menu tell of the others
    }

    @Test func itOpensByItselfOnce() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let first = FirstSetup(dataDir: dir)
        #expect(first.opensByItself(databases: dir, unfinished: true))
        #expect(!first.opensByItself(databases: dir, unfinished: false))
        for name in ["dictations", "stats", "meetings"] {
            let database = dir.appending(path: "\(name).sqlite")
            try Data().write(to: database)
            #expect(!first.opensByItself(databases: dir, unfinished: true), "\(name)") // someone uses Shepit already
            if name != "meetings" { try FileManager.default.removeItem(at: database) }
        }
        try first.write(open: true) // quit in the middle: again, whatever Shepit has made and whatever is allowed
        #expect(first.opensByItself(databases: dir, unfinished: false))
        try first.write(open: false)
        #expect(!first.opensByItself(databases: dir.appending(path: "none"), unfinished: true))
        try Data("?".utf8).write(to: dir.appending(path: "first-setup"))
        #expect(!first.opensByItself(databases: dir.appending(path: "none"), unfinished: true))
    }

    @Test func theLanguageByMacOSs() {
        #expect(Setup.language(macOS: ["en-US", "uk-UA"]) == "uk")
        #expect(Setup.language(macOS: ["uk"]) == "uk")
        #expect(Setup.language(macOS: ["en-GB", "de-DE"]) == "en")
        #expect(Setup.language(macOS: []) == "en")
    }

    @Test func unfinishedWhileDictationCantWork() {
        func unfinished(_ change: (inout AppSnapshot) -> Void) -> Bool {
            var view = AppSnapshot()
            ready(&view)
            change(&view)
            return view.setupUnfinished
        }
        #expect(!unfinished { _ in })
        #expect(unfinished { $0.downloaded = [] })
        #expect(unfinished { $0.microphoneNotAsked = true })
        // Each has a row of its own on Home, one click from the cure.
        #expect(!unfinished { $0.microphoneDenied = true; $0.accessibilityGranted = false; $0.meetingModels = [] })
    }
}
