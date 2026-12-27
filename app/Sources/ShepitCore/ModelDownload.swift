import Foundation

/// A model that can be downloaded: a recognition model, or a meeting model (voice or speaker detection).
public enum DownloadItem: Hashable, Sendable {
    case engine(EngineChoice)
    case meeting(MeetingModel)

    public var title: String {
        switch self {
        case .engine(let choice): choice.title
        case .meeting(let model): model.title
        }
    }

    public var isDownloaded: Bool {
        switch self {
        case .engine(let choice): ModelCatalog.isDownloaded(choice)
        case .meeting(let model): model.isDownloaded()
        }
    }

    public func jobs(manifests: URL) throws -> [DownloadJob] {
        switch self {
        case .engine(let choice): try ModelSources.jobs(for: choice, manifests: manifests)
        case .meeting(let model): [try ModelSources.job(for: model, manifests: manifests)]
        }
    }

    /// 0 for Apple Speech: macOS downloads it, and doesn't say how much.
    public var bytes: Int64 { ModelSources.bytes(of: self) }
}

/// Models downloaded one after another, or where that stopped (first-run wizard design §5).
public struct ModelDownload: Equatable, Sendable {
    /// What is still to come, the one downloading now or the one it stopped at first.
    public private(set) var items: [DownloadItem]
    public let total: Int64
    /// Why it stopped; nil while it runs.
    public private(set) var problem: DownloadProblem?
    /// The models that are here whole.
    private var finishedBytes: Int64 = 0
    private var current = ModelDownloader.Progress(received: 0)

    public init(_ items: [DownloadItem]) {
        self.items = items
        total = items.reduce(0) { $0 + $1.bytes }
    }

    public var isRunning: Bool { problem == nil }
    public var received: Int64 { finishedBytes + current.received }
    /// 0…1; nil while the amount isn't known (Apple's system assets).
    public var fraction: Double? { total > 0 ? Double(received) / Double(total) : nil }

    /// "40%"; "100%" only when all of it is here.
    public var percent: String {
        (fraction ?? 0).formatted(.percent.precision(.fractionLength(0)).rounded(rule: .down).locale(InterfaceLanguage.shownLocale))
    }

    /// More of `item` came. A word of one that is finished meanwhile comes too late.
    public mutating func came(_ progress: ModelDownloader.Progress, of item: DownloadItem) {
        if isRunning, items.first == item { current = progress }
    }

    /// The first one is here whole.
    public mutating func finishedFirst() {
        finishedBytes += items.removeFirst().bytes
        current = .init(received: 0)
    }

    public mutating func stopped(_ problem: DownloadProblem) {
        self.problem = problem
        if !problem.keepsWhatCame { current.received = 0 }
    }

    /// "640 MB of 1.65 GB", or why it stopped.
    public var text: String {
        let here = Self.size(received)
        switch problem {
        case nil where total == 0: return String(localized: "Downloading…")
        case nil: return current.checking ? String(localized: "Checking…") : String(localized: "\(here) of \(Self.size(total))")
        case .offline: return received > 0 ? String(localized: "No internet connection. \(here) is here already") : String(localized: "No internet connection")
        case .server: return received > 0 ? String(localized: "The download server doesn't answer. \(here) is here already")
            : String(localized: "The download server doesn't answer")
        case .noSpace: return String(localized: "Not enough space on the disk: \(Self.size(total - finishedBytes)) is needed")
        case .damaged: return String(localized: "The download was damaged")
        case .other(let text): return text
        }
    }

    /// The button after it stopped.
    public var again: String { problem?.keepsWhatCame == true && received > 0 ? String(localized: "Continue") : String(localized: "Try again") }

    /// "1.65 GB".
    public static func size(_ bytes: Int64) -> String {
        bytes.formatted(.byteCount(style: .file, spellsOutZero: false).locale(InterfaceLanguage.shownLocale))
    }
}
