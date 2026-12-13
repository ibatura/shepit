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
        #expect(InterfaceLanguage.en.languages(macOS: ["uk"]) == ["en"])
        #expect(InterfaceLanguage.uk.languages(macOS: ["en"]) == ["uk"])
    }

    @Test(arguments: [
        (["uk-UA", "en"], "uk"), (["uk"], "uk"), (["en-GB", "uk"], "en"), (["ru", "uk", "en"], "en"), (["de"], "en"), ([], "en"),
    ] as [([String], String)])
    func sameAsMacOSIsUkrainianOnlyWhenMacOSStartsWithIt(macOS: [String], language: String) {
        #expect(InterfaceLanguage.system.languages(macOS: macOS) == [language])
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

    @Test(arguments: zip(["d MMMM (EEEE)", "d MMM", "d MMM, HH:mm", "EEE HH:mm"], ["11 грудня (пʼятниця)", "11 груд.", "11 груд., 14:05", "пт 14:05"]))
    func datesAreShownInUkrainian(format: String, shown: String) {
        #expect(DateFormatter.shown(format, utc, locale: Locale(identifier: "uk")).string(from: friday) == shown)
    }

    @Test func aMonthTitleHasItsFirstLetterRaised() {
        #expect(DateFormatter.shown("LLLL yyyy", utc, locale: Locale(identifier: "uk")).title(from: friday) == "Грудень 2026")
        #expect(DateFormatter.shown("LLLL yyyy", utc, locale: Locale(identifier: "en_US_POSIX")).title(from: friday) == "December 2026")
    }

    /// The tests' bundle has no translations, so dates there stay English on any Mac, as the words do.
    @Test func withoutUkrainianInTheBundleDatesAreEnglish() {
        #expect(InterfaceLanguage.shownLocale.identifier == "en_US_POSIX")
        #expect(DateFormatter.shown("d MMMM (EEEE)", utc).string(from: friday) == "11 December (Friday)")
    }
}

private let utc = { var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "UTC")!; return calendar }()
private let friday = utc.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 14, minute: 5))!
