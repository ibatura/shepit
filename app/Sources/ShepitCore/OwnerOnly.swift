import Foundation

/// Shepit's own data, readable by its owner only (meeting page design §7): folders 0700, files 0600.
public enum OwnerOnly {
    /// Makes `folder` and its missing parents 0700. A folder that exists keeps its permissions, unless `tighten` (Shepit's
    /// own data folder), which takes a looser one to 0700.
    public static func folder(_ folder: URL, tighten: Bool = false) throws {
        let manager = FileManager.default
        var isFolder: ObjCBool = false
        guard manager.fileExists(atPath: folder.path, isDirectory: &isFolder), isFolder.boolValue else {
            // Missing: made with its parents. A file in its place throws, as it did before.
            return try manager.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        }
        guard tighten, let mode = (try? manager.attributesOfItem(atPath: folder.path))?[.posixPermissions] as? Int,
              mode & 0o077 != 0 else { return }
        try? manager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
    }

    /// Writes `data` as `file`, the owner's only from its first byte: made with mode 0600, where a write and then
    /// `file(_:)` would leave it readable for a moment (a note, maybe in a looser folder the author picked). A file there
    /// is replaced and set 0600; a link in its place is refused, not followed.
    public static func create(_ file: URL, _ data: Data) throws {
        let descriptor = open(file.path, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard descriptor >= 0 else { throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno)) }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        fchmod(descriptor, 0o600) // one that was there keeps its mode through open
        try handle.write(contentsOf: data)
        try handle.close()
    }

    /// Sets `file` to 0600 after a write. Nothing for a missing file; a failure is ignored, as the write went through.
    public static func file(_ file: URL) {
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
    }
}
