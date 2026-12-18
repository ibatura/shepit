/// What the engine writes into a meeting that nobody said (known bugs design §4.3).
enum Inventions {
    /// Whole entries that are never real: "Увага на екран" is how Whisper hears «Угу, бувайте» at the end of a call
    /// (13 of 32 spoken by a system voice, 2026-12-18).
    private static let phrases: Set<String> = ["увага на екран"]

    /// Whether `text`, a whole entry, is one of them, or only reads the dictionary back: on a chime Whisper writes a run of
    /// `terms` as the prompt gave them. One term alone can be real. A lone «Дякую», which it writes on chimes too, stays:
    /// nothing measured tells it from a spoken one (§12).
    static func isInvented(_ text: String, terms: [String]) -> Bool {
        if phrases.contains(DictionaryRules.normalize(text)) { return true }
        let read = text.split(separator: ",").map { DictionaryRules.normalize(String($0)) }.filter { !$0.isEmpty }
        return read.count > 1 && terms.map(DictionaryRules.normalize).contains(read)
    }
}
