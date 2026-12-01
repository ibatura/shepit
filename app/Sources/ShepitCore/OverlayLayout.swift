import Foundation

/// Pure layout of the floating panel (port of the helpers in overlay.lua).
/// Coordinates are top-down, like the Lua canvas: y grows downwards from the panel's top edge.
public enum OverlayLayout {
    public static let margin = 80.0 // distance from the screen edge for top/bottom positions
    public static let frameSeconds = 0.06
    public static let fftSamples = 1024

    public struct Rect: Equatable, Sendable {
        public var x, y, w, h: Double

        public init(x: Double, y: Double, w: Double, h: Double) {
            self.x = x
            self.y = y
            self.w = w
            self.h = h
        }
    }

    public struct RGBA: Equatable, Sendable {
        public var red, green, blue, alpha: Double
    }

    public static func formatElapsed(_ seconds: Double) -> String {
        let s = max(0, Int(seconds.rounded(.down)))
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    /// The end of `text` in at most `maxChars` characters, cut at a word boundary, with a leading "…".
    public static func tailText(_ text: String, _ maxChars: Int) -> String {
        guard text.count > maxChars else { return text }
        let cut = String(text.suffix(maxChars - 1))
        if let space = cut.firstIndex(where: \.isWhitespace) {
            let word = cut[space...].drop(while: \.isWhitespace)
            if !word.isEmpty { return "…" + word }
        }
        return "…" + cut
    }

    /// `#RRGGBB` or `#RRGGBBAA`; `alpha` overrides the hex alpha.
    public static func color(_ hex: String, alpha: Double? = nil) -> RGBA {
        let digits = Array(hex.dropFirst())
        func byte(_ i: Int) -> Double {
            guard i + 2 <= digits.count, let value = UInt8(String(digits[i..<i + 2]), radix: 16) else { return 0 }
            return Double(value) / 255
        }
        return RGBA(red: byte(0), green: byte(2), blue: byte(4), alpha: alpha ?? (digits.count == 8 ? byte(6) : 1))
    }

    /// The rhombus meter (dictation look design §4): four bands, the lowest in the middle column, mirrored into
    /// seven columns, each scaled about its middle from 0.45 (silence) to 1 (loud).
    public static func meterScales(_ bands: [Float]) -> [Double] {
        rhombus((0..<4).map { band in scale(band < bands.count ? Double(bands[band]) : 0, low: 0.45) })
    }

    /// The meter while transcribing: each pair swells in turn from the middle out, a 1.2 s wave between 0.55 and 1.
    public static func waveScales(at seconds: Double) -> [Double] {
        rhombus((0..<4).map { pair in scale(0.5 + 0.5 * sin(2 * .pi * (seconds / 1.2 - Double(pair) * 0.125)), low: 0.55) })
    }

    /// `level` 0…1 (clamped) to `low`…1; exactly 1 at full level.
    private static func scale(_ level: Double, low: Double) -> Double {
        1 - (1 - low) * (1 - min(1, max(0, level)))
    }

    /// Pairs from the middle out to the seven columns, left to right.
    private static func rhombus(_ pairs: [Double]) -> [Double] {
        pairs.reversed() + pairs.dropFirst()
    }

    /// The panel's frame on `screen` (top-down coordinates).
    public static func panelFrame(screen: Rect, width: Double, height: Double, position: String) -> Rect {
        let x = screen.x + (screen.w - width) / 2
        let y: Double = switch position {
        case "top": screen.y + margin
        case "center": screen.y + (screen.h - height) / 2
        default: screen.y + screen.h - height - margin
        }
        return Rect(x: x, y: y, w: width, h: height)
    }
}
