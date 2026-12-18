import Foundation
import Testing
@testable import ShepitCore

// Known bugs design §4.2.
struct SpeakerDetectionTests {
    private struct Broken: Error {}

    /// What each try heard, and what it answers, in order.
    private final class Detector: @unchecked Sendable {
        var heard: [[Float]] = []
        private var answers: [Result<Diarization, any Error>]
        init(_ answers: [Result<Diarization, any Error>]) { self.answers = answers }
        var detect: SpeakerDetection.Detect {
            { @Sendable [self] samples in
                heard.append(samples)
                return try answers.removeFirst().get()
            }
        }
    }

    /// Ten seconds of audio whose samples say which second they are from.
    private func audio() throws -> URL {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).wav")
        try WAV.data(samples: (0..<160_000).map { Float($0 / 16_000) / 10 }).write(to: file)
        return file
    }

    private func run(_ detector: Detector?, _ lines: [Range<Double>]) async throws -> Result<SpeakerDetection.Found, MeetingNote.Undetected> {
        let file = try audio()
        defer { try? FileManager.default.removeItem(at: file) }
        return await SpeakerDetection.run(file, lines: lines, detect: detector?.detect)
    }

    private func turns(_ turns: (String, Range<Double>)...) -> Result<Diarization, any Error> {
        .success(Diarization(turns: turns.map { SpeakerTurn(speaker: $0.0, start: $0.1.lowerBound, end: $0.1.upperBound) }))
    }

    @Test func peopleFoundInTheWholeAudioNeedNoSecondTry() async throws {
        let detector = Detector([turns(("a", 0..<3))])
        #expect(try await run(detector, [1..<2, 8..<9]).get().labels == ["Person 1", nil])
        #expect(detector.heard.map(\.count) == [160_000])
    }

    /// Short replies far apart: put one after another they are speech enough.
    @Test(arguments: [false, true]) func nobodyOrAFailureTriesTheLinesAlone(failed: Bool) async throws {
        let first: Result<Diarization, any Error> = failed ? .failure(Broken()) : turns()
        let detector = Detector([first, turns(("b", 0..<1), ("a", 1..<2))])
        #expect(try await run(detector, [2..<3, 5..<6, 8..<9]).get().labels == ["Person 1", "Person 2", nil])
        let heard = try #require(detector.heard.last)
        #expect(heard.count == 48_000) // the third line is next to a's turn there, but has none of its own
        #expect([heard[8_000], heard[24_000], heard[40_000]].map { Int(($0 * 10).rounded()) } == [2, 5, 8])
    }

    @Test func theLinesKeepTheirVoices() async throws {
        let voice = try #require(VoiceSample((0..<256).map { $0 == 3 ? 1 : 0 }))
        let second = Diarization(turns: [SpeakerTurn(speaker: "a", start: 0, end: 1)], windows: [VoiceWindow(speaker: "a", start: 0, end: 2, sample: voice)])
        let found = try await run(Detector([turns(), .success(second)]), [2..<3, 5..<6, 20..<21]).get()
        #expect(found.labels == ["Person 1", nil, nil]) // the last one lies past the audio's end
        #expect(found.samples == [voice, nil, nil])
    }

    @Test func whyNobodyWasFound() async throws {
        #expect(try await run(nil, [1..<2]) == .failure(.noModel))
        #expect(try await run(Detector([turns(), turns()]), [1..<2]) == .failure(.tooShort))
        #expect(try await run(Detector([.failure(Broken()), turns()]), [1..<2]) == .failure(.tooShort))
        #expect(try await run(Detector([turns(), .failure(Broken())]), [1..<2]) == .failure(.failed))
    }
}
