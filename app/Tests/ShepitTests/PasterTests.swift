import AppKit
import Testing
@testable import Shepit

// First-run wizard design §4.1: a dictation into Shepit's own window needs no Accessibility.
@MainActor
struct PasterTests {
    @Test func aDictationGoesIntoShepitsOwnFieldOnlyWhenItIsMeantForIt() {
        let field = NSTextView()
        func goes(active: Bool = true, beganHere: Bool = true, refocus: Bool = true, into responder: NSResponder?) -> Bool {
            Paster.ownField(active: active, beganHere: beganHere, refocus: refocus, responder: responder) != nil
        }
        #expect(goes(into: field))
        #expect(goes(beganHere: false, refocus: false, into: field)) // begun elsewhere, but it goes where the person is now
        #expect(!goes(beganHere: false, into: field)) // back to the app it began in
        #expect(!goes(active: false, into: field)) // the person went to another app
        #expect(!goes(into: nil) && !goes(into: NSView()))
        field.isEditable = false
        #expect(!goes(into: field))
    }

    @Test func itReplacesWhatIsSelected() {
        let field = NSTextView()
        field.string = "one two"
        field.setSelectedRange(NSRange(location: 4, length: 3))
        field.insertText("три", replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(field.string == "one три")
    }
}
