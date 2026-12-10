import Foundation

/// What a log line may say of an error: its kind and code. Not its message, which can name a note (and so a meeting's
/// title) or a folder; a database's own failure keeps its message, which names only the file and SQLite's reason.
public func loggable(_ error: Error) -> String {
    if let failure = error as? SQLiteFile.Failure { return failure.description }
    let error = error as NSError
    return "\(error.domain) \(error.code)"
}
