import Foundation

/// Who said each line of the call, told apart from its audio: at Stop, and by Detect again (known bugs design §4.2).
public enum SpeakerDetection {
    public typealias Detect = @Sendable ([Float]) async throws -> Diarization

    /// `Person N` and, while voices are kept, a voice sample for each line, in order; nil for a line nobody was found for.
    public struct Found: Equatable, Sendable {
        public var labels: [String?]
        public var samples: [VoiceSample?]
    }

    /// `lines`: the call lines' offsets in `audio` (a WAV this app wrote), in seconds, in note order; `detect`: nil without
    /// the model. Tries the whole audio, then, when that finds nobody or fails, the lines alone put one after another: the
    /// detector leaves out a voice with under 2 s of speech in a 10-s window, so a call of short replies gives nobody.
    public static func run(_ audio: URL, lines: [Range<Double>], detect: Detect?) async -> Result<Found, MeetingNote.Undetected> {
        guard let detect else { return .failure(.noModel) }
        do {
            let diarization = try await detect(WAV.read(audio))
            let labels = Speakers.assign(lines, turns: diarization.turns)
            if labels.contains(where: { $0 != nil }) {
                return .success(Found(labels: labels, samples: Voices.lineSamples(lines, diarization)))
            }
        } catch {
            NSLog("Shepit speaker detection, the whole audio: %@", loggable(error))
        }
        do {
            let speech = Voices.speech(of: lines, upTo: .infinity, within: try WAV.count(audio))
            let diarization = try await detect(WAV.read(audio, speech.ranges))
            // Only by overlap: the nearest turn here can be the next line's, spoken minutes later.
            let labels = Speakers.assign(speech.lines, turns: diarization.turns, within: nil)
            guard labels.contains(where: { $0 != nil }) else { return .failure(.tooShort) }
            let samples = zip(labels, Voices.lineSamples(speech.lines, diarization)).map { $0 == nil ? nil : $1 }
            let left = lines.count - labels.count // lines past the audio's end
            return .success(Found(labels: labels + Array(repeating: nil, count: left), samples: samples + Array(repeating: nil, count: left)))
        } catch {
            NSLog("Shepit speaker detection, the lines alone: %@", loggable(error))
            return .failure(.failed)
        }
    }
}
