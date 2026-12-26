import AppKit
import Observation
import ShepitCore
import SwiftUI

/// The sidebar's items (window shell design §4.1).
enum WindowSection: String, CaseIterable, Identifiable {
    case home = "Home"
    case meetings = "Meetings"
    case dictations = "Dictations"
    case dictionary = "Dictionary"
    case people = "People"
    case statistics = "Statistics"
    case settings = "Settings"

    var id: String { rawValue }

    /// Its name in the window; the raw value is what the window remembers.
    var title: String {
        switch self {
        case .home: String(localized: "Home")
        case .meetings: String(localized: "Meetings")
        case .dictations: String(localized: "Dictations")
        case .dictionary: String(localized: "Dictionary")
        case .people: String(localized: "People")
        case .statistics: String(localized: "Statistics")
        case .settings: String(localized: "Settings")
        }
    }

    var symbol: String {
        switch self {
        case .home: "house"
        case .meetings: "person.2.wave.2"
        case .dictations: "text.bubble"
        case .dictionary: "character.book.closed"
        case .people: "person.crop.circle"
        case .statistics: "chart.bar"
        case .settings: "gearshape"
        }
    }
}

/// The sections with a model of their own, made once by `AppHost` and kept while the window is closed. A new one is
/// added here and in `MainView.section`.
@MainActor
struct WindowSections {
    let meetings: MeetingsModel
    let dictations: DictationsModel
    let statistics: StatisticsModel
    let people: PeopleModel

    func reload(_ section: WindowSection) {
        switch section {
        case .meetings: meetings.reload()
        case .dictations: dictations.reload()
        case .statistics: statistics.reload()
        case .people: people.reload()
        case .home, .dictionary, .settings: break
        }
    }

    /// The window came back to the front on `section`: Meetings reads notes edited meanwhile in Obsidian or Finder,
    /// Statistics what was recorded meanwhile (its view is kept while the window is closed, so it doesn't appear again).
    /// Dictations reads again only if its store changed meanwhile: with thousands of entries loaded that takes a while.
    func returned(to section: WindowSection) {
        if section == .dictations { dictations.returned() } else { reload(section) }
    }
}

/// What the window shows of the app's live state, kept current by `MainWindow.refresh`.
@MainActor
@Observable
final class WindowModel {
    var home = HomeModel.build(AppSnapshot())
    var setup = Setup.build(AppSnapshot())
    var callSound = CallSound.notAsked
    /// A row of this page of the setup waits for the person, so the blue button is the row's and not Next.
    func waits(_ page: SetupPage) -> Bool {
        switch page {
        case .dictation: setup.next != nil
        case .calls: ![.asking, .asked].contains(callSound) && !home.meeting.recording // recording, Shepit listens already
        case .privacy: false
        }
    }
    /// Why Restart Shepit has to wait now; nil when it can run.
    var restartBlocked: String?
}

/// The setup's Allow… for the calls' sound (first-run wizard design §8), since Shepit started: macOS never says what the
/// person answered, so there is no "allowed".
enum CallSound: Equatable {
    case notAsked, asking, asked
    case failed(String)
}

/// The one window (window shell design §4). Shepit is a regular app with a Dock icon only while it is open.
@MainActor
final class MainWindow: NSObject, NSWindowDelegate {
    let navigation: WindowNavigation
    let sections: WindowSections
    private let live = WindowModel()
    private let model: SettingsModel
    private let actions: WindowActions
    private let snapshot: () -> AppSnapshot
    private let returned: () -> Void
    private var window: NSWindow?

    /// `snapshot` gives the app's state; it is asked only while the window is open. `returned`: the window is in front
    /// again, so what the snapshot is made from is looked up anew.
    init(model: SettingsModel, actions: WindowActions, sections: WindowSections, snapshot: @escaping () -> AppSnapshot,
         returned: @escaping () -> Void) {
        self.model = model
        self.actions = actions
        self.sections = sections
        self.snapshot = snapshot
        self.returned = returned
        navigation = WindowNavigation(meetings: sections.meetings, people: sections.people)
        super.init()
        // Past midnight Today and the other periods move on: the open section reads its period again.
        NotificationCenter.default.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.sections.dictations.markStale() // its Today is yesterday now, wherever the window is
                self.reload(self.navigation.section)
            }
        }
    }

    var isOpen: Bool { window?.isVisible == true }

    /// After a change of state. Nothing is gathered for a closed window.
    func refresh() {
        guard isOpen else { return }
        show(snapshot())
    }

    /// Home and the running transcript from one snapshot.
    private func show(_ snapshot: AppSnapshot) {
        let home = HomeModel.build(snapshot)
        if home != live.home { live.home = home }
        let setup = Setup.build(snapshot)
        if setup != live.setup { live.setup = setup }
        let blocked = InterfaceLanguage.restartBlocked(snapshot)
        if blocked != live.restartBlocked { live.restartBlocked = blocked }
        sections.meetings.setLive(snapshot.meeting)
    }

    /// A meeting was added: chosen if its running transcript was, and listed in the open Meetings section.
    func meetingAdded(_ id: Int) {
        navigation.finished(running: id)
        sections.meetings.added(id)
        reload(.meetings)
        reload(.people)
    }

    /// A dictation kept or deleted, or the history cleared (Dictations look design §6): the Dictations section takes
    /// the change while the window shows it, and otherwise reads again when it is next shown.
    func dictationsChanged(_ change: DictationStore.Change) {
        if isOpen && navigation.section == .dictations {
            sections.dictations.changed(change)
        } else {
            sections.dictations.markStale()
        }
    }

    /// The data of `section` changed (a meeting added): the open window reads it again if it shows that section.
    func reload(_ section: WindowSection) {
        guard isOpen, navigation.section == section else { return }
        sections.reload(section)
    }

    /// `section` nil: the section it had last.
    func show(_ section: WindowSection? = nil) {
        if let section { navigation.section = section }
        let window = self.window ?? makeWindow()
        self.window = window
        NSApp.setActivationPolicy(.regular)
        // activate() is only a request since macOS 14 and is refused while another app is active (seen on 26.4).
        // shortcut: Apple marks this call to be deprecated; if a later macOS ignores it, only the Dock icon works.
        NSApp.activate(ignoringOtherApps: true)
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        show(snapshot()) // once visible: the snapshot then carries the live entries
    }

    private func makeWindow() -> NSWindow {
        let controller = NSHostingController(rootView: MainView(model: model, actions: actions, live: live, sections: sections,
                                                                navigation: navigation))
        // The window keeps its own size, as SwiftUI's ideal one would shrink it, but is never narrower than its content: an
        // open meeting needs 976 pt, and a window set to less showed the middle of it (the author, 2026-12-20).
        controller.sizingOptions = [.minSize]
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        // SwiftUI gives a title to every page but the setup when the window opens on it: "Untitled" (2026-12-26).
        if navigation.setup != nil { window.title = String(localized: "Set up Shepit") }
        window.setContentSize(NSSize(width: 980, height: 640))
        window.isReleasedWhenClosed = false
        window.center()
        window.setFrameAutosaveName("ShepitMain") // after center(): a remembered frame wins
        window.delegate = self
        return window
    }

    /// Also back from the Dock, or after ⌘H: nothing was gathered meanwhile, so Home is as it was then.
    func windowDidBecomeKey(_ notification: Notification) {
        returned()
        sections.returned(to: navigation.section)
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        navigation.endSetup()
        sections.dictations.clearSearch() // as leaving the section does: its view stays while the window is closed
    }
}
