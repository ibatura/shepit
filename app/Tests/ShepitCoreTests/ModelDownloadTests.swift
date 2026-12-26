import Foundation
import Testing
@testable import ShepitCore

private let turbo = DownloadItem.engine(EngineChoice(engine: .whispercpp, model: "large-v3-turbo"))
private let vad = DownloadItem.meeting(.vad)
private let people = DownloadItem.meeting(.diarization)

// First-run wizard design §5.
struct ModelDownloadTests {
    @Test func theBytesOfAllItsModelsTogether() {
        var download = ModelDownload([turbo, vad, people])
        #expect(ModelDownload.size(download.total) == "1.65 GB") // what the page says before a new person presses Download
        #expect(download.received == 0 && download.isRunning)
        download.came(.init(received: 640_000_000), of: turbo)
        #expect(download.text == "640 MB of 1.65 GB")
        download.came(.init(received: turbo.bytes, checking: true), of: turbo)
        #expect(download.text == "Checking…")
        download.finishedFirst()
        #expect(download.items == [vad, people] && download.received == turbo.bytes)
        download.came(.init(received: 5), of: turbo) // too late
        download.came(.init(received: 1000), of: vad)
        #expect(download.received == turbo.bytes + 1000)
        download.finishedFirst()
        download.finishedFirst()
        #expect(download.items.isEmpty && download.received == download.total && download.fraction == 1)
    }

    @Test func aDownloadWithNoSize() {
        let download = ModelDownload([.engine(EngineChoice(engine: .apple, model: ""))])
        #expect(download.fraction == nil)
        #expect(download.text == "Downloading…")
    }

    @Test func whereItStoppedAndWhatToPress() {
        func stopped(_ problem: DownloadProblem, after bytes: Int64 = 640_000_000) -> ModelDownload {
            var download = ModelDownload([turbo, vad, people])
            download.came(.init(received: bytes), of: turbo)
            download.stopped(problem)
            download.came(.init(received: 1), of: turbo) // too late
            return download
        }
        func says(_ download: ModelDownload) -> [String] { [download.text, download.again] }
        #expect(says(stopped(.offline)) == ["No internet connection. 640 MB is here already", "Continue"])
        #expect(says(stopped(.offline, after: 0)) == ["No internet connection", "Try again"])
        #expect(says(stopped(.server)) == ["The download server doesn't answer. 640 MB is here already", "Continue"])
        #expect(says(stopped(.server, after: 0)) == ["The download server doesn't answer", "Try again"])
        #expect(says(stopped(.noSpace)) == ["Not enough space on the disk: 1.65 GB is needed", "Try again"])
        #expect(says(stopped(.damaged)) == ["The download was damaged", "Try again"])
        #expect(says(stopped(.other("macOS's words"))) == ["macOS's words", "Try again"])
        #expect(stopped(.damaged).received == 0 && !stopped(.damaged).isRunning)
        // The first one is here whole, the second doesn't fit.
        var second = ModelDownload([turbo, people])
        second.finishedFirst()
        second.stopped(.noSpace)
        #expect(second.text == "Not enough space on the disk: 21.6 MB is needed")
    }

    @Test func everyModelHasItsSize() throws {
        let manifests = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "scripts/models")
        let engines = EngineID.allCases.flatMap { engine in ModelCatalog.models(for: engine).map { DownloadItem.engine(EngineChoice(engine: engine, model: $0)) } }
        for item in engines + MeetingModel.allCases.map(DownloadItem.meeting) {
            #expect(try item.bytes == item.jobs(manifests: manifests).reduce(0) { $0 + $1.bytes }, "\(item.title)")
        }
    }
}
