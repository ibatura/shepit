import Foundation
import Testing
@testable import ShepitCore

// The end-of-branch security review of `meeting-page`: no note's name or folder in the system log.
struct LoggableTests {
    @Test func aLogLineNamesNoNoteOrFolder() {
        let path = "/Users/someone/Notes/2026-12-08 Weekly sync with Olena.md"
        let notChanged = MeetingStore.NoteNotChanged(path: path, reason: "it was edited")
        #expect(!loggable(notChanged).contains("Weekly") && loggable(notChanged).contains("NoteNotChanged"))
        let missing = CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: path])
        #expect(loggable(missing) == "NSCocoaErrorDomain 4")
        #expect(loggable(SQLiteFile.Failure(description: "meetings.sqlite: database is locked")) == "meetings.sqlite: database is locked")
    }
}
