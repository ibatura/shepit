import Testing
@testable import ShepitCore

// Ported from tests/test_overlay.lua.
struct OverlayLayoutTests {
    @Test func formatElapsed() {
        #expect(OverlayLayout.formatElapsed(0) == "0:00")
        #expect(OverlayLayout.formatElapsed(7.9) == "0:07")
        #expect(OverlayLayout.formatElapsed(65) == "1:05")
        #expect(OverlayLayout.formatElapsed(-1) == "0:00")
    }

    @Test func tailTextKeepsShortTextAndCutsLongTextAtAWordBoundary() {
        #expect(OverlayLayout.tailText("Привіт світ", 50) == "Привіт світ")
        #expect(OverlayLayout.tailText("один два три чотири", 12) == "…три чотири")
        #expect(OverlayLayout.tailText("", 10) == "")
    }

    @Test func tailTextCountsCharactersNotBytes() {
        let s = String(repeating: "ї", count: 30)
        #expect(OverlayLayout.tailText(s, 40) == s)
    }

    @Test func tailTextWithNoSpacesCutsByCharacters() {
        #expect(OverlayLayout.tailText("абвгдежзик", 5) == "…жзик")
    }

    @Test func colorParses6And8DigitHexOpacityOverridesAlpha() {
        #expect(OverlayLayout.color("#FF8000") == .init(red: 1, green: 128.0 / 255, blue: 0, alpha: 1))
        #expect(OverlayLayout.color("#00000080").alpha == 128.0 / 255)
        #expect(OverlayLayout.color("#141414", alpha: 0.5).alpha == 0.5)
    }

    @Test func panelFramePositionsThePanelOnTheScreen() {
        let screen = OverlayLayout.Rect(x: 0, y: 25, w: 1000, h: 800)
        func frame(_ position: String) -> OverlayLayout.Rect {
            OverlayLayout.panelFrame(screen: screen, width: 500, height: 100, position: position)
        }
        #expect(frame("bottom") == .init(x: 250, y: 25 + 800 - 100 - 80, w: 500, h: 100))
        #expect(frame("top").y == 25 + 80)
        #expect(frame("center").y == 25 + 350)
    }

    /// Seven columns in mirrored pairs (dictation look design §4), each within `low...1`.
    private func expectRhombus(_ scales: [Double], low: Double) {
        #expect(scales.count == 7)
        guard scales.count == 7 else { return }
        for i in 0..<3 { #expect(scales[i] == scales[6 - i]) }
        for scale in scales { #expect(scale >= low - 1e-9 && scale <= 1) }
    }

    private func close(_ a: [Double], _ b: [Double]) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-9 }
    }

    @Test func meterScalesAreMirroredAndInRange() {
        #expect(close(OverlayLayout.meterScales([0, 0, 0, 0]), Array(repeating: 0.45, count: 7)))
        #expect(close(OverlayLayout.meterScales([1, 1, 1, 1]), Array(repeating: 1, count: 7)))
        let clamped = OverlayLayout.meterScales([2, -1, 0.5, 0.25])
        expectRhombus(clamped, low: 0.45)
        // The middle column follows the lowest band, the outer ones the highest.
        #expect(close(clamped, [0.5875, 0.725, 0.45, 1, 0.45, 0.725, 0.5875]))
        // A missing band is silence.
        #expect(close(OverlayLayout.meterScales([]), Array(repeating: 0.45, count: 7)))
        #expect(close(OverlayLayout.meterScales([1]), [0.45, 0.45, 0.45, 1, 0.45, 0.45, 0.45]))
    }

    @Test func waveScalesAreMirroredInRangeAndMove() {
        for t in [0, 0.1, 0.37, 0.9, 5.5] { expectRhombus(OverlayLayout.waveScales(at: t), low: 0.55) }
        #expect(OverlayLayout.waveScales(at: 0)[3] != OverlayLayout.waveScales(at: 0.3)[3])
        #expect(close(OverlayLayout.waveScales(at: 0.4), OverlayLayout.waveScales(at: 1.6))) // a 1.2 s period
        // Each pair 0.15 s after the one inside it: column 2 (pair 1) at t + 0.15 is column 3 (pair 0) at t.
        #expect(abs(OverlayLayout.waveScales(at: 0.55)[2] - OverlayLayout.waveScales(at: 0.4)[3]) < 1e-9)
        #expect(abs(OverlayLayout.waveScales(at: 0.7)[0] - OverlayLayout.waveScales(at: 0.4)[2]) < 1e-9)
    }
}
