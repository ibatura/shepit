import Foundation

extension AppSnapshot {
    /// The dictation status, first in the menu and on Home: "Ready — whisper.cpp large-v3-turbo".
    public var statusLine: String {
        switch state {
        case .recording: return String(localized: "Recording… (Esc to cancel)")
        case .transcribing: return String(localized: "Transcribing…")
        case .idle: break
        }
        if dictationModelMissing {
            return dictationModelPercent.map { String(localized: "Downloading the speech model… \($0)") } ?? String(localized: "The speech model isn't downloaded")
        }
        let engine = settings.engine(for: .dictation).title
        switch load {
        case .loading: return String(localized: "Loading \(engine)…")
        case .failed(let detail): return StatusText.shorten(String(localized: "Error: \(detail)"))
        case .unloaded: return String(localized: "Model unloaded — loads on next use")
        case .loaded: return String(localized: "Ready — \(engine)")
        }
    }
}

extension EngineChoice {
    /// "whisper.cpp large-v3-turbo"; engines with one model show the name alone.
    public var title: String {
        switch engine {
        case .whispercpp: "whisper.cpp \(model)"
        case .whisperkit: "WhisperKit \(model)"
        case .parakeet: "Parakeet"
        case .apple: "Apple Speech"
        }
    }
}

/// Pieces of text the menu, Home and Settings share.
public enum StatusText {
    /// "90 seconds", "5 minutes", "1 hour".
    public static func seconds(_ seconds: Int) -> String {
        seconds > 0 && seconds % 3600 == 0 ? hourCount(seconds / 3600)
            : seconds > 0 && seconds % 60 == 0 ? counted(seconds / 60, one: "1 minute", other: "\(seconds / 60) minutes") : secondCount(seconds)
    }

    /// "6 hours", "1 day", "1 week".
    public static func hours(_ hours: Int) -> String {
        hours > 0 && hours % 168 == 0 ? counted(hours / 168, one: "1 week", other: "\(hours / 168) weeks")
            : hours > 0 && hours % 24 == 0 ? dayCount(hours / 24) : hourCount(hours)
    }

    /// "30 days", "1 year".
    public static func days(_ days: Int) -> String {
        days > 0 && days % 365 == 0 ? counted(days / 365, one: "1 year", other: "\(days / 365) years") : dayCount(days)
    }

    /// "1 second", "90 seconds": always in seconds.
    public static func secondCount(_ n: Int) -> String { counted(n, one: "1 second", other: "\(n) seconds") }
    static func hourCount(_ n: Int) -> String { counted(n, one: "1 hour", other: "\(n) hours") }
    static func dayCount(_ n: Int) -> String { counted(n, one: "1 day", other: "\(n) days") }

    static let maxLine = 90

    static func shorten(_ s: String, to max: Int = maxLine) -> String {
        s.count > max ? String(s.prefix(max - 2)) + "…" : s
    }

    /// "0:09", "12:34", "1:02:03".
    public static func clock(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        let (h, m, s) = (total / 3600, total / 60 % 60, total % 60)
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }

    /// "2 phrases waiting"; nil when none wait.
    static func phrasesWaiting(_ count: Int) -> String? {
        count > 0 ? counted(count, one: "1 phrase waiting", other: "\(count) phrases waiting") : nil
    }
}
