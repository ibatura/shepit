import CryptoKit
import Foundation

/// One line of a pinned manifest (`scripts/models/*.sha256`): SHA-256 and a relative path.
public struct ManifestEntry: Equatable, Sendable {
    public let sha256: String
    public let path: String
}

public enum Manifest {
    public struct Invalid: Error, Equatable, CustomStringConvertible {
        public let description: String
    }

    /// Every non-blank line must be `<64 hex>  <relative path>`; duplicates and paths leaving the
    /// folder are rejected — before anything is downloaded (as fetch_dir in download-models.sh).
    public static func parse(_ text: String) throws -> [ManifestEntry] {
        var entries: [ManifestEntry] = []
        var seen = Set<String>()
        for line in text.split(whereSeparator: \.isNewline) where !line.allSatisfy(\.isWhitespace) {
            let fields = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
            guard fields.count == 2, fields[0].count == 64, fields[0].allSatisfy(\.isHexDigit) else {
                throw Invalid(description: "invalid manifest entry: \(line)")
            }
            let path = String(fields[1])
            guard !path.hasPrefix("/"), !path.contains("..") else { throw Invalid(description: "invalid manifest entry: \(line)") }
            guard seen.insert(path).inserted else { throw Invalid(description: "duplicate manifest entry: \(path)") }
            entries.append(ManifestEntry(sha256: fields[0].lowercased(), path: path))
        }
        guard !entries.isEmpty else { throw Invalid(description: "empty manifest") }
        return entries
    }
}

/// What to fetch for one folder or file: pinned base URL, verified entries, where it goes.
public struct DownloadJob: Sendable {
    public enum Kind: Sendable {
        /// A model folder: `<destination>.part` → `<destination>` + `.complete`.
        case folder
        /// One file (the manifest's single entry): `<destination>.part` → `<destination>`.
        case file
    }

    public let name: String
    public let baseURL: URL
    public let entries: [ManifestEntry]
    public let destination: URL
    public let kind: Kind
    /// All its files together, known beforehand.
    public let bytes: Int64

    public init(name: String, baseURL: URL, entries: [ManifestEntry], destination: URL, kind: Kind, bytes: Int64) {
        self.name = name
        self.baseURL = baseURL
        self.entries = entries
        self.destination = destination
        self.kind = kind
        self.bytes = bytes
    }

    /// What came so far; a broken download leaves it, and the next one goes on from it.
    var part: URL { destination.appendingPathExtension("part") }

    /// Already on disk and every file matches its checksum (re-verified, as the script does).
    public var isInstalled: Bool {
        switch kind {
        case .file:
            return entries.count == 1 && ModelDownloader.sha256(of: destination) == entries[0].sha256
        case .folder:
            guard FileManager.default.fileExists(atPath: destination.appending(path: ".complete").path) else { return false }
            return entries.allSatisfy { ModelDownloader.sha256(of: destination.appending(path: $0.path)) == $0.sha256 }
        }
    }
}

/// Why a download stopped (first-run wizard design §5).
public enum DownloadProblem: Equatable, Sendable {
    /// No internet, or the connection was lost.
    case offline
    /// The server doesn't answer, or answers with an error.
    case server
    case noSpace
    /// What came isn't what was pinned.
    case damaged
    case other(String)

    public init(_ error: any Error) {
        self = switch error {
        case is ModelDownloader.ChecksumMismatch: .damaged
        case is ModelDownloader.NoSpace, CocoaError.fileWriteOutOfSpace, POSIXError.ENOSPC: .noSpace
        case let error as URLError:
            [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff].contains(error.code) ? .offline : .server
        case let error as Manifest.Invalid: .other(error.description)
        default: .other(error.localizedDescription)
        }
    }

    /// What came is good, and the next download goes on from it.
    public var keepsWhatCame: Bool { self == .offline || self == .server }
}

/// Downloads pinned model files only when the user asks (`02-engines.md` §5): every file is SHA-256-verified before the
/// model gets its name. What a broken connection leaves stays as `….part`, and the next download asks only for the rest
/// (first-run wizard design §5); a cancel removes it.
public final class ModelDownloader: Sendable {
    public struct ChecksumMismatch: Error, CustomStringConvertible {
        public let description: String
    }

    public struct NoSpace: Error {}

    /// Bytes that are here, over all the jobs; `checking`: a big file has come and is compared with its checksum.
    public struct Progress: Equatable, Sendable {
        public var received: Int64
        public var checking = false
    }

    private let session: URLSession
    private let freeSpace: @Sendable (URL) -> Int64?

    /// `freeSpace`: the free bytes of the disk a folder is on, nil when unknown.
    public init(session: URLSession = .shared, freeSpace: @escaping @Sendable (URL) -> Int64? = ModelDownloader.freeSpace) {
        self.session = session
        self.freeSpace = freeSpace
    }

    /// Runs the jobs in order, skipping ones already installed; `checkSpace` comes before. `progress` ends at the jobs' `bytes` together.
    public func install(_ jobs: [DownloadJob], progress: @escaping @Sendable (Progress) -> Void = { _ in }) async throws {
        var done: Int64 = 0
        for job in jobs {
            let before = done
            if !job.isInstalled { try await run(job) { progress(Progress(received: before + $0.received, checking: $0.checking)) } }
            done += job.bytes
        }
        progress(Progress(received: done))
    }

    /// Throws `NoSpace` when what is still to come doesn't fit: asked for all the models of a download before the first.
    /// Off the main actor: it reads every file that is here already.
    public func checkSpace(_ jobs: [DownloadJob]) async throws {
        let missing = jobs.filter { !$0.isInstalled }
        try Task.checkCancellation()
        let needed = missing.reduce(0) { $0 + $1.bytes - Self.size(of: $1.part) }
        if let first = missing.first, let free = freeSpace(first.destination), free < needed { throw NoSpace() }
    }

    private func run(_ job: DownloadJob, progress: @escaping @Sendable (Progress) -> Void) async throws {
        let fm = FileManager.default
        let part = job.part
        do {
            var before: Int64 = 0
            for entry in job.entries {
                try Task.checkCancellation()
                let target = job.kind == .folder ? part.appending(path: entry.path) : part
                try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
                // What is here counts at once: with still no internet, Continue mustn't say that nothing is.
                progress(Progress(received: before + Self.size(of: target)))
                if Self.sha256(of: target) != entry.sha256 { // else whole already, from an earlier download
                    let done = before
                    try await fetch(job.baseURL.appending(path: entry.path), to: target) { progress(Progress(received: done + $0)) }
                    let size = Self.size(of: target)
                    if size > 100 << 20 { progress(Progress(received: done + size, checking: true)) } // a second or more
                    guard Self.sha256(of: target) == entry.sha256 else {
                        throw ChecksumMismatch(description: "checksum mismatch for \(entry.path)")
                    }
                }
                before += Self.size(of: target)
                progress(Progress(received: before))
            }
            try Task.checkCancellation()
            if fm.fileExists(atPath: job.destination.path) {
                // An older or incomplete copy: swapped atomically, so a failure here keeps it.
                _ = try fm.replaceItemAt(job.destination, withItemAt: part)
            } else {
                try fm.moveItem(at: part, to: job.destination)
            }
            if job.kind == .folder { try Data().write(to: job.destination.appending(path: ".complete")) }
        } catch {
            let cancelled = Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled
            if cancelled || !DownloadProblem(error).keepsWhatCame || Self.size(of: part) == 0 { try? fm.removeItem(at: part) }
            throw cancelled ? CancellationError() : error
        }
    }

    /// One file, from where `target` ends. The rest is asked of the first address each time: the one Hugging Face sends
    /// us on to works for an hour or so, and macOS's own resume data asks that one.
    private func fetch(_ url: URL, to target: URL, progress: @escaping @Sendable (Int64) -> Void) async throws {
        if !FileManager.default.fileExists(atPath: target.path) { try Data().write(to: target) }
        let file = try FileHandle(forWritingTo: target)
        defer { try? file.close() }
        for _ in 0..<2 {
            let offset = try file.seekToEnd()
            var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
            request.setValue("identity", forHTTPHeaderField: "Accept-Encoding") // a compressed answer has other sizes
            if offset > 0 { request.setValue("bytes=\(offset)-", forHTTPHeaderField: "Range") }
            let status = try await FileAppender(file, from: Int64(offset), progress: progress).run(session.dataTask(with: request))
            if (200..<300).contains(status) { return }
            guard status == 416, offset > 0 else {
                throw URLError(.badServerResponse, userInfo: [NSLocalizedDescriptionKey: "\(url.lastPathComponent): HTTP \(status)"])
            }
            try file.truncate(atOffset: 0) // no such rest: the file is something else, so from the start
        }
        throw URLError(.badServerResponse)
    }

    /// The bytes of a file, or of a folder's files; 0 when it isn't there.
    static func size(of url: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey]
        let files = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys))?.allObjects as? [URL] ?? []
        return ([url] + files).reduce(0) { total, file in
            // A new URL: one keeps the size it read before.
            let values = try? URL(fileURLWithPath: file.path).resourceValues(forKeys: keys)
            return total + (values?.isRegularFile == true ? Int64(values?.fileSize ?? 0) : 0)
        }
    }

    /// What macOS would free for this counts too. Asked of the nearest folder there is: a new Mac has no models folder.
    public static func freeSpace(_ url: URL) -> Int64? {
        var folder = url
        while !FileManager.default.fileExists(atPath: folder.path), folder.path != "/" { folder.deleteLastPathComponent() }
        // Through a link, macOS would tell of the disk the link is on.
        let values = try? folder.resolvingSymlinksInPath().resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])
        // The first is 0 on a disk it isn't kept for.
        if let free = values?.volumeAvailableCapacityForImportantUsage, free > 0 { return free }
        return values?.volumeAvailableCapacity.map(Int64.init)
    }

    /// Streaming SHA-256 (models are gigabytes); nil when the file is missing, or the task was cancelled meanwhile.
    public static func sha256(of file: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        // The pool keeps multi-GB models from piling up 4 MB chunks until the loop ends.
        while let chunk = autoreleasepool(invoking: { try? handle.read(upToCount: 4 << 20) }), !chunk.isEmpty {
            if Task.isCancelled { return nil }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

/// Writes an answer to a file as it comes. Not `URLSession.bytes`: byte by byte, a model takes minutes of a full core.
private final class FileAppender: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    // Set before the task starts, then touched on the session's queue only.
    private let file: FileHandle
    private var size: Int64
    private var reported: Int64
    private let progress: @Sendable (Int64) -> Void
    private var status = 0
    private var failure: (any Error)?
    private var finished: CheckedContinuation<Int, any Error>?
    /// A Cancel that comes before the start waits for it: a task cancelled earlier can end before it has its delegate,
    /// and nobody would hear of it.
    private let lock = NSLock()
    private var started = false, cancelled = false

    init(_ file: FileHandle, from offset: Int64, progress: @escaping @Sendable (Int64) -> Void) {
        self.file = file
        size = offset
        reported = offset
        self.progress = progress
    }

    /// The answer's HTTP status, once all of it is in the file. An error's text isn't written.
    func run(_ task: URLSessionDataTask) async throws -> Int {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                finished = continuation
                task.delegate = self
                lock.withLock {
                    task.resume()
                    started = true
                    if cancelled { task.cancel() }
                }
            }
        } onCancel: {
            lock.withLock {
                cancelled = true
                if started { task.cancel() }
            }
        }
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        status = (response as? HTTPURLResponse)?.statusCode ?? 200
        guard (200..<300).contains(status) else { return completionHandler(.cancel) }
        if status != 206, size > 0 { // the whole file, though only the rest was asked for
            do { try file.truncate(atOffset: 0) } catch { failure = error }
            size = 0
            reported = 0
        }
        completionHandler(failure == nil ? .allow : .cancel)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard failure == nil else { return }
        do { try file.write(contentsOf: data) } catch {
            failure = error
            dataTask.cancel()
            return
        }
        size += Int64(data.count)
        if size - reported >= 4 << 20 {
            reported = size
            progress(size)
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        if let failure {
            finished?.resume(throwing: failure)
        } else if let error, !(status != 0 && !(200..<300).contains(status)) { // a refused answer was cancelled here
            finished?.resume(throwing: error)
        } else {
            finished?.resume(returning: status)
        }
        finished = nil
    }
}

/// Where each engine+model comes from: the same pinned repos and revisions as download-models.sh.
public enum ModelSources {
    /// The key is only in Shepit Check, whose downloads come from this Mac (scripts/try.sh); the checksums are the same.
    private static let hf = URL(string: Bundle.main.object(forInfoDictionaryKey: "ShepitModelServer") as? String ?? "https://huggingface.co")!

    /// Each pinned model's bytes, by its file or folder. The tests compare them with the models on this Mac.
    private static let bytes: [String: Int64] = [
        "ggml-large-v3-turbo.bin": 1_624_555_275, "ggml-large-v3.bin": 3_095_033_483, "ggml-silero-v6.2.0.bin": 885_098,
        "large-v3-turbo": 1_619_531_263, "large-v3": 3_090_319_899, "tokenizer": 2_764_732, // WhisperKit
        "parakeet-tdt-0.6b-v3": 632_169_729, "silero-vad": 1_065_897, "diarization": 21_621_101,
    ]

    static func bytes(of item: DownloadItem) -> Int64 {
        let names = switch item {
        case .engine(let choice):
            switch choice.engine {
            case .whispercpp: ["ggml-\(choice.model).bin", "ggml-silero-v6.2.0.bin"]
            case .whisperkit: [choice.model, "tokenizer"]
            case .parakeet: [choice.model]
            case .apple: [String]()
            }
        case .meeting(let model): [model.rawValue]
        }
        return names.reduce(0) { $0 + (bytes[$1] ?? 0) }
    }

    private static func job(_ name: String, _ remote: String, _ entries: [ManifestEntry], _ destination: URL, _ kind: DownloadJob.Kind) -> DownloadJob {
        DownloadJob(name: name, baseURL: hf.appending(path: remote), entries: entries, destination: destination, kind: kind,
                    bytes: bytes[destination.lastPathComponent] ?? 0)
    }

    /// The job that installs a meeting model.
    public static func job(for model: MeetingModel, manifests: URL, paths: Paths.Resolved = Paths.resolve()) throws -> DownloadJob {
        job(model.title, model.source, try Manifest.parse(String(contentsOf: manifests.appending(path: model.manifest), encoding: .utf8)),
            model.folder(paths: paths), .folder)
    }

    /// The jobs that install `choice` (WhisperKit also needs its tokenizer, whisper.cpp the VAD model).
    /// `manifests` is the folder with the `*.sha256` files (bundled in the app). Empty for Apple.
    public static func jobs(for choice: EngineChoice, manifests: URL, paths: Paths.Resolved = Paths.resolve()) throws -> [DownloadJob] {
        let models = paths.modelsDir
        func manifest(_ name: String) throws -> [ManifestEntry] {
            try Manifest.parse(String(contentsOf: manifests.appending(path: name), encoding: .utf8))
        }
        func ggml(_ file: String, _ repo: String) throws -> DownloadJob {
            guard let entry = try manifest("ggml.sha256").first(where: { $0.path == file }) else {
                throw Manifest.Invalid(description: "no checksum for \(file)")
            }
            return job(file, "\(repo)/resolve/main", [entry], models.appending(path: file), .file)
        }
        switch choice.engine {
        case .whispercpp:
            return [try ggml("ggml-\(choice.model).bin", "ggerganov/whisper.cpp"), try ggml("ggml-silero-v6.2.0.bin", "ggml-org/whisper-vad")]
        case .whisperkit:
            let remote = choice.model == "large-v3-turbo" ? "openai_whisper-large-v3-v20240930" : "openai_whisper-\(choice.model)"
            let needed = ["tokenizer.json", "tokenizer_config.json", "config.json"]
            let tokenizer = try manifest("whisperkit-tokenizer.sha256").filter { needed.contains($0.path) }
            guard tokenizer.count == needed.count else { throw Manifest.Invalid(description: "tokenizer manifest lacks \(needed)") }
            return [
                job("WhisperKit \(choice.model)", "argmaxinc/whisperkit-coreml/resolve/0f63a7800b00dd0226abd051b906c246e1907482/\(remote)",
                    try manifest("whisperkit-\(choice.model).sha256"),
                    models.appending(path: "whisperkit/\(choice.model)", directoryHint: .isDirectory), .folder),
                job("WhisperKit tokenizer", "openai/whisper-large-v3/resolve/06f233fe06e710322aca913c1bc4249a0d71fce1",
                    tokenizer, models.appending(path: "whisperkit/tokenizer", directoryHint: .isDirectory), .folder),
            ]
        case .parakeet:
            return [job("Parakeet", "FluidInference/parakeet-tdt-0.6b-v3-coreml/resolve/7dd20fe6b1797d35f5e3307e8b1732d9a178edfe",
                        try manifest("\(choice.model).sha256"),
                        models.appending(path: "parakeet/\(choice.model)", directoryHint: .isDirectory), .folder)]
        case .apple:
            return []
        }
    }
}
