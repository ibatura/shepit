import AppKit
import Testing
@testable import Shepit

struct OverlayPanelTests {
    /// A misspelt symbol name would draw nothing, with no error (dictation look design §6).
    @Test func everyNoticeSymbolExists() {
        for symbol in NoticeSymbol.allCases {
            #expect(NSImage(systemSymbolName: symbol.rawValue, accessibilityDescription: nil) != nil, "\(symbol)")
        }
    }

    /// Only a new state shows the panel: a late draft or a missing microphone's line never brings it up.
    @MainActor @Test func aDraftOrARecordingNoticeAloneShowsNothing() {
        let panel = OverlayPanel(style: { .defaults }, tail: { _ in [] })
        panel.preview("Привіт")
        panel.recordingNotice("Microphone not found")
        #expect(panel.shownFrame == nil)
    }
}
