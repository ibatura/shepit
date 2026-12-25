import Foundation

/// A note's YAML front matter, as far as Shepit's one-line fields need: what Shepit writes, and what Obsidian and other
/// tools make of it (known bugs design §4.5).
struct FrontMatter {
    /// A field with its lines: a value written on several goes on in indented or empty ones, and in a list's "- " ones.
    /// Comments and empty lines after it are not its own: a change leaves them.
    private struct Field {
        var key: String
        var lines: Range<Int>
        var value: String
    }

    private let fields: [Field]
    /// The line that closes it.
    let close: Int

    /// nil for a note without front matter. `lines`: `lines(of:)`.
    init?(_ lines: [String]) {
        guard lines.first == "---", let close = lines.dropFirst().firstIndex(of: "---") else { return nil }
        let starts = (1..<close).filter { i in lines[i].contains(":") && lines[i].first.map { !" \t-#".contains($0) } == true }
        fields = zip(starts, starts.dropFirst() + [close]).map { start, next in
            let end = lines[start..<next].lastIndex { !$0.allSatisfy(\.isWhitespace) && !$0.hasPrefix("#") }! + 1 // `start` at least
            let colon = lines[start].firstIndex(of: ":")!
            let value = ([lines[start][lines[start].index(after: colon)...]] + lines[(start + 1)..<end].map { $0[...] })
                .map { $0.trimmingCharacters(in: .whitespaces) }
            return Field(key: String(lines[start][..<colon]), lines: start..<end, value: Self.scalar(value))
        }
        self.close = close
    }

    /// nil for a missing or empty one.
    subscript(key: String) -> String? { fields.last { $0.key == key }.flatMap { $0.value.isEmpty ? nil : $0.value } }

    /// The note's lines without the CR of CRLF endings, and without a byte order mark, which some editors put first.
    static func lines(of note: String) -> [String] {
        note.trimmingPrefix("\u{FEFF}").components(separatedBy: "\n").map { $0.hasSuffix("\r") ? String($0.dropLast()) : $0 }
    }

    /// `note` with the line of `key` set to `value`, or removed for nil. A new line goes in where `place` says among the
    /// front matter's lines, else at its end. A note without front matter is returned as it is.
    static func setting(_ note: String, _ key: String, _ value: String?, place: (ArraySlice<String>) -> Int?) -> String {
        let bare = lines(of: note)
        guard let front = FrontMatter(bare) else { return note }
        var lines = note.components(separatedBy: "\n")
        let line = value.map { "\(key): \($0)" + (lines[0].hasSuffix("\r") ? "\r" : "") }
        if let field = front.fields.first(where: { $0.key == key }) {
            lines.replaceSubrange(field.lines, with: line.map { [$0] } ?? [])
        } else if let line {
            lines.insert(line, at: place(bare[1..<front.close]) ?? front.close)
        }
        return lines.joined(separator: "\n")
    }

    /// A YAML double-quoted string.
    static func quoted(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: #"\"#, with: #"\\"#).replacingOccurrences(of: #"""#, with: #"\""#) + "\""
    }

    /// A YAML scalar's text: plain, "double" or 'single' quoted, perhaps folded over more lines, or a block (`|`, `>-`…). Its
    /// lines are joined by a space: every field Shepit reads is one line.
    private static func scalar(_ lines: [String]) -> String {
        let first = lines[0], more = lines.dropFirst().filter { !$0.isEmpty }
        if first.wholeMatch(of: /[|>][0-9+\-]*/) != nil { return more.joined(separator: " ") }
        var text = first
        // A backslash at the end of a double-quoted line joins the next one to it with no space.
        for line in more { text = text.hasSuffix("\\") && first.hasPrefix("\"") ? text.dropLast() + line : text + " " + line }
        guard text.count >= 2, let quote = text.first, quote == text.last, quote == "\"" || quote == "'" else { return text }
        let inner = text.dropFirst().dropLast()
        return quote == "'" ? inner.replacingOccurrences(of: "''", with: "'") : unescaped(inner)
    }

    /// A double-quoted scalar's escapes: `\n`, `\t` and `\r`, the characters by number (`\x41`, `\u0404`, `\U0001F600`), and
    /// any other character as itself (`\"`, `\\`).
    private static func unescaped(_ text: Substring) -> String {
        var out = "", rest = text
        while let c = rest.popFirst() {
            guard c == "\\", let escape = rest.popFirst() else { out.append(c); continue }
            let digits = ["x": 2, "u": 4, "U": 8][escape] ?? 0, number = rest.prefix(digits)
            if digits > 0, number.count == digits, let scalar = UInt32(number, radix: 16).flatMap(Unicode.Scalar.init) {
                out.unicodeScalars.append(scalar)
                rest = rest.dropFirst(digits)
            } else {
                out.append(["n": "\n", "t": "\t", "r": "\r"][escape] ?? escape)
            }
        }
        return out
    }
}
