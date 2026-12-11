import Foundation
import Testing
@testable import ShepitCore

struct InterfaceLanguageTests {
    @Test(arguments: [
        (nil, InterfaceLanguage.system), ("not json", .system), ("[1]", .system), ("{}", .system),
        (#"{"interfaceLanguage": "fr"}"#, .system), (#"{"interfaceLanguage": 1}"#, .system),
        (#"{"interfaceLanguage": "system"}"#, .system), (#"{"interfaceLanguage": "en"}"#, .en), (#"{"theme": "dark", "interfaceLanguage": "uk"}"#, .uk),
    ] as [(String?, InterfaceLanguage)])
    func theSettingIsReadRaw(file: String?, language: InterfaceLanguage) {
        #expect(InterfaceLanguage.read(settingsData: file.map { Data($0.utf8) }) == language)
    }

    @Test func eachChoiceSetsItsOwnLanguageOnly() {
        #expect(InterfaceLanguage.system.languages == nil)
        #expect(InterfaceLanguage.en.languages == ["en"])
        #expect(InterfaceLanguage.uk.languages == ["uk"])
    }

    @Test func restartWaitsForADictationAndATranscript() {
        func blocked(_ state: ControllerState = .idle, meeting: MeetingState? = nil) -> Bool {
            var snapshot = AppSnapshot()
            snapshot.state = state
            snapshot.meeting = meeting.map { LiveMeeting(state: $0) }
            return InterfaceLanguage.restartBlocked(snapshot) != nil
        }
        #expect(!blocked())
        #expect(blocked(.recording) && blocked(.transcribing))
        #expect(blocked(meeting: .recording(elapsed: 1, waiting: 0)) && blocked(meeting: .finishing(left: 1)) && blocked(meeting: .detectingSpeakers))
        #expect(!blocked(meeting: .done(speakers: 2)) && !blocked(meeting: .interrupted) && !blocked(meeting: .idle))
    }
}
