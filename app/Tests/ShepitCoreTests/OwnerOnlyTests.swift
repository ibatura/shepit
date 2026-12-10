import Foundation
import Testing
@testable import ShepitCore

/// A file's or folder's permission bits, nil when it is missing.
func permissions(_ url: URL) -> Int? {
    (try? FileManager.default.attributesOfItem(atPath: url.path))?[.posixPermissions] as? Int
}

// Meeting page design §7: Shepit's own data, the owner's only.
struct OwnerOnlyTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "owner-only-\(UUID().uuidString)", directoryHint: .isDirectory)

    private func make(_ url: URL, _ mode: Int, folder: Bool = false) throws {
        if folder {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        } else {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data("x".utf8).write(to: url)
        }
        try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: url.path)
    }

    @Test func aFolderShepitMakesIsTheOwnersOnlyWithItsParents() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try OwnerOnly.folder(root.appending(path: "a/b", directoryHint: .isDirectory))
        #expect(permissions(root) == 0o700)
        #expect(permissions(root.appending(path: "a")) == 0o700)
        #expect(permissions(root.appending(path: "a/b")) == 0o700)
    }

    @Test func aFolderThatExistsKeepsItsOwnUnlessTightened() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try make(root, 0o755, folder: true)
        try OwnerOnly.folder(root)
        #expect(permissions(root) == 0o755)
        try OwnerOnly.folder(root, tighten: true)
        #expect(permissions(root) == 0o700)
        let file = root.appending(path: "f")
        try make(file, 0o644)
        #expect(throws: (any Error).self) { try OwnerOnly.folder(file) } // a file where the folder should be
    }

    @Test func aFileBecomesTheOwnersOnly() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appending(path: "f")
        try make(file, 0o644)
        OwnerOnly.file(file)
        #expect(permissions(file) == 0o600)
        OwnerOnly.file(file)
        #expect(permissions(file) == 0o600)
        OwnerOnly.file(root.appending(path: "missing")) // nothing, no error
        #expect(permissions(root.appending(path: "missing")) == nil)
    }

    @Test func aFileMadeTheOwnersOnlyFromItsFirstByte() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = root.appending(path: "n.md")
        try OwnerOnly.create(file, Data("new".utf8))
        #expect(permissions(file) == 0o600)
        #expect(try String(contentsOf: file, encoding: .utf8) == "new")
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path)
        try OwnerOnly.create(file, Data("again".utf8)) // one that was there: replaced and set
        #expect(permissions(file) == 0o600)
        #expect(try String(contentsOf: file, encoding: .utf8) == "again")
        let elsewhere = root.appending(path: "elsewhere.md"), link = root.appending(path: "link.md")
        try Data("theirs".utf8).write(to: elsewhere)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: elsewhere)
        #expect(throws: (any Error).self) { try OwnerOnly.create(link, Data("x".utf8)) } // a link: refused, not followed
        #expect(try String(contentsOf: elsewhere, encoding: .utf8) == "theirs")
    }

    @Test func aNoteShepitWritesIsTheOwnersOnlyAlsoWhenMadeAgainMidCall() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let note = root.appending(path: "meetings/m.md")
        let writer = NoteWriter(file: note, frontMatter: "---\ntags: [transcript]\n---\n")
        try writer.create()
        #expect(permissions(root.appending(path: "meetings")) == 0o700)
        #expect(permissions(note) == 0o600)
        try FileManager.default.removeItem(at: note) // deleted mid-call
        try writer.append("[Me] 2026-07-31 10:00:01\nhi\n")
        #expect(permissions(note) == 0o600)
    }

    @Test func aChangeKeepsANotesOwnPermissions() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let note = root.appending(path: "n.md")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try Data("---\ndate: 2026-07-31\ntime: \"10:00\"\n---\n[Me] 2026-07-31 10:00:01\nhi\n\n[Person 1] 2026-07-31 10:00:03\nyes\n".utf8)
            .write(to: note)
        OwnerOnly.file(note)
        let store = MeetingStore(file: root.appending(path: "meetings.sqlite"))
        let id = try #require(try store.add(note: note, you: "Me"))
        let meeting = try #require(try store.meeting(id))
        try store.change([meeting]) { try store.setName(meeting.id, person: "Person 1", to: "Olena") }
        #expect(try String(contentsOf: note, encoding: .utf8).contains("[Olena]"))
        #expect(permissions(note) == 0o600)
    }
}
