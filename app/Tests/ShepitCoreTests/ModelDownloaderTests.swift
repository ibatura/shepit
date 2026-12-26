import CryptoKit
import Foundation
import Testing
@testable import ShepitCore

/// Serves files from memory instead of the network, or the rest of one, and records what was asked for.
private final class StubProtocol: URLProtocol, @unchecked Sendable {
    /// What the server does with a file, once; then it is well again.
    enum Fault: Sendable {
        case status(Int)
        /// The whole file, though only the rest was asked for.
        case ignoresRange
        /// The connection is lost after so many bytes.
        case cut(Int)
        case offline
        case other(Data)
    }

    nonisolated(unsafe) static var files: [String: Data] = [:]
    nonisolated(unsafe) static var requests: [String] = []
    nonisolated(unsafe) static var faults: [String: Fault] = [:]
    nonisolated(unsafe) static var delaySeconds = 0.0
    nonisolated(unsafe) static var slowPath = ""
    static let lock = NSLock()

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let path = request.url!.path
        let range = request.value(forHTTPHeaderField: "Range")
        let (file, fault) = Self.lock.withLock {
            Self.requests.append([(path as NSString).lastPathComponent, range].compactMap { $0 }.joined(separator: " "))
            return (Self.files[path], Self.faults.removeValue(forKey: (path as NSString).lastPathComponent))
        }
        let respond = { @Sendable [self] in
            var status = file == nil ? 404 : 200, data = file ?? Data("no such file".utf8), cut: Int?
            if let range, let file, let from = Int(range.dropFirst("bytes=".count).dropLast()) {
                (status, data) = from < file.count ? (206, file.dropFirst(from)) : (416, Data())
            }
            switch fault {
            case .status(let code): (status, data) = (code, Data("an error page".utf8))
            case .ignoresRange: (status, data) = (200, file!)
            case .cut(let bytes): cut = bytes
            case .offline: return client!.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            case .other(let other): data = other
            case nil: break
            }
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil,
                                           headerFields: ["Content-Type": "application/octet-stream"])! // else the first bytes are held back to guess it
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(data.prefix(cut ?? data.count)))
            if cut != nil {
                // A moment later, as on a network: an error right behind the bytes takes them with it.
                DispatchQueue.global().asyncAfter(deadline: .now() + 0.02) { self.client?.urlProtocol(self, didFailWithError: URLError(.networkConnectionLost)) }
            } else {
                client?.urlProtocolDidFinishLoading(self)
            }
        }
        let delay = Self.lock.withLock { Self.slowPath.isEmpty || path.hasSuffix(Self.slowPath) ? Self.delaySeconds : 0 }
        if delay == 0 { respond() } else { DispatchQueue.global().asyncAfter(deadline: .now() + delay, execute: respond) }
    }

    override func stopLoading() {}
}

private final class Reported: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [ModelDownloader.Progress] = []
    func add(_ value: ModelDownloader.Progress) { lock.withLock { values.append(value) } }
    var all: [ModelDownloader.Progress] { lock.withLock { values } }
}

private func sha(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}

@Suite(.serialized)
struct ModelDownloaderTests {
    private let base = URL(string: "https://huggingface.co/repo/resolve/rev/dir")!
    private var downloader: ModelDownloader { downloader(free: nil) }

    /// A new one each time: it remembers nothing of an earlier download.
    private func downloader(free: Int64?) -> ModelDownloader {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubProtocol.self]
        return ModelDownloader(session: URLSession(configuration: config), freeSpace: { _ in free })
    }

    private func reset(_ files: [String: Data], faults: [String: StubProtocol.Fault] = [:]) -> URL {
        StubProtocol.lock.withLock {
            StubProtocol.faults = faults
            StubProtocol.files = Dictionary(uniqueKeysWithValues: files.map { ("/repo/resolve/rev/dir/\($0.key)", $0.value) })
            StubProtocol.requests = []
            StubProtocol.delaySeconds = 0
            StubProtocol.slowPath = ""
        }
        return FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    }

    private var requests: [String] { StubProtocol.lock.withLock { StubProtocol.requests } }

    private func folderJob(_ dir: URL, _ entries: [ManifestEntry], bytes: Int64 = 0) -> DownloadJob {
        DownloadJob(name: "m", baseURL: base, entries: entries, destination: dir.appending(path: "model", directoryHint: .isDirectory), kind: .folder, bytes: bytes)
    }

    private func fileJob(_ dir: URL, _ model: Data) -> DownloadJob {
        DownloadJob(name: "x", baseURL: base, entries: [ManifestEntry(sha256: sha(model), path: "ggml-x.bin")],
                    destination: dir.appending(path: "ggml-x.bin"), kind: .file, bytes: Int64(model.count))
    }

    private func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    /// What the server can do to a file that is asked for from the start, or for its rest after 4 of its 10 bytes came.
    private static let faults: [(fault: StubProtocol.Fault, problem: DownloadProblem?)] = [
        (.ignoresRange, nil), (.status(416), nil), (.status(403), .server), (.status(500), .server), (.offline, .offline),
        (.cut(0), .offline), (.cut(3), .offline), (.other(Data("xxxxxxxxxx".utf8)), .damaged),
    ]

    @Test(arguments: faults.indices, [false, true])
    func whateverTheServerDoesTheModelIsRightOrNotThere(_ index: Int, goingOn on: Bool) async throws {
        let (fault, problem) = Self.faults[index]
        let model = Data("0123456789".utf8)
        let dir = reset(["ggml-x.bin": model])
        defer { try? FileManager.default.removeItem(at: dir) }
        let job = fileJob(dir, model)
        if on {
            StubProtocol.lock.withLock { StubProtocol.faults = ["ggml-x.bin": .cut(4)] }
            await #expect(throws: URLError.self) { try await downloader.install([job]) }
            #expect(try Data(contentsOf: job.part) == model.prefix(4))
        }
        StubProtocol.lock.withLock { StubProtocol.faults = ["ggml-x.bin": fault] }
        var stopped: DownloadProblem?
        do { try await downloader.install([job]) } catch { stopped = DownloadProblem(error) }
        // Nothing to go on from: a server that knows no such range is in the wrong.
        if case .status(416) = fault, !on { #expect(stopped == .server) } else { #expect(stopped == problem) }
        #expect(exists(job.destination) == (stopped == nil))
        #expect(exists(job.part) == (stopped?.keepsWhatCame == true && ModelDownloader.size(of: job.part) > 0))
        if on, stopped?.keepsWhatCame == true { #expect(ModelDownloader.size(of: job.part) >= 4) }
        try await downloader.install([job])
        #expect(try Data(contentsOf: job.destination) == model)
        #expect(!exists(job.part))
    }

    @Test func afterABreakOnlyTheRestIsAskedFor() async throws {
        let a = Data("weights".utf8), b = Data("0123456789".utf8)
        let dir = reset(["a.bin": a, "b.bin": b], faults: ["b.bin": .cut(6)])
        defer { try? FileManager.default.removeItem(at: dir) }
        let job = folderJob(dir, [ManifestEntry(sha256: sha(a), path: "a.bin"), ManifestEntry(sha256: sha(b), path: "b.bin")], bytes: 17)
        await #expect(throws: URLError.self) { try await downloader.install([job]) }
        #expect(!job.isInstalled)
        StubProtocol.lock.withLock { StubProtocol.faults = ["b.bin": .offline] }
        let still = Reported()
        await #expect(throws: URLError.self) { try await downloader.install([job]) { still.add($0) } }
        #expect(still.all.last?.received == 13) // still no internet: what came is told all the same
        let reported = Reported()
        try await downloader.install([job]) { reported.add($0) }
        #expect(requests == ["a.bin", "b.bin", "b.bin bytes=6-", "b.bin bytes=6-"])
        #expect(try Data(contentsOf: job.destination.appending(path: "b.bin")) == b)
        #expect(reported.all.map(\.received) == [7, 7, 13, 17, 17])
    }

    @Test func theBytesGrowOverAllTheFilesAndABigOneIsChecked() async throws {
        let big = Data(count: 105 << 20), small = Data("config".utf8)
        let dir = reset(["ggml-x.bin": big, "a.bin": small])
        defer { try? FileManager.default.removeItem(at: dir) }
        let reported = Reported()
        let total = Int64(big.count + small.count)
        try await downloader.install([fileJob(dir, big), folderJob(dir, [ManifestEntry(sha256: sha(small), path: "a.bin")], bytes: 6)]) { reported.add($0) }
        let bytes = reported.all.map(\.received)
        #expect(bytes == bytes.sorted())
        #expect(bytes.last == total)
        #expect(reported.all.filter(\.checking) == [ModelDownloader.Progress(received: Int64(big.count), checking: true)])
    }

    @Test func theSpaceIsForWhatIsStillToCome() async throws {
        let model = Data("0123456789".utf8)
        let dir = reset(["ggml-x.bin": model], faults: ["ggml-x.bin": .cut(4)])
        defer { try? FileManager.default.removeItem(at: dir) }
        let job = fileJob(dir, model)
        await #expect(throws: ModelDownloader.NoSpace.self) { try await downloader(free: 9).checkSpace([job]) }
        // Room for the first model of a download, not for both.
        let second = folderJob(dir, [ManifestEntry(sha256: sha(model), path: "a.bin")], bytes: 10)
        await #expect(throws: ModelDownloader.NoSpace.self) { try await downloader(free: 15).checkSpace([job, second]) }
        await #expect(throws: Never.self) { try await downloader(free: 20).checkSpace([job, second]) }
        await #expect(throws: URLError.self) { try await downloader.install([job]) }
        try await downloader(free: 6).checkSpace([job]) // what came is there already
        try await downloader.install([job])
        try await downloader(free: 0).checkSpace([job])
    }

    /// Neither an error nor "Not enough space", which a model with no checksum would look like.
    @Test func aCancelStopsAChecksum() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        try Data("model".utf8).write(to: file)
        let job = DownloadJob(name: "x", baseURL: file, entries: [ManifestEntry(sha256: sha(Data("model".utf8)), path: "x")], destination: file, kind: .file, bytes: 5)
        #expect(job.isInstalled)
        let full = downloader(free: 0)
        await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            #expect(ModelDownloader.sha256(of: file) == nil)
            await #expect(throws: CancellationError.self) { try await full.checkSpace([job]) }
        }.value
    }

    /// The real answer, of a folder that isn't there yet.
    @Test func freeSpaceIsAskedOfAFolderThatExists() throws {
        let free = try #require(ModelDownloader.freeSpace(FileManager.default.temporaryDirectory.appending(path: "no/such/models/x.bin")))
        #expect(free > 0)
    }

    @Test func problemsInTheWordsOfThePage() {
        #expect(DownloadProblem(URLError(.notConnectedToInternet)) == .offline)
        #expect(DownloadProblem(URLError(.networkConnectionLost)) == .offline)
        #expect(DownloadProblem(URLError(.timedOut)) == .server)
        #expect(DownloadProblem(URLError(.cannotFindHost)) == .server)
        #expect(DownloadProblem(CocoaError(.fileWriteOutOfSpace)) == .noSpace)
        #expect(DownloadProblem(POSIXError(.ENOSPC)) == .noSpace)
        #expect(DownloadProblem(ModelDownloader.NoSpace()) == .noSpace)
        #expect(DownloadProblem(ModelDownloader.ChecksumMismatch(description: "x")) == .damaged)
        #expect(DownloadProblem(Manifest.Invalid(description: "empty manifest")) == .other("empty manifest"))
        let macOS = CocoaError(.fileWriteNoPermission, userInfo: [NSFilePathErrorKey: "/x/y"])
        #expect(DownloadProblem(macOS) == .other(macOS.localizedDescription)) // its sentence, not the program's dump
    }

    /// On this Mac, where a model is downloaded: the sizes the page tells beforehand.
    @Test func theSizesAreThoseOfTheModelsHere() throws {
        let manifests = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "scripts/models")
        let engines = EngineID.allCases.flatMap { engine in ModelCatalog.models(for: engine).map { EngineChoice(engine: engine, model: $0) } }
        let jobs = try engines.flatMap { try ModelSources.jobs(for: $0, manifests: manifests) }
            + MeetingModel.allCases.map { try ModelSources.job(for: $0, manifests: manifests) }
        for job in jobs {
            #expect(job.bytes > 0, "\(job.name)")
            if exists(job.destination) { #expect(ModelDownloader.size(of: job.destination) == job.bytes, "\(job.name)") }
        }
    }

    @Test func malformedOrDuplicateManifestRowsFailBeforeAnyDownload() throws {
        let good = String(repeating: "a", count: 64)
        #expect(throws: Manifest.Invalid.self) { try Manifest.parse("\(good)  a.bin\nzz  b.bin") }
        #expect(throws: Manifest.Invalid(description: "duplicate manifest entry: a.bin")) { try Manifest.parse("\(good)  a.bin\n\(good)  a.bin") }
        #expect(throws: Manifest.Invalid.self) { try Manifest.parse("\(good)  ../escape") }
        #expect(throws: Manifest.Invalid.self) { try Manifest.parse("\n  \n") }
        #expect(try Manifest.parse("\(good)  a.bin\n\n\(good)\tsub/b.bin\n").map(\.path) == ["a.bin", "sub/b.bin"])
    }

    @Test func aFolderIsDownloadedVerifiedRenamedAndMarkedComplete() async throws {
        let a = Data("weights".utf8), b = Data("config".utf8)
        let dir = reset(["a.bin": a, "sub/b.json": b])
        defer { try? FileManager.default.removeItem(at: dir) }
        let job = folderJob(dir, [ManifestEntry(sha256: sha(a), path: "a.bin"), ManifestEntry(sha256: sha(b), path: "sub/b.json")])
        try await downloader.install([job])
        #expect(try Data(contentsOf: job.destination.appending(path: "sub/b.json")) == b)
        #expect(FileManager.default.fileExists(atPath: job.destination.appending(path: ".complete").path))
        #expect(!FileManager.default.fileExists(atPath: job.destination.path + ".part"))
        #expect(job.isInstalled)
    }

    @Test func aChecksumMismatchLeavesNothingBehind() async throws {
        let dir = reset(["a.bin": Data("tampered".utf8)])
        defer { try? FileManager.default.removeItem(at: dir) }
        let job = folderJob(dir, [ManifestEntry(sha256: sha(Data("expected".utf8)), path: "a.bin")])
        await #expect(throws: ModelDownloader.ChecksumMismatch.self) { try await downloader.install([job]) }
        #expect(!FileManager.default.fileExists(atPath: job.destination.path))
        #expect(!FileManager.default.fileExists(atPath: job.destination.path + ".part"))
    }

    @Test func aMissingFileOnTheServerFails() async throws {
        let dir = reset([:])
        defer { try? FileManager.default.removeItem(at: dir) }
        let job = folderJob(dir, [ManifestEntry(sha256: sha(Data()), path: "a.bin")])
        await #expect(throws: URLError.self) { try await downloader.install([job]) }
        #expect(!FileManager.default.fileExists(atPath: job.destination.path + ".part"))
    }

    @Test func anInstalledFolderIsReverifiedAndOnlyRedownloadedWhenBroken() async throws {
        let a = Data("weights".utf8)
        let dir = reset(["a.bin": a])
        defer { try? FileManager.default.removeItem(at: dir) }
        let job = folderJob(dir, [ManifestEntry(sha256: sha(a), path: "a.bin")])
        try await downloader.install([job])
        try await downloader.install([job])
        #expect(requests.count == 1)
        try Data("corrupt".utf8).write(to: job.destination.appending(path: "a.bin"))
        #expect(!job.isInstalled)
        try await downloader.install([job])
        #expect(requests.count == 2)
        #expect(try Data(contentsOf: job.destination.appending(path: "a.bin")) == a)
    }

    @Test(arguments: [false, true]) func cancellingLeavesNoFolder(afterABreak: Bool) async throws {
        let a = Data("weights".utf8)
        let dir = reset(["a.bin": a, "b.bin": a], faults: afterABreak ? ["b.bin": .cut(3)] : [:])
        defer { try? FileManager.default.removeItem(at: dir) }
        let job = folderJob(dir, [ManifestEntry(sha256: sha(a), path: "a.bin"), ManifestEntry(sha256: sha(a), path: "b.bin")])
        if afterABreak { await #expect(throws: URLError.self) { try await downloader.install([job]) } }
        StubProtocol.lock.withLock {
            StubProtocol.delaySeconds = 2
            StubProtocol.slowPath = "b.bin"
        }
        let asked = requests.count
        let task = Task { try await downloader.install([job]) }
        let firstFile = job.destination.appendingPathExtension("part").appending(path: "a.bin")
        for _ in 0..<200 where requests.count == asked || requests.last?.hasPrefix("b.bin") != true {
            try await Task.sleep(for: .milliseconds(5))
        }
        #expect(ModelDownloader.size(of: firstFile) > 0) // cancelled mid-download, not before it
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(!FileManager.default.fileExists(atPath: job.destination.path))
        #expect(!FileManager.default.fileExists(atPath: job.destination.path + ".part"))
    }

    @Test func sourcesUseThePinnedManifests() throws {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let manifests = repoRoot.appending(path: "scripts/models")
        let paths = Paths.resolve(environment: ["DICTATION_HOME": "/tmp/h"])
        // Every repo/revision the app uses is the one download-models.sh pins.
        let script = try String(contentsOf: repoRoot.appending(path: "scripts/download-models.sh"), encoding: .utf8)
        for choice in [EngineChoice(engine: .whispercpp, model: "large-v3"), EngineChoice(engine: .whisperkit, model: "large-v3"),
                       EngineChoice(engine: .parakeet, model: "parakeet-tdt-0.6b-v3")] {
            for job in try ModelSources.jobs(for: choice, manifests: manifests, paths: paths) {
                let parts = job.baseURL.path.split(separator: "/").map(String.init) // repo owner, name, "resolve", revision, [dir]
                #expect(script.contains("\(parts[0])/\(parts[1])"), "\(job.name): repo not in the script")
                #expect(parts[3] == "main" || script.contains(parts[3]), "\(job.name): revision not in the script")
                if parts.count > 4 { #expect(script.contains(parts[4]), "\(job.name): remote dir not in the script") }
            }
        }
        let cpp = try ModelSources.jobs(for: EngineChoice(engine: .whispercpp, model: "large-v3-turbo"), manifests: manifests, paths: paths)
        #expect(cpp.map(\.destination.lastPathComponent) == ["ggml-large-v3-turbo.bin", "ggml-silero-v6.2.0.bin"])
        #expect(cpp[0].entries.first?.sha256 == "1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69")
        let kit = try ModelSources.jobs(for: EngineChoice(engine: .whisperkit, model: "large-v3-turbo"), manifests: manifests, paths: paths)
        #expect(kit[0].baseURL.path.hasSuffix("openai_whisper-large-v3-v20240930"))
        #expect(kit[1].entries.map(\.path).sorted() == ["config.json", "tokenizer.json", "tokenizer_config.json"])
        let parakeet = try ModelSources.jobs(for: EngineChoice(engine: .parakeet, model: "parakeet-tdt-0.6b-v3"), manifests: manifests, paths: paths)
        #expect(parakeet[0].entries.count == 20)
        #expect(try ModelSources.jobs(for: EngineChoice(engine: .apple, model: ""), manifests: manifests).isEmpty)
    }

    @Test func meetingModelsUseThePinnedManifests() throws {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let manifests = repoRoot.appending(path: "scripts/models")
        let paths = Paths.resolve(environment: ["DICTATION_HOME": "/tmp/h"])
        let script = try String(contentsOf: repoRoot.appending(path: "scripts/download-models.sh"), encoding: .utf8)
        for model in MeetingModel.allCases {
            let job = try ModelSources.job(for: model, manifests: manifests, paths: paths)
            let parts = job.baseURL.path.split(separator: "/").map(String.init)
            #expect(script.contains("\(parts[0])/\(parts[1]) \(parts[3])"), "\(job.name): repo and revision not in the script")
            #expect(script.contains("\"$DIR/\(model.rawValue)\""), "\(job.name): folder differs from the script")
            #expect(job.destination == model.folder(paths: paths))
            #expect(job.kind == .folder)
        }
        let vad = try ModelSources.job(for: .vad, manifests: manifests, paths: paths)
        #expect(vad.entries.contains { $0.path == "silero-vad-unified-256ms-v6.2.1.mlmodelc/weights/weight.bin" })
        let diarization = try ModelSources.job(for: .diarization, manifests: manifests, paths: paths)
        for model in ["Segmentation", "FBank", "Embedding", "PldaRho"] {
            #expect(diarization.entries.contains { $0.path == "\(model).mlmodelc/coremldata.bin" }, "\(model)")
        }
        #expect(diarization.entries.contains { $0.path == "plda-parameters.json" })
    }

    @Test func meetingModelIsDownloadedOnlyWithItsCompleteMarker() throws {
        let home = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: home) }
        let paths = Paths.resolve(environment: ["DICTATION_HOME": home.path])
        try FileManager.default.createDirectory(at: MeetingModel.vad.folder(paths: paths), withIntermediateDirectories: true)
        #expect(!MeetingModel.vad.isDownloaded(paths: paths))
        try Data().write(to: MeetingModel.vad.folder(paths: paths).appending(path: ".complete"))
        #expect(MeetingModel.vad.isDownloaded(paths: paths))
        #expect(!MeetingModel.diarization.isDownloaded(paths: paths))
    }
}
