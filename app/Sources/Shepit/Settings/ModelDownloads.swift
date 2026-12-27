import Foundation
import Observation
import ShepitCore
import ShepitEngines
import Speech

/// Download / delete of models from Settings. Nothing touches the network unless the user clicks Download.
@MainActor
@Observable
final class ModelDownloads {
    /// The download that runs, or why the last one stopped. One at a time: models share files (the WhisperKit
    /// tokenizer, the VAD model).
    private(set) var current: ModelDownload?
    /// Why a model couldn't be deleted.
    private(set) var errors: [DownloadItem: String] = [:]
    /// Bumped after a download or delete so rows re-read what's on disk.
    private(set) var revision = 0

    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private let downloader = ModelDownloader()
    /// The pinned manifests bundled into Shepit.app (nil when running unbundled, e.g. `swift run`).
    @ObservationIgnored private let manifests = Bundle.main.resourceURL?.appending(path: "models")
    /// `current` changed.
    @ObservationIgnored var onChange: () -> Void = {}
    /// A model is here whole.
    @ObservationIgnored var onDownloaded: () -> Void = {}

    var canDownload: Bool {
        manifests.map { FileManager.default.fileExists(atPath: $0.appending(path: "ggml.sha256").path) } ?? false
    }

    /// Nothing while another download runs. After a problem it goes on from what came.
    func download(_ items: [DownloadItem], language: String = "") {
        guard current?.isRunning != true, !items.isEmpty else { return }
        for item in items { errors[item] = nil }
        current = ModelDownload(items)
        onChange()
        // A Mac left alone would fall asleep in the middle, and Shepit with no window would be slowed down (App Nap).
        let awake = ProcessInfo.processInfo.beginActivity(options: .userInitiated, reason: "Downloading a speech model")
        task = Task {
            do {
                if let manifests { try await downloader.checkSpace(items.flatMap { try $0.jobs(manifests: manifests) }) }
                for item in items {
                    try await install(item, language: language)
                    current?.finishedFirst()
                    revision += 1
                    onDownloaded()
                    onChange()
                }
                current = nil
            } catch where error is CancellationError || Task.isCancelled { // Apple's own download may say it in its own way
                current = nil
            } catch {
                current?.stopped(DownloadProblem(error))
                // The row has plain words; here is what the server said ("ggml-large-v3.bin: HTTP 403").
                NSLog("Shepit download: %@ %@", loggable(error), error is URLError ? error.localizedDescription : "")
            }
            ProcessInfo.processInfo.endActivity(awake)
            onChange()
        }
    }

    func cancel() {
        task?.cancel()
    }

    private func install(_ item: DownloadItem, language: String) async throws {
        if case .engine(let choice) = item, choice.engine == .apple { return try await installAppleAssets(language: language) }
        guard let manifests else { throw RecorderError(String(localized: "model manifests aren't bundled in this build")) }
        try await downloader.install(try item.jobs(manifests: manifests)) { progress in
            Task { @MainActor in
                self.current?.came(progress, of: item)
                self.onChange()
            }
        }
    }

    /// Removes the model's own file or folder (the shared VAD model and WhisperKit tokenizer stay).
    /// `inUse` is asked at the moment of deleting, since settings may have changed while the dialog was open.
    func delete(_ item: DownloadItem, inUse: Bool) {
        guard !inUse else {
            errors[item] = String(localized: "In use — choose another engine for those tasks first")
            return
        }
        if current?.items.contains(item) == true, current?.isRunning == true { return }
        guard let manifests, let job = try? item.jobs(manifests: manifests).first else { return }
        do {
            try FileManager.default.removeItem(at: job.destination)
        } catch CocoaError.fileNoSuchFile {
        } catch {
            errors[item] = error.localizedDescription
        }
        revision += 1
        onChange()
    }

    /// Apple's speech assets come from macOS, for the dictation language (both when it's auto).
    private func installAppleAssets(language: String) async throws {
        guard #available(macOS 26, *) else { throw RecorderError(String(localized: "Apple Speech needs macOS 26")) }
        let languages: [Language] = Language(rawValue: language).map { $0 == .auto ? [.uk, .en] : [$0] } ?? [.uk]
        for language in languages {
            guard let module = await AppleSpeechEngine.module(for: language),
                  let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) else { continue }
            try await request.downloadAndInstall()
        }
    }
}
