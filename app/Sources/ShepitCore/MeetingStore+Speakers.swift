import Foundation

/// Detect again (known bugs design §4.2).
extension MeetingStore {
    /// Gives the call's lines the people just `found` for `kept` (in that order), each a new `Person N`, as Stop would have:
    /// in the store, with their voice samples, and in the note, whose ⚠ line about them goes. Only lines still under the
    /// call's label, in seconds that have as many lines as then: one given to someone meanwhile stays theirs. False, and
    /// nothing changes, when no line is left to give.
    public func placeSpeakers(_ meeting: Meeting, _ kept: [KeptCall.Line], _ found: SpeakerDetection.Found) throws -> Bool {
        let now = try lines(meeting.id)
        let counts = Dictionary(grouping: now, by: \.place.timestamp).mapValues(\.count)
        let open = Set(now.filter { MeetingNote.isCallLabel($0.current) }.map(\.place))
        let given = kept.indices.filter { found.labels[$0] != nil && open.contains(kept[$0].place) && counts[kept[$0].timestamp] == kept[$0].of }
        guard !given.isEmpty else { return false }
        try change([meeting], note: { MeetingNote.settingUndetected($0, nil) }) {
            var people: [String: String] = [:]
            for i in given {
                guard let label = found.labels[i] else { continue }
                let person = try people[label] ?? newPerson(meeting.id)
                people[label] = person
                let place = kept[i].place
                try sqlite.run("UPDATE lines SET original = ?, current = ? WHERE meeting = ? AND timestamp = ? AND ord = ?",
                               [person, person, meeting.id, place.timestamp, place.order])
                guard let sample = found.samples[i] else { continue }
                try sqlite.run("INSERT OR REPLACE INTO samples (meeting, timestamp, ord, vector) VALUES (?, ?, ?, ?)",
                               [meeting.id, place.timestamp, place.order, sample.blob])
            }
        }
        return true
    }

    /// Nobody was found again, for another reason than the note says ("the model isn't downloaded").
    public func setUndetected(_ meeting: Meeting, _ why: MeetingNote.Undetected) throws {
        try change([meeting], note: { MeetingNote.settingUndetected($0, why) }) {}
    }
}
