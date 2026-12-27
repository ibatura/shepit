import AppKit
import Observation
import ShepitCore

/// What the Meetings section shows (Meetings design §5–8). The list comes from the store and is read when the section
/// appears, when the window becomes active and after a meeting is added; the chosen note is read off the main thread.
/// Changes go through `MeetingStore`, which keeps the store and the note together.
@MainActor
@Observable
final class MeetingsModel {
    enum Selection: Hashable {
        case running, meeting(Int)
    }

    struct Open: Equatable {
        enum Content: Equatable {
            case reading, missing, page(MeetingPage.Page)
        }

        var meeting: MeetingStore.Meeting
        var content: Content
        /// Every real name Shepit knows, for the name fields.
        var suggestions: [String] = []
    }

    /// What the section asks before it changes or removes something.
    enum Question: Equatable {
        case merge(meeting: Int, person: String, into: String, name: String)
        case reset(meeting: Int)
        /// Delete all their lines…: the lines shown as theirs, by `name`.
        case deleteLines(meeting: Int, name: String, lines: Set<MeetingNote.Place>)
        case remove(MeetingStore.Meeting)
        case trash(MeetingStore.Meeting)
    }

    /// A message for an alert: a change that could not be made, or what Add notes… did.
    struct Notice: Equatable {
        var title: String
        var message: String
    }

    /// Import names while its sheet is open (import names design §6).
    struct Importing: Identifiable {
        var meeting: Int
        var sheet: NameImport.Sheet
        var id: Int { meeting }
    }

    private(set) var meetings: [MeetingStore.Meeting] = []
    private(set) var missing: Set<Int> = []
    /// The meetings whose call is kept for Detect again, with when its audio is deleted (known bugs design §4.2); read with
    /// the list.
    private(set) var kept: [Int: Date] = [:]
    /// The speaker detection model is on this Mac, as of the last read of the list.
    private(set) var canDetect = false
    /// The meeting Detect again works on.
    private(set) var detecting: Int?
    private(set) var live: LiveMeeting?
    private(set) var open: Open?
    var question: Question?
    var notice: Notice?
    var importing: Importing?
    /// A transcript file is being read and lined up.
    private(set) var importBusy = false
    /// Counts Cancels of a merge question: a name field that is still being edited then drops what was typed.
    private(set) var cancels = 0
    /// Counts the changes started and the pages read: the page takes its anchor when a change starts, while the old page
    /// is still drawn, and keeps its place when the next page is read (meeting page design §4.3).
    private(set) var edits = 0
    private(set) var reads = 0
    /// Whether the last change ran: the page keeps its place after one that did, and after a failed one, whose page is
    /// read as it was, drops its anchor. Not the notice, which a change that ran also shows (Recognise voices again).
    @ObservationIgnored private(set) var changed = false
    /// Join lines: one person's lines read as paragraphs (transcript format design §5); the window remembers it.
    var joinLines: Bool {
        didSet { defaults.set(joinLines, forKey: "meetingJoinLines") }
    }
    var selection: Selection? {
        didSet {
            guard selection != oldValue else { return }
            if case .meeting(let id) = selection { defaults.set(id, forKey: "meetingSelection") }
            load()
        }
    }

    @ObservationIgnored let store: MeetingStore
    @ObservationIgnored private let settings: () -> ShepitCore.Settings
    @ObservationIgnored private let speakers: () -> SpeakerDetection.Detect?
    /// Where the kept calls are (`KeptCall`); nil: nowhere, as in the tests, whose removed meetings must not delete the
    /// author's.
    @ObservationIgnored private let calls: URL?
    /// `meeting-names.json`; nil: none, as in the tests, which must not write the author's.
    @ObservationIgnored private let names: URL?
    @ObservationIgnored private let defaults: UserDefaults
    /// The meeting added last: Name people on the "Transcript ready" panel opens it.
    @ObservationIgnored private var lastAdded: Int?
    /// The read of the chosen meeting under way.
    @ObservationIgnored private(set) var reading: Task<Void, Never>?

    /// `settings`: the meetings folder, `meetingFileName` and your name, as they are now; `speakers`: speaker detection, nil
    /// without its model.
    init(store: MeetingStore, settings: @escaping () -> ShepitCore.Settings, speakers: @escaping () -> SpeakerDetection.Detect? = { nil },
         calls: URL? = nil, names: URL? = nil, defaults: UserDefaults = .standard) {
        self.store = store
        self.settings = settings
        self.speakers = speakers
        self.calls = calls
        self.names = names
        self.defaults = defaults
        joinLines = defaults.object(forKey: "meetingJoinLines") as? Bool ?? true
        let remembered = defaults.integer(forKey: "meetingSelection")
        selection = remembered == 0 ? nil : .meeting(remembered)
    }

    /// The list again, and the chosen meeting's note.
    func reload() {
        do {
            meetings = try store.meetings()
        } catch {
            NSLog("Shepit meetings list: %@", loggable(error))
        }
        missing = Set(meetings.filter { !FileManager.default.fileExists(atPath: $0.path) }.map(\.id))
        readKept()
        load()
    }

    private func readKept() {
        kept = calls.map { KeptCall.all(of: meetings, in: $0, hours: settings().failedAudioHours, now: Date()) } ?? [:]
        canDetect = speakers() != nil
    }

    /// Every refresh of the open window: the running transcript from the snapshot.
    func setLive(_ meeting: LiveMeeting?) {
        if meeting != live { live = meeting }
    }

    /// What a back or forward step to `choice` is called in its hint (back and forward design §5–6); nil when it is gone:
    /// a removed meeting, a transcript no longer running. Asked of the store, as the list is read only when the section
    /// appears; a read that fails names nothing ("") rather than dropping the step.
    func describe(_ choice: Selection) -> String? {
        switch choice {
        case .running: return live == nil ? nil : String(localized: "the running transcript")
        case .meeting(let id):
            do { return try store.meeting(id).map { MeetingPage.title($0.title, $0.app) } } catch { return "" }
        }
    }

    /// A meeting was added (nil: one could not be). When it is the running transcript that finished (chosen as `.running`),
    /// it stays chosen.
    func added(_ id: Int?) {
        lastAdded = id
        if let id, selection == .running { selection = .meeting(id) }
    }

    /// Name people on the "Transcript ready" panel: the meeting just added.
    func chooseLastAdded() {
        if let lastAdded { selection = .meeting(lastAdded) }
    }

    private func load() {
        reading?.cancel()
        guard case .meeting(let id) = selection, let meeting = meetings.first(where: { $0.id == id }) else {
            open = nil
            return
        }
        guard !missing.contains(id) else {
            open = Open(meeting: meeting, content: .missing)
            reads += 1 // a change to a note gone since it was opened ends here: its anchor goes
            return
        }
        if open?.meeting.id != id { open = Open(meeting: meeting, content: .reading) } // a re-read keeps the old page: no flicker
        let url = URL(fileURLWithPath: meeting.path)
        // Off the main thread (meeting page design §9): a note in iCloud Drive that macOS has offloaded is downloaded on
        // read, and the store is read on a connection of its own, at the same moment as the note.
        reading = Task {
            let read = try? await MeetingStore.read(in: store.file) { store in
                (text: try? String(contentsOf: url, encoding: .utf8), people: (try? store.people(id)) ?? [],
                 lines: (try? store.lines(id)) ?? [], names: (try? store.knownNames()) ?? [])
            }
            guard !Task.isCancelled, selection == .meeting(id) else { return }
            defer { reads += 1 }
            guard let read, let text = read.text else {
                missing.insert(id)
                open = Open(meeting: meeting, content: .missing)
                return
            }
            let page = MeetingPage.page(people: read.people, lines: read.lines, you: meeting.you,
                                        entries: MeetingNote.parse(text).entries, start: meeting.start)
            open = Open(meeting: meeting, content: .page(page), suggestions: read.names)
        }
    }

    /// Copy: the note without its front matter, its lines joined as the window shows them while Join lines is on.
    /// The note is read off the main thread (meeting page design §9).
    func copyText(_ meeting: MeetingStore.Meeting) async -> String? {
        let url = URL(fileURLWithPath: meeting.path)
        guard let text = await Task.detached(operation: { try? String(contentsOf: url, encoding: .utf8) }).value,
              let lines = joinLines ? (try? store.lines(meeting.id)) : [] else { return nil }
        return MeetingPage.copied(text, lines: lines, start: meeting.start)
    }

    // MARK: Changes (Meetings design §8)

    // Each change names its meeting: a field saved when it loses focus can be saved after another meeting was chosen.

    /// A name typed for a person: saved, or a merge question when another person of the meeting has it.
    func name(_ meeting: Int, person: String, typed: String) async {
        let people = (try? store.people(meeting)) ?? []
        let name = MeetingPage.name(typed)
        // Unchanged when it shows the same: a person without a name shows its label. A cleared name is a change, also one
        // that is the label's.
        let now = people.first { $0.key == person }?.name
        guard name != now, name != person || now != nil else { return }
        if let name, let other = MeetingPage.clash(people: people, lines: (try? store.lines(meeting)) ?? [], person: person, name: name) {
            question = .merge(meeting: meeting, person: person, into: other, name: name)
            return
        }
        await change(meeting) { try store.setName(meeting, person: person, to: name) }
    }

    /// Remember voices: Recognise voices again works only while it is on (meeting page design §6.1).
    var remembersVoices: Bool { settings().rememberVoices }

    /// Recognise voices again (meeting page design §6): the meeting's people nobody named yet, by every print there is now,
    /// read off the main thread; then who was named, or why nobody. Nothing while Remember voices is off.
    func recogniseAgain(_ id: Int) async {
        guard let result = await recognise(id) else { return }
        await reading?.value // the alert over the page with the new names
        let text = MeetingPage.recognised(result)
        notice = Notice(title: text.title, message: text.message)
    }

    /// nil when Remember voices is off or it failed, which it says.
    private func recognise(_ id: Int) async -> MeetingStore.Recognition? {
        guard remembersVoices, let meeting = meetings.first(where: { $0.id == id }) else { return nil }
        do {
            let prints = try await MeetingStore.prints(in: store.file, except: id)
            return await edit(id) { try store.recognise($0, prints: prints) }
        } catch {
            failed("Can't recognise voices in \(file(meeting.path))", error)
            return nil
        }
    }

    // MARK: Detect again (known bugs design §4.2)

    /// Speaker detection on the kept call, in the background. People found get their lines, and their names by voice as a
    /// finished transcript's do; nobody found, an alert says why and the audio stays until its time is up. Not while a
    /// transcript runs: both need the Neural Engine.
    func detectAgain(_ id: Int) async {
        defer { readKept() }
        guard detecting == nil, live == nil, let detect = speakers(), let meeting = meetings.first(where: { $0.id == id }),
              let call = keptCall(of: meeting) else { return }
        detecting = id
        let result = await SpeakerDetection.run(call.audio, lines: call.lines.map(\.offsets), detect: detect)
        detecting = nil
        guard keptCall(of: meeting) != nil else { return } // deleted meanwhile, perhaps with its meeting
        switch result {
        case .success(let found):
            guard let placed = await edit(id, { try store.placeSpeakers($0, call.lines, found) }) else { return }
            deleteAudio(meeting) // of no more use either way
            if placed {
                _ = await recognise(id)
            } else {
                notice = Notice(title: String(localized: "People not told apart"),
                                message: String(localized: "The lines have changed since the call, so the people found can't be matched to them."))
            }
        case .failure(let why):
            await edit(id) { try store.setUndetected($0, why) }
            notice = Notice(title: String(localized: "People not told apart"), message: why.text)
        }
    }

    private func keptCall(of meeting: MeetingStore.Meeting) -> KeptCall.Found? {
        calls.flatMap { KeptCall.find(meeting.start, in: $0, hours: settings().failedAudioHours, now: Date()) }
    }

    func deleteAudio(_ meeting: MeetingStore.Meeting) {
        if let calls { KeptCall.delete(meeting.start, in: calls) }
        readKept()
    }

    func merge(_ meeting: Int, person: String, into: String) async {
        await change(meeting) { try store.merge(meeting, person: person, into: into) }
    }

    func give(_ meeting: Int, line: MeetingNote.Place, to person: String) async {
        await change(meeting) { try store.give(meeting, line: line, to: person) }
    }

    /// The new person's key, to highlight them (meeting page design §5); nil when the change failed.
    func giveToNewPerson(_ meeting: Int, line: MeetingNote.Place) async -> String? {
        await change(meeting) {
            let new = try store.newPerson(meeting)
            try store.give(meeting, line: line, to: new)
            return new
        }
    }

    /// Delete line, and the answer to Delete all their lines… (the author, 2026-11-19).
    func delete(_ meeting: Int, lines: Set<MeetingNote.Place>) async {
        await edit(meeting) { try store.delete($0, lines: lines) }
    }

    /// The meeting's name (§8): the store, the note's title and file name, `meeting-names.json`. False when it failed.
    /// The note is read off the main thread first, as `edit` does (meeting page design §9).
    @discardableResult func rename(_ meeting: MeetingStore.Meeting, typed: String) async -> Bool {
        let title = MeetingPage.name(typed)
        guard title != meeting.title else { return true }
        await warm([URL(fileURLWithPath: meeting.path)])
        // As it is now: renamed again, moved or removed while its note was read.
        guard let meeting = meetings.first(where: { $0.id == meeting.id }), !missing.contains(meeting.id) else {
            failed("Can't rename \(file(meeting.path))", CocoaError(.fileNoSuchFile))
            return false
        }
        guard title != meeting.title else { return true }
        do {
            try store.rename(meeting, to: title, template: settings().meetingFileName, namesFile: names)
        } catch {
            failed("Can't rename \(file(meeting.path))", error)
            return false
        }
        reload()
        return true
    }

    /// Import names… (import names design §6): a Teams or Zoom `.vtt`, or a Meet Caption Saver `.txt`, of the open meeting.
    func importNames() {
        guard let file = choose(message: String(localized: "Choose the transcript Teams, Zoom or Google Meet saved of this meeting"), prompt: String(localized: "Import"),
                                several: false, types: ["vtt", "txt"], in: Paths.home.appending(path: "Downloads"))?.first else { return }
        Task { await importNames(from: file) }
    }

    /// The file is read and lined up off the main thread; only its speakers and times are kept, while the sheet is open.
    func importNames(from file: URL) async {
        guard case .meeting(let id) = selection, let meeting = meetings.first(where: { $0.id == id }), !importBusy else { return }
        let lines = Result { try store.lines(id) }, people = (try? store.people(id)) ?? []
        importBusy = true
        let aligned = await Task.detached {
            Result { try NameImport.align(lines.get(), start: meeting.start, duration: meeting.duration, SpeakerTranscript.cues(contentsOf: file)) }
        }.value
        importBusy = false
        guard selection == .meeting(id) else { return } // another meeting was chosen meanwhile
        switch aligned {
        case .success(let alignment):
            importing = Importing(meeting: id, sheet: NameImport.sheet(file: file.lastPathComponent, alignment: alignment, people: people,
                                                                      you: meeting.you))
        case .failure(let error):
            notice = Notice(title: String(localized: "Can't import names from \(file.lastPathComponent)"), message: error.localizedDescription)
        }
    }

    /// Apply names: what is ticked in the sheet, merges then names, in the store and the note together (§7).
    func applyNames(_ meeting: Int, _ sheet: NameImport.Sheet) async {
        importing = nil
        let (merges, names) = sheet.changes
        await change(meeting) {
            for merge in merges { try store.merge(meeting, person: merge.person, into: merge.into) }
            for (person, name) in names { try store.setName(meeting, person: person, to: name) }
        }
    }

    /// Add notes… (§4): notes made before the meetings list, or kept elsewhere.
    func addNotes() {
        let settings = settings()
        guard let notes = choose(message: String(localized: "Choose meeting notes to add to the list"), prompt: String(localized: "Add"), several: true,
                                 in: settings.meetingsFolderURL(home: Paths.home)) else { return }
        Task { await add(notes: notes) }
    }

    /// Add notes…'s files, read off the main thread first (meeting page design §9).
    func add(notes: [URL]) async {
        await warm(notes)
        let settings = settings()
        // The note being recorded is listed when it is finished. Already listed (nil), not a transcript or unreadable (throws): skipped.
        let added = notes.filter { $0.path != live?.note && (try? store.add(note: $0, you: settings.myName())) != nil }.count
        let skipped = notes.count - added
        notice = Notice(title: counted(added, one: "1 note added", other: "\(added) notes added"),
                        message: skipped == 0 ? "" : String(localized: "\(skipped) skipped: already in the list, being recorded, not a transcript, or can't be read."))
        reload()
    }

    /// Locate note…: another file becomes this meeting's note; its entries are paired again.
    func locate() {
        guard let meeting = open?.meeting,
              let url = choose(message: String(localized: "Where is the note of “\(MeetingPage.title(meeting.title, meeting.app))”?"), prompt: String(localized: "Use this note"),
                               several: false, in: URL(fileURLWithPath: meeting.path).deletingLastPathComponent())?.first else { return }
        use(url, for: meeting)
    }

    /// The note chosen for a meeting, unless it is another one's: the same file, also through a link or in another letter
    /// case (known bugs design §4.5).
    func use(_ url: URL, for meeting: MeetingStore.Meeting) {
        let chosen = Self.identity(url.path)
        let same = { (path: String) in path == url.path || (chosen != nil && chosen?.isEqual(Self.identity(path)) == true) }
        if let note = live?.note, same(note) {
            notice = Notice(title: String(localized: "Can't use this note"), message: String(localized: "It is the transcript being recorded now."))
            return
        }
        if let other = meetings.first(where: { $0.id != meeting.id && same($0.path) }) {
            notice = Notice(title: String(localized: "Can't use this note"),
                            message: String(localized: "It is already in the list as “\(MeetingPage.title(other.title, other.app))”."))
            return
        }
        do {
            try store.relink(meeting.id, path: url.path)
        } catch {
            failed("Can't use \(file(url.path))", error)
        }
        reload()
    }

    /// The answer to `question`.
    func answer(_ question: Question, yes: Bool) async {
        self.question = nil
        guard yes else {
            if case .merge = question { cancels += 1 }
            return
        }
        switch question {
        case .merge(let meeting, let person, let into, _): await merge(meeting, person: person, into: into)
        case .reset(let meeting): await change(meeting) { try store.reset(meeting) }
        case .deleteLines(let meeting, _, let lines): await delete(meeting, lines: lines)
        case .remove(let meeting): remove(meeting, trash: false)
        case .trash(let meeting): remove(meeting, trash: true)
        }
    }

    private func remove(_ meeting: MeetingStore.Meeting, trash: Bool) {
        do {
            try store.remove(meeting, trash: trash)
            deleteAudio(meeting)
        } catch {
            failed("Can't remove \(file(meeting.path))", error)
        }
        if selection == .meeting(meeting.id) { selection = nil }
        reload()
    }

    @discardableResult private func change<T>(_ id: Int, _ body: () throws -> T) async -> T? {
        await edit(id) { try store.change([$0], body) }
    }

    /// The note is read off the main thread first, as People does: a note in iCloud Drive that macOS has offloaded is
    /// downloaded on read, and the change reads and writes it on the main thread. What `body` returned; nil when it
    /// didn't run. Every change, also one that can't start, ends in a read of the page (meeting page design §4.3).
    @discardableResult private func edit<T>(_ id: Int, _ body: (MeetingStore.Meeting) throws -> T) async -> T? {
        edits += 1
        var value: T?
        defer {
            changed = value != nil
            load()
        }
        guard let meeting = meetings.first(where: { $0.id == id }), !missing.contains(id) else { return nil }
        await warm([URL(fileURLWithPath: meeting.path)])
        // Moved or deleted since it was opened: nothing changes (the store's change would skip the note and change only
        // the database), and the meeting shows "note not found".
        guard FileManager.default.fileExists(atPath: meeting.path) else {
            missing.insert(id)
            failed("Can't change \(file(meeting.path))", CocoaError(.fileNoSuchFile))
            return nil
        }
        do {
            value = try body(meeting)
            // Every line of the call has its person now: nothing is left to detect again.
            if kept[id] != nil, let lines = try? store.lines(id), !lines.contains(where: { MeetingNote.isCallLabel($0.current) }) { deleteAudio(meeting) }
        } catch {
            failed("Can't change \(file(meeting.path))", error)
        }
        return value
    }

    /// `title` names the note, so a note that couldn't be changed gives only the reason.
    private func failed(_ title: LocalizedStringResource, _ error: Error) {
        notice = Notice(title: String(localized: title), message: (error as? MeetingStore.NoteNotChanged)?.reason ?? error.localizedDescription)
    }

    private func file(_ path: String) -> String { URL(fileURLWithPath: path).lastPathComponent }

    /// What tells a file from every other, whatever its path reads; nil for a missing one.
    private static func identity(_ path: String) -> NSObjectProtocol? {
        (try? URL(fileURLWithPath: path).resolvingSymlinksInPath().resourceValues(forKeys: [.fileResourceIdentifierKey]))?.fileResourceIdentifier
    }

    /// A file chooser for `.md` notes (or files of `types`), opening in `folder` when it exists; nil when cancelled.
    private func choose(message: String, prompt: String, several: Bool, types: [String] = ["md"], in folder: URL) -> [URL]? {
        NSApp.activate()
        let chooser = NSOpenPanel()
        chooser.message = message
        chooser.prompt = prompt
        chooser.allowedContentTypes = types.map { .init(filenameExtension: $0)! }
        chooser.allowsMultipleSelection = several
        if FileManager.default.fileExists(atPath: folder.path) { chooser.directoryURL = folder }
        return chooser.runModal() == .OK ? chooser.urls : nil
    }
}
