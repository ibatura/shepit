import SwiftUI
import ShepitCore

/// The window's Dictations section (Dictations and Dictionary design §5, mockup 4; Dictations look design §4, §5): the
/// history by day, read a page at a time, with search, Copy, a click to open a long text, Delete…, and a bar with how
/// long history is kept and Clear history….
struct DictationsView: View {
    @Bindable var model: DictationsModel
    let settings: SettingsModel
    let actions: WindowActions
    /// Settings → History and privacy.
    let openSettings: () -> Void
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                searchField
                if let results = model.results, let current = results.current {
                    Text("\(current.index + 1) of \(results.total)", comment: "not a count: a search result's place, «3 з 12»").foregroundStyle(.secondary).monospacedDigit()
                    ControlGroup {
                        Button(action: model.previous) { Image(systemName: "chevron.up") }
                            .keyboardShortcut("g", modifiers: [.command, .shift])
                            .help("Previous (⇧⌘G)")
                            .accessibilityLabel("Previous")
                        Button(action: model.next) { Image(systemName: "chevron.down") }
                            .keyboardShortcut("g")
                            .help("Next (⌘G)")
                            .accessibilityLabel("Next")
                    }
                    .fixedSize()
                }
                Spacer()
                PeriodMenu(period: $model.period)
            }
            .padding(8)
            Divider()
            if model.lines.isEmpty { empty } else { list }
            Divider()
            HStack {
                Button(DictationPage.kept(days: settings.settings.historyDays), action: openSettings).buttonStyle(.link)
                Spacer()
                Button("Clear history…") { actions.perform(.clearHistory) }
            }
            .padding(8)
        }
        .onAppear { model.reload() }
        .onDisappear { model.clearSearch() } // leaving the section clears the search
        .alert("Delete this dictation?", isPresented: Binding(get: { model.question != nil }, set: { if !$0 { model.question = nil } }),
               presenting: model.question) { entry in
            Button("Delete", role: .destructive) { model.delete(entry) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("This cannot be undone.")
        }
        .alert("Could not delete the dictation", isPresented: Binding(get: { model.notice != nil }, set: { if !$0 { model.notice = nil } })) {
            Button("OK") {}
        } message: {
            Text(model.notice ?? "")
        }
    }

    /// The magnifier (⌘F puts the cursor in the field), the field and its clear button. Return goes to the next find,
    /// Shift-Return to the previous, Esc clears.
    private var searchField: some View {
        HStack(spacing: 4) {
            Button { searchFocused = true } label: { Image(systemName: "magnifyingglass") }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .keyboardShortcut("f")
                .help("Search (⌘F)")
                .accessibilityLabel("Search")
            TextField("Search dictations", text: $model.query)
                .textFieldStyle(.plain)
                .focused($searchFocused)
                // onKeyPress doesn't reliably see Shift-Return in a field on macOS 14: the Shift key is read from the event.
                .onSubmit { NSApp.currentEvent?.modifierFlags.contains(.shift) == true ? model.previous() : model.next() }
                .onExitCommand(perform: model.clearSearch)
            if !model.query.isEmpty {
                Button(action: model.clearSearch) { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
                    .help("Clear")
                    .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
        .frame(maxWidth: 240)
    }

    @ViewBuilder private var empty: some View {
        if let results = model.results, results.found.isEmpty {
            let all = model.period == .preset(.all)
            ContentUnavailableView {
                Label("No dictations with “\(results.query.trimmingCharacters(in: .whitespaces))”", systemImage: "magnifyingglass")
            } description: {
                Text(all ? "Nothing in all history." : "Nothing in \(model.period.title()).")
            } actions: {
                if !all { Button("Search all history", action: model.searchAllHistory) }
            }
        } else if !settings.settings.saveHistory {
            ContentUnavailableView {
                Label("History is off", systemImage: WindowSection.dictations.symbol)
            } description: {
                Text("Turn on Save history to keep dictations here.")
            } actions: {
                Button("Open History and privacy", action: openSettings)
            }
        } else if model.period != .preset(.all) {
            ContentUnavailableView("No dictations in this period", systemImage: WindowSection.dictations.symbol,
                                   description: Text("Older ones are under a longer period above."))
        } else {
            ContentUnavailableView("No dictations yet", systemImage: WindowSection.dictations.symbol,
                                   description: Text("Every dictation is kept here, with the app it went to."))
        }
    }

    /// One flat `List` builds only the lines on screen. A grouped `Form` builds every row, so each row's `onAppear` asked
    /// for the next page and the whole history loaded at once (5000 entries: 103 s); day sections make the list build
    /// every row to count them (a page took 1 s at 5000 entries). So a day's rounded group is drawn row by row.
    private var list: some View {
        let clock = DictationPage.clock() // per drawing, so a changed time zone shows at once
        let results = model.results, currentID = results?.currentID
        return ScrollViewReader { proxy in
            List(model.lines) { line in
                switch line {
                case .day(let day):
                    DayTitle(day: day)
                        .padding(EdgeInsets(top: 12, leading: DayGroup.margin + 2, bottom: 2, trailing: DayGroup.margin))
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                case .entry(let row):
                    let marked = row.entry.id == currentID
                    DictationRow(row: row, clock: clock, open: results != nil || model.open.contains(row.entry.id),
                                 finds: results.map { Finds(query: $0.query, current: marked ? $0.current?.find : nil) },
                                 toggle: { model.toggle(row.entry.id) }, copy: { actions.perform(.copyText(row.entry.text)) },
                                 delete: { model.question = row.entry })
                        .padding(.horizontal, DayGroup.margin + DayGroup.inside)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(DayGroup(first: row.first, last: row.last, marked: marked))
                        // After the table's own update: a page read inside it made AppKit warn of a reentrant operation.
                        .onAppear { Task { model.appeared(row.entry.id) } }
                }
            }
            .listStyle(.inset(alternatesRowBackgrounds: false))
            .onChange(of: model.jumps) {
                guard let id = model.results?.currentID else { return }
                withAnimation { proxy.scrollTo(DictationPage.Line.ID.entry(id), anchor: .center) }
            }
        }
    }
}

/// "Today · 3 dictations · 50 words": Today in the accent colour, other days in black (Dictations look design §4).
private struct DayTitle: View {
    let day: DictationPage.Day

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(day.title).font(.headline).foregroundStyle(day.isToday ? Color.accentColor : .primary)
            Text(verbatim: "· \(day.counts)").foregroundStyle(.secondary)
        }
    }
}

/// One row's part of its day's rounded group: corners on the day's first and last rows, a hairline between rows, and the
/// accent's tint on the current find's dictation. The rows have no list insets, so these widths alone place the group,
/// the row and the hairline.
private struct DayGroup: View {
    let first: Bool
    let last: Bool
    let marked: Bool

    /// From the list's edge to the group.
    static let margin: CGFloat = 10
    /// From the group's edge to the row's icon.
    static let inside: CGFloat = 10

    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: first ? 8 : 0, bottomLeadingRadius: last ? 8 : 0,
                                           bottomTrailingRadius: last ? 8 : 0, topTrailingRadius: first ? 8 : 0)
        shape
            .fill(Color(nsColor: .quaternarySystemFill))
            .overlay { if marked { shape.fill(Color.accentColor.opacity(0.15)) } }
            .overlay(alignment: .top) { if !first { Divider().padding(.leading, Self.inside + 20 + 10) } } // under the text
            .padding(.horizontal, Self.margin)
    }
}

/// A found row's search: its finds are highlighted, `current` (which of them) in orange.
private struct Finds {
    let query: String
    let current: Int?
}

/// The app's icon, the text (two lines and "…" until a click opens it) with "Slack · 7 words" under it, the time and Copy.
private struct DictationRow: View {
    let row: DictationPage.Row
    let clock: DateFormatter
    let open: Bool
    let finds: Finds?
    let toggle: () -> Void
    let copy: () -> Void
    let delete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            AppIcon(bundleID: row.entry.appBundleID)
            VStack(alignment: .leading, spacing: 2) {
                Text(Self.text(row.entry.text, finds))
                    .lineLimit(open ? nil : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: toggle)
                Text(row.detail).font(.callout).foregroundStyle(.secondary)
            }
            Text(clock.string(from: row.entry.time)).foregroundStyle(.secondary).monospacedDigit()
            Button(action: copy) { Image(systemName: "doc.on.doc") }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help("Copy")
                .accessibilityLabel("Copy")
            // The author at the Task 7 gate: Delete only in the right-click menu wasn't found.
            Button(action: delete) { Image(systemName: "trash") }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help("Delete…")
                .accessibilityLabel("Delete…")
        }
        .padding(.vertical, 6)
        .contextMenu {
            Button("Copy", action: copy)
            Divider()
            Button("Delete…", action: delete)
        }
    }

    /// Every find pale yellow, the current one orange, both opaque with black text, so they read in dark mode too.
    private static func text(_ text: String, _ finds: Finds?) -> AttributedString {
        var attributed = AttributedString(text)
        guard let finds else { return attributed }
        for (i, range) in DictationSearch.ranges(of: finds.query, in: text).enumerated() {
            guard let lower = AttributedString.Index(range.lowerBound, within: attributed),
                  let upper = AttributedString.Index(range.upperBound, within: attributed) else { continue }
            attributed[lower..<upper].backgroundColor = i == finds.current ? Color.orange : Color(red: 1, green: 0.93, blue: 0.55)
            attributed[lower..<upper].foregroundColor = Color.black
        }
        return attributed
    }
}

/// 20 pt: the app's own icon, or a grey square with a microphone when there is no app or it isn't on this Mac.
private struct AppIcon: View {
    let bundleID: String?

    var body: some View {
        Group {
            if let icon = AppIcons.icon(for: bundleID) {
                Image(nsImage: icon).resizable()
            } else {
                RoundedRectangle(cornerRadius: 5).fill(.quaternary)
                    .overlay { Image(systemName: "mic").font(.system(size: 11)).foregroundStyle(.secondary) }
            }
        }
        .frame(width: 20, height: 20)
        .accessibilityHidden(true) // the line under the text names the app
    }
}
