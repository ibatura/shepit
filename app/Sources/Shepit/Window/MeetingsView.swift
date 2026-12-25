import AppKit
import SwiftUI
import ShepitCore

/// The window's Meetings section (Meetings design §5–8, mockups 2 and 3): the list, and the chosen meeting.
struct MeetingsView: View {
    @Bindable var model: MeetingsModel
    let actions: WindowActions

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                list
                Divider()
                HStack {
                    Button("Add notes…", action: model.addNotes)
                    Spacer()
                    Button("Open meetings folder") { actions.perform(.openMeetingsFolder) }
                }
                .padding(8)
            }
            .frame(width: 270)
            Divider()
            detail.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear { model.reload() }
        .alert(model.question.map { text($0).title } ?? "",
               isPresented: Binding(get: { model.question != nil }, set: { if !$0, let q = model.question { Task { await model.answer(q, yes: false) } } }),
               presenting: model.question) { question in
            Button(text(question).button, role: text(question).destructive ? .destructive : nil) { Task { await model.answer(question, yes: true) } }
            Button("Cancel", role: .cancel) { Task { await model.answer(question, yes: false) } }
        } message: { question in
            Text(text(question).message)
        }
        .alert(model.notice?.title ?? "", isPresented: Binding(get: { model.notice != nil }, set: { if !$0 { model.notice = nil } })) {
            Button("OK") { model.notice = nil }
        } message: {
            Text(model.notice?.message ?? "")
        }
    }

    @ViewBuilder private var list: some View {
        let groups = MeetingPage.list(model.meetings, missing: model.missing, running: model.live, now: Date())
        if groups.isEmpty {
            ContentUnavailableView("No meetings yet", systemImage: "person.2.wave.2",
                                   description: Text("Every transcript is added here. For notes made before this version, use Add notes…"))
        } else {
            List(selection: $model.selection) {
                ForEach(groups, id: \.title) { group in
                    switch group.kind {
                    case .running:
                        rows(group)
                    case .today, .recent: // Dictations look design §7, as Dictations' day titles
                        Section {
                            rows(group)
                        } header: {
                            Text(group.title).font(.headline).foregroundStyle(group.kind == .today ? Color.accentColor : .primary)
                        }
                    case .month:
                        Section(group.title) { rows(group) }
                    }
                }
            }
        }
    }

    private func rows(_ group: MeetingPage.ListGroup) -> some View {
        ForEach(group.rows, id: \.id) { row in
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if row.id == nil { Circle().fill(.red).frame(width: 8, height: 8) }
                    Text(row.title).fontWeight(row.id == nil ? .semibold : .regular).lineLimit(1)
                    if let id = row.id, model.kept[id] != nil {
                        Spacer(minLength: 4)
                        Image(systemName: "exclamationmark.triangle").foregroundStyle(.red)
                            .help("People not told apart: open it to detect them again").accessibilityLabel("People not told apart")
                    }
                }
                Text(row.detail).font(.caption).foregroundStyle(.secondary).monospacedDigit().lineLimit(1)
            }
            .padding(.vertical, 2)
            .tag(row.id.map(MeetingsModel.Selection.meeting) ?? .running)
            .contextMenu {
                if let meeting = model.meetings.first(where: { $0.id == row.id }) {
                    MeetingMenu(model: model, actions: actions, meeting: meeting, missing: model.missing.contains(meeting.id),
                                withOpen: true)
                }
            }
        }
    }

    @ViewBuilder private var detail: some View {
        switch model.selection {
        case .running?:
            if let live = model.live {
                RunningMeeting(live: live) { actions.perform(.stopMeeting) }
            } else {
                choose
            }
        case .meeting(let id)?:
            if let open = model.open, open.meeting.id == id {
                FinishedMeeting(model: model, open: open, actions: actions).id(id)
            } else {
                choose
            }
        case nil:
            choose
        }
    }

    private var choose: some View {
        ContentUnavailableView("Choose a meeting", systemImage: "person.2.wave.2")
    }

    /// The texts of a question of §6 and §8.
    private func text(_ question: MeetingsModel.Question) -> (title: String, message: String, button: String, destructive: Bool) {
        switch question {
        case .merge(_, let person, _, let name):
            let shown: String
            if case .page(let page) = model.open?.content { shown = page.people.first { $0.key == person }?.name ?? person } else { shown = person }
            return (String(localized: "\(name) is already in this meeting"), String(localized: "Merge \(shown) into \(name)?"),
                    String(localized: "Merge"), false)
        case .deleteLines(_, let name, let lines):
            return (String(localized: "Delete all lines of \(name)?"),
                    counted(lines.count, one: "1 line leaves the note and Shepit, with their voice samples. This can't be undone.",
                            other: "\(lines.count) lines leave the note and Shepit, with their voice samples. This can't be undone."),
                    String(localized: "Delete"), true)
        case .reset:
            return (String(localized: "Reset people?"),
                    String(localized: "Every line goes back to the person speaker detection gave it. Names given to people stay."),
                    String(localized: "Reset"), false)
        case .remove(let meeting):
            return (String(localized: "Remove “\(MeetingPage.title(meeting.title, meeting.app))” from the list?"),
                    String(localized: "The note stays. Names given here and Reset people are lost; Add notes… adds the note again with the labels it has."),
                    String(localized: "Remove"), true)
        case .trash(let meeting):
            return (String(localized: "Move “\(URL(fileURLWithPath: meeting.path).lastPathComponent)” to the Trash?"),
                    String(localized: "The meeting is removed from the list too."), String(localized: "Move to Trash"), true)
        }
    }
}

/// Open note, Reveal in Finder, Copy path, Remove note from list…, Move file to Trash…: the ⋯ menu and a row's
/// right-click menu.
private struct MeetingMenu: View {
    let model: MeetingsModel
    let actions: WindowActions
    let meeting: MeetingStore.Meeting
    let missing: Bool
    var withOpen = false

    var body: some View {
        let note = URL(fileURLWithPath: meeting.path)
        if withOpen {
            Button("Open note") { NSWorkspace.shared.open(note) }.disabled(missing)
        }
        Button("Reveal in Finder") { NSWorkspace.shared.activateFileViewerSelecting([note]) }.disabled(missing)
        Button("Copy path") { actions.perform(.copyText(meeting.path)) }
        Divider()
        let remembers = model.remembersVoices
        Button(remembers ? "Recognise voices again" : "Recognise voices again (Remember voices is off)") {
            Task { await model.recogniseAgain(meeting.id) }
        }
        .disabled(!remembers || missing)
        Divider()
        Button("Remove note from list…") { model.question = .remove(meeting) }
        Button("Move file to Trash…") { model.question = .trash(meeting) }.disabled(missing)
    }
}

/// One entry: "Name · 10:00:19" over its text; a ⚠ line of its own in grey.
private struct EntryRow: View {
    let name: String?
    let time: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let name {
                Text(verbatim: "\(name) · \(time)").font(.caption).foregroundStyle(.secondary).monospacedDigit()
                Text(text)
            } else {
                Text(text).foregroundStyle(.secondary).italic()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A finished meeting (§6): the name, People and the transcript.
private struct FinishedMeeting: View {
    let model: MeetingsModel
    let open: MeetingsModel.Open
    let actions: WindowActions
    /// The first row of the run whose popover is open: a line's "Give this line to", or a joined paragraph's hint.
    @State private var giving: Int?
    /// The people whose lines are highlighted (the author, 2026-11-19).
    @State private var highlighted: Set<String> = []
    /// Only highlighted people: the other lines are hidden while someone is highlighted.
    @State private var onlyHighlighted = false
    /// Where the drawn runs are, for a change to keep its place (meeting page design §4).
    @State private var layout = TranscriptLayout()

    private struct Run: Identifiable {
        let id: RunID
        let rows: Range<Int>
    }

    private var meeting: MeetingStore.Meeting { open.meeting }
    private var missing: Bool { open.content == .missing }
    private var note: URL { URL(fileURLWithPath: meeting.path) }

    var body: some View {
        ScrollViewReader { proxy in
            scroll
                .onChange(of: model.edits) { layout.changeStarted() }
                .onChange(of: model.reads) { keepPlace(proxy) }
        }
        .sheet(item: Binding(get: { model.importing }, set: { model.importing = $0 })) { importing in
            let people: [MeetingPage.PersonRow] = if case .page(let page) = open.content { page.people } else { [] }
            ImportNamesSheet(sheet: importing.sheet, people: people, suggestions: open.suggestions) { sheet in
                Task { await model.applyNames(importing.meeting, sheet) }
            }
        }
    }

    private var scroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                EditableTitle(text: meeting.title ?? "", placeholder: MeetingPage.title(nil, meeting.app)) {
                    let typed = $0
                    Task { await model.rename(meeting, typed: typed) }
                }
                HStack(spacing: 6) {
                    ForEach(MeetingPage.facts(meeting), id: \.self) { fact in
                        Text(fact).font(.caption).padding(.horizontal, 8).padding(.vertical, 3).background(.quaternary, in: Capsule())
                    }
                    Spacer()
                    Button("Copy", action: copy).disabled(missing)
                    Button("Open note") { NSWorkspace.shared.open(note) }.disabled(missing)
                    Button(action: model.importNames) {
                        Text("Import names…").opacity(model.importBusy ? 0 : 1)
                            .overlay { if model.importBusy { ProgressView().controlSize(.small) } }
                    }
                    .disabled(missing || model.importBusy)
                    .help("Name the people from the transcript Teams or Zoom (.vtt) or Meet Caption Saver (.txt) saved of this call")
                    Menu {
                        MeetingMenu(model: model, actions: actions, meeting: meeting, missing: missing)
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                }
                if let strip = MeetingPage.languageStrip(meeting) { LanguageStripView(strip: strip) }
                switch open.content {
                case .missing:
                    Text("The note was moved, renamed or deleted:").padding(.top, 12)
                    Text(meeting.path).font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
                    HStack {
                        Button("Locate note…", action: model.locate)
                        Button("Remove note from list…") { model.question = .remove(meeting) }
                    }
                case .page(let page):
                    if let why = page.undetected { UndetectedBox(model: model, actions: actions, meeting: meeting, why: why) }
                    people(page)
                    Caption("Transcript · click a line to give it to someone else or delete it")
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(runs(page).map { Run(id: RunID($0, in: page.rows), rows: $0) }) { run in
                            Group {
                                if run.rows.count == 1 { transcriptRow(page.rows[run.rows.lowerBound], index: run.rows.lowerBound, page: page) }
                                else { paragraph(run.rows, page: page) }
                            }
                            .background(alignment: .topLeading) { Color.clear.frame(width: 0, height: 0).id(RunTop(run: run.id)) }
                            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { layout.frames[run.id] = $0 }
                            .onDisappear { layout.frames[run.id] = nil }
                        }
                    }
                case .reading:
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                }
            }
            .padding(20)
        }
        .coordinateSpace(.named(Self.space))
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { layout.viewport = $0 }
    }

    /// The scroll view's own space: a run's frame in it is where it is on screen.
    nonisolated private static let space = "meeting page"

    /// The runs as the page draws them: with Join lines off every row is a run of its own; with Only highlighted people,
    /// only theirs. People who have left the meeting (deleted, merged, reset) still in `highlighted` don't count.
    private func runs(_ page: MeetingPage.Page) -> [Range<Int>] {
        let shown = highlighted.intersection(page.people.map(\.key))
        let only = onlyHighlighted && !shown.isEmpty
        let runs = model.joinLines ? page.paragraphs : page.rows.indices.map { $0..<$0 + 1 }
        return runs.filter { !only || page.rows[$0.lowerBound].person.map(shown.contains) == true }
    }

    /// A page was read: the run that holds the anchor's line goes back to where it was (meeting page design §4).
    private func keepPlace(_ proxy: ScrollViewProxy) {
        let page: MeetingPage.Page? = if case .page(let page) = open.content { page } else { nil }
        guard let place = layout.pageRead(page, runs: page.map(runs) ?? [], changed: model.changed) else { return }
        proxy.scrollTo(place.mark, anchor: UnitPoint(x: 0, y: place.y))
    }

    private func people(_ page: MeetingPage.Page) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Caption("People · click people to highlight their lines")
            VStack(spacing: 0) {
                ForEach(Array(page.people.enumerated()), id: \.element.key) { index, person in
                    if index > 0 { Divider().padding(.leading, 46) }
                    personRow(person, color: color(of: person.key, in: page), page: page)
                }
            }
            .boxed()
            // The transcript's checkboxes share the row with Reset people (the author, 2026-12-04).
            let nobody = highlighted.isDisjoint(with: page.people.map(\.key))
            HStack {
                HintedCheckbox(title: "Join lines", isOn: Binding(get: { model.joinLines }, set: { model.joinLines = $0; giving = nil }),
                               hint: "One person's lines in a row read as one paragraph, until a pause over 3 s or a minute. Only this window joins them; the note keeps its lines.")
                    .fixedSize()
                HintedCheckbox(title: "Only highlighted people", isOn: $onlyHighlighted,
                               hint: "Shows only the lines of the people you highlighted. Click people above to highlight them.")
                    .fixedSize()
                    .disabled(nobody)
                    .onChange(of: nobody) { _, nobody in if nobody { onlyHighlighted = false } } // nobody left to show
                Spacer()
                Button("Reset people…") { model.question = .reset(meeting: meeting.id) }.disabled(!page.canReset)
            }
        }
    }

    private func color(of person: String, in page: MeetingPage.Page) -> Color {
        Avatar.color(page.people.firstIndex { $0.key == person } ?? 0)
    }

    private func personRow(_ person: MeetingPage.PersonRow, color: Color, page: MeetingPage.Page) -> some View {
        let highlight = { if highlighted.contains(person.key) { highlighted.remove(person.key) } else { highlighted.insert(person.key) } }
        return HStack(spacing: 10) {
            Avatar(initials: person.initials, color: color).onTapGesture(perform: highlight)
            VStack(alignment: .leading, spacing: 2) {
                NameField(text: person.given ?? "", placeholder: person.key, suggestions: open.suggestions, cancels: model.cancels) {
                    let typed = $0
                    Task { await model.name(meeting.id, person: person.key, typed: typed) }
                }
                if person.recognised { Text("recognised by voice").font(.caption).foregroundStyle(.secondary) }
            }
            .frame(width: 230)
            Spacer()
            let share = "\(Int((person.share * 100).rounded()))%"
            Text(person.isYou ? String(localized: "you · \(share)") : share).foregroundStyle(.secondary).monospacedDigit().onTapGesture(perform: highlight)
            if !person.mergeTargets.isEmpty {
                Menu("Merge into") {
                    ForEach(person.mergeTargets, id: \.self) { target in
                        Button(page.people.first { $0.key == target }?.name ?? target) { Task { await model.merge(meeting.id, person: person.key, into: target) } }
                    }
                }
                .fixedSize()
            }
            let theirs = Set(page.rows.filter { $0.person == person.key }.compactMap(\.place))
            Menu {
                Button("Delete all their lines…", role: .destructive) {
                    model.question = .deleteLines(meeting: meeting.id, name: person.name, lines: theirs)
                }
                .disabled(theirs.isEmpty) // none paired with the note
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        // Behind the name field and the menus, which keep their clicks: a click on the row's empty space.
        .background((highlighted.contains(person.key) ? color.opacity(0.15) : Color.clear).contentShape(Rectangle()).onTapGesture(perform: highlight))
    }

    @ViewBuilder private func transcriptRow(_ row: MeetingPage.Row, index: Int, page: MeetingPage.Page) -> some View {
        let shade: Color = if giving == index { Color.accentColor.opacity(0.15) }
            else if let person = row.person, highlighted.contains(person) { color(of: person, in: page).opacity(0.18) }
            else { .clear }
        let entry = EntryRow(name: row.name, time: row.time, text: row.text)
            .padding(.horizontal, 6).padding(.vertical, 3)
            .background(shade, in: RoundedRectangle(cornerRadius: 6))
        if let place = row.place {
            entry
                .contentShape(Rectangle())
                .onTapGesture { giving = index }
                .popover(isPresented: Binding(get: { giving == index }, set: { if !$0 { giving = nil } }), arrowEdge: .trailing) {
                    givePopover(row, index: index, place: place, page: page)
                }
        } else {
            entry
        }
    }

    /// Several lines of one person as one paragraph (transcript format design §5). Its lines can't be given or deleted
    /// one by one (the author, 2026-12-04): a click says how to.
    private func paragraph(_ run: Range<Int>, page: MeetingPage.Page) -> some View {
        let first = page.rows[run.lowerBound]
        let shade: Color = if giving == run.lowerBound { Color.accentColor.opacity(0.15) }
            else if let person = first.person, highlighted.contains(person) { color(of: person, in: page).opacity(0.18) }
            else { .clear }
        return VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: "\(first.name ?? "") · \(first.time)").font(.caption).foregroundStyle(.secondary).monospacedDigit()
            Text(run.map { page.rows[$0].text }.joined(separator: " "))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 6).padding(.vertical, 3)
        .background(shade, in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture { giving = run.lowerBound }
        .popover(isPresented: Binding(get: { giving == run.lowerBound }, set: { if !$0 { giving = nil } }), arrowEdge: .trailing) {
            Text("These \(run.count) lines are joined. To give one of them to someone else or delete it, untick Join lines.")
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 260, alignment: .leading)
                .padding(12)
        }
    }

    private func givePopover(_ row: MeetingPage.Row, index: Int, place: MeetingNote.Place, page: MeetingPage.Page) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Give this line to").font(.caption).foregroundStyle(.secondary).padding(.bottom, 4)
            ForEach(page.people.filter { $0.key != row.person }, id: \.key) { person in
                Button(person.name) {
                    giving = nil
                    layout.hold(place)
                    Task { await model.give(meeting.id, line: place, to: person.key) }
                }
            }
            Divider().padding(.vertical, 4)
            Button("New person") {
                giving = nil
                layout.hold(place)
                // Highlighted as a click on them in People does (meeting page design §5).
                Task { if let key = await model.giveToNewPerson(meeting.id, line: place) { highlighted.insert(key) } }
            }
            Divider().padding(.vertical, 4)
            Button("Delete line", role: .destructive) {
                giving = nil
                layout.hold(deleting: index, rows: page.rows, runs: runs(page))
                Task { await model.delete(meeting.id, lines: [place]) }
            }
        }
        .buttonStyle(.borderless)
        .padding(12)
    }

    private func copy() {
        Task {
            guard let text = await model.copyText(meeting) else { return }
            actions.perform(.copyText(text))
        }
    }
}

/// Nobody of the call was told apart (known bugs design §4.2): why, in red, and while the call's audio is kept, Detect again.
private struct UndetectedBox: View {
    let model: MeetingsModel
    let actions: WindowActions
    let meeting: MeetingStore.Meeting
    let why: MeetingNote.Undetected

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("People not told apart", systemImage: "exclamationmark.triangle").fontWeight(.semibold).foregroundStyle(.red)
            Text(why.text)
            if let until = model.kept[meeting.id] {
                Text(MeetingPage.keptUntil(until)).font(.caption).foregroundStyle(.secondary)
                HStack {
                    Spacer()
                    if model.detecting == meeting.id {
                        ProgressView().controlSize(.small)
                        Text("Detecting speakers…").foregroundStyle(.secondary)
                    } else {
                        Button("Delete audio") { model.deleteAudio(meeting) }
                        if model.canDetect {
                            Button("Detect again") { Task { await model.detectAgain(meeting.id) } }
                                .buttonStyle(.borderedProminent)
                                .disabled(model.live != nil || model.detecting != nil)
                                .help(model.live == nil ? "Tries speaker detection on the call's audio again" : "Waits until the running transcript is ready")
                        } else {
                            Button("Download the model…") { actions.perform(.openModels) }.buttonStyle(.borderedProminent)
                        }
                    }
                }
            } else if why != .noAudio {
                Text("The call's audio is deleted, so it can't be detected again. Click a line to give it to someone.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.red.opacity(0.4)))
    }
}

// MARK: Keeping the place (meeting page design §4)

/// A run's identity: its first line's place, so a line deleted above doesn't give a run another run's identity; a row
/// with no place (⚠, unpaired) stands alone and goes by its index.
private enum RunID: Hashable {
    case line(MeetingNote.Place), row(Int)

    init(_ run: Range<Int>, in rows: [MeetingPage.Row]) {
        self = rows[run.lowerBound].place.map(RunID.line) ?? .row(run.lowerBound)
    }

    var place: MeetingNote.Place? { if case .line(let place) = self { place } else { nil } }
}

/// A zero-height mark at a run's top: `scrollTo` puts it at a point of the screen whatever height the run has now. A
/// run's own frame would need its new height, which a joined paragraph doesn't have until it is laid out.
private struct RunTop: Hashable {
    let run: RunID
}

/// Where the drawn runs of a meeting's transcript are on screen, and the anchor a change keeps (§4.3). Kept in `@State`
/// and not observed: frames change with every scroll, and nothing is drawn from them.
@MainActor
private final class TranscriptLayout {
    var frames: [RunID: CGRect] = [:]
    var viewport: CGFloat = 0
    /// The anchor Give or Delete line holds until its change starts.
    private var held: MeetingPage.Anchor?
    /// The anchor of the change under way, until its page is read.
    private var anchor: MeetingPage.Anchor?

    /// Give this line to: the line, where it is now.
    func hold(_ place: MeetingNote.Place) {
        held = frames[.line(place)].map { MeetingPage.Anchor(place: place, top: Double($0.minY)) }
    }

    /// Delete line: the line after it takes its place. `runs`: as shown.
    func hold(deleting index: Int, rows: [MeetingPage.Row], runs: [Range<Int>]) {
        held = rows[index].place.flatMap { frames[.line($0)] }.flatMap {
            MeetingPage.anchor(deleting: index, top: Double($0.minY), rows: rows, runs: runs, tops: tops)
        }
    }

    /// A change started, the old page still drawn: what Give or Delete line holds, or else the top line while the
    /// transcript fills the top of the screen.
    func changeStarted() {
        anchor = held ?? MeetingPage.topAnchor(frames.map { (place: $0.key.place, top: Double($0.value.minY)) })
        held = nil
    }

    /// A page was read: the mark to scroll to and its anchor point, nil to leave the page as it is. The anchor goes
    /// either way; a change that didn't run (`changed` false) reads the page as it was and keeps nothing.
    func pageRead(_ page: MeetingPage.Page?, runs: [Range<Int>], changed: Bool) -> (mark: RunTop, y: Double)? {
        defer { anchor = nil }
        guard let anchor, changed, let page, viewport > 0,
              let kept = MeetingPage.kept(anchor, rows: page.rows, runs: runs, tops: tops) else { return nil }
        // The mark's point at y lands on the screen's point at y: y = top / viewport puts it `top` below the screen's top
        // (outside 0…1 when that is off the screen).
        return (RunTop(run: RunID(kept.run, in: page.rows)), kept.top / viewport)
    }

    /// The drawn runs' tops, by their first line's place.
    private var tops: [MeetingNote.Place: Double] {
        Dictionary(frames.compactMap { id, frame in id.place.map { ($0, Double(frame.minY)) } }, uniquingKeysWith: min)
    }
}

/// A person's name: a combo box of the names Shepit knows. While typing, its list opens with the names that match.
/// Saved on Enter, when it loses focus, or when a name is picked from the list. Enter and a pick also leave the field, so
/// it no longer looks edited once the name is saved (the author, 2026-12-10).
struct NameField: NSViewRepresentable {
    let text: String
    let placeholder: String
    let suggestions: [String]
    /// A change here drops what is being typed and shows `text` again (Cancel on the merge question).
    let cancels: Int
    let commit: (String) -> Void
    /// Each edit as it is typed, for a form that is saved by a button of its own (Import names).
    var changed: (String) -> Void = { _ in }

    func makeNSView(context: Context) -> NSComboBox {
        let box = NSComboBox()
        box.numberOfVisibleItems = 12
        box.delegate = context.coordinator
        return box
    }

    func updateNSView(_ box: NSComboBox, context: Context) {
        context.coordinator.commit = commit
        context.coordinator.changed = changed
        context.coordinator.names = suggestions
        context.coordinator.stored = text
        box.placeholderString = placeholder
        if context.coordinator.cancels != cancels {
            context.coordinator.cancels = cancels
            box.abortEditing() // no second save of the dropped name when the field loses focus
        }
        guard box.currentEditor() == nil else { return } // not while typing: the list then shows the matches
        if box.stringValue != text { box.stringValue = text }
        if box.objectValues as? [String] != suggestions {
            box.removeAllItems()
            box.addItems(withObjectValues: suggestions)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(commit: commit, cancels: cancels) }

    @MainActor
    final class Coordinator: NSObject, NSComboBoxDelegate {
        var commit: (String) -> Void
        var changed: (String) -> Void = { _ in }
        var names: [String] = []
        var cancels: Int
        /// The name the field shows when nothing is typed: Escape goes back to it.
        var stored = ""

        init(commit: @escaping (String) -> Void, cancels: Int) {
            self.commit = commit
            self.cancels = cancels
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let box = notification.object as? NSComboBox else { return }
            changed(box.stringValue)
            let matches = MeetingPage.matching(names, typed: box.stringValue)
            box.removeAllItems()
            box.addItems(withObjectValues: matches)
            // Opens or closes the list, as clicking ▾ does.
            box.cell?.setAccessibilityExpanded(!matches.isEmpty)
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            guard let box = notification.object as? NSComboBox else { return }
            commit(box.stringValue)
            if notification.userInfo?["NSTextMovement"] as? Int == NSTextMovement.return.rawValue { leave(box) }
        }

        /// After Enter the field would select its text and stay edited: leave it once the save has run. Aborting saves
        /// nothing again and keeps the name shown.
        private func leave(_ box: NSComboBox) {
            DispatchQueue.main.async { box.abortEditing() }
        }

        /// A name picked with a click or Enter; moving through the list with the arrows doesn't save, and Escape backs out.
        func comboBoxWillDismiss(_ notification: Notification) {
            guard let box = notification.object as? NSComboBox else { return }
            if let event = NSApp.currentEvent, event.type == .keyDown, event.keyCode == 53 { // Escape
                let stored = stored
                // After the list has closed: the arrows put the highlighted name in the field, which would be saved on leaving it.
                DispatchQueue.main.async {
                    box.abortEditing()
                    box.stringValue = stored
                }
                return
            }
            guard box.indexOfSelectedItem >= 0, let name = box.objectValueOfSelectedItem as? String else { return }
            box.stringValue = name
            commit(name)
            leave(box)
        }
    }
}

/// The meeting's languages over its time (meeting languages spec §7, round 6): a stretch per language, its name where it
/// fits, its start time under it, the end at the right; hovering names a stretch too narrow for its name.
private struct LanguageStripView: View {
    let strip: MeetingPage.LanguageStrip

    var body: some View {
        let stretches = strip.stretches
        GeometryReader { geometry in
            let widths = strip.widths(geometry.size.width)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 0) {
                    ForEach(stretches.indices, id: \.self) { i in
                        ViewThatFits { Text(stretches[i].title).lineLimit(1).padding(.horizontal, 6); Color.clear }
                            .font(.caption)
                            .frame(width: widths[i], height: 20, alignment: .leading)
                            .background(Self.colour(stretches[i].code).opacity(0.3))
                            .help(stretches[i].from.isEmpty ? stretches[i].title : "\(stretches[i].title) · \(stretches[i].from)–\(stretches[i].to)")
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 4))
                // Each start under its stretch where it fits; the end always, at the right.
                ZStack(alignment: .topLeading) {
                    ForEach(stretches.indices, id: \.self) { i in
                        // shortcut: 36 pt kept clear for the end's "09:53" at caption2; measure it if the font changes.
                        let room = widths[i] - (i == stretches.count - 1 ? 36 : 0)
                        ViewThatFits { Text(stretches[i].from); Color.clear }
                            .frame(width: max(0, room), alignment: .leading)
                            .offset(x: widths[..<i].reduce(0, +))
                    }
                    Text(stretches.last?.to ?? "").frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.caption2).monospacedDigit().foregroundStyle(.secondary)
            }
        }
        .frame(height: 40)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Languages: \(stretches.map { $0.from.isEmpty ? $0.title : String(localized: "\($0.title) from \($0.from)") }.joined(separator: ", "))"))
    }

    /// Each language a colour of its own; a name Shepit doesn't know, grey.
    private static func colour(_ code: String?) -> Color {
        switch code {
        case "uk": .teal
        case "en": .indigo
        case "auto": .orange
        default: .gray
        }
    }
}

/// The transcript being recorded (§7, mockup 3).
private struct RunningMeeting: View {
    let live: LiveMeeting
    let stop: () -> Void
    /// The end of the live transcript is on screen: new entries scroll into view; scrolled up, they don't.
    @State private var atEnd = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Circle().fill(.red).frame(width: 10, height: 10)
                Text(MeetingPage.title(live.title, live.app?.rawValue)).font(.title2).fontWeight(.semibold)
                Spacer()
                switch live.state {
                case .recording: Button("Stop", action: stop).buttonStyle(.borderedProminent).tint(.red)
                case .finishing(let left): Text("Finishing (\(left) left)").foregroundStyle(.secondary)
                case .detectingSpeakers: Text("Detecting speakers…").foregroundStyle(.secondary)
                case .idle, .done, .interrupted: EmptyView()
                }
            }
            HStack(spacing: 10) {
                tile("Time", value: { if case .recording(let elapsed, _) = live.state { StatusText.clock(elapsed) } else { "–" } }())
                tile("Words", value: live.words.formatted())
                tile("Phrases waiting", value: { switch live.state {
                case .recording(_, let waiting): "\(waiting)"
                case .finishing(let left): "\(left)"
                default: "–"
                } }())
                tile("Your microphone", value: live.muted.map { $0 ? String(localized: "Muted") : String(localized: "On") } ?? "–")
                if let language = live.language { tile("Language", value: ShepitCore.Settings.languageTitle(language)) } // meeting languages spec §7
            }
            Caption("Live transcript")
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(live.entries, id: \.line) { entry in
                            EntryRow(name: entry.label, time: entry.shown, text: entry.text)
                        }
                        Color.clear.frame(height: 1).id("end")
                            .onAppear { atEnd = true }
                            .onDisappear { atEnd = false }
                    }
                }
                .onAppear { proxy.scrollTo("end", anchor: .bottom) }
                .onChange(of: live.entries.count) { if atEnd { proxy.scrollTo("end", anchor: .bottom) } }
            }
        }
        .padding(20)
    }

    private func tile(_ title: LocalizedStringResource, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3).fontWeight(.semibold).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .boxed()
    }
}
