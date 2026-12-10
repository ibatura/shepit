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

    /// Sets `file` to 0600 after a write. Nothing for a missing file; a failure is ignored, as the write went through.
    public static func file(_ file: URL) {
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
    }
}
