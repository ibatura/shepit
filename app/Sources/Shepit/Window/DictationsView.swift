import SwiftUI
import ShepitCore

/// The window's Dictations section (Dictations and Dictionary design §5, mockup 4): the history by day, read a page at a
/// time, with Copy, a click to open a long text, Delete…, and a bar with how long history is kept and Clear history….
struct DictationsView: View {
    @Bindable var model: DictationsModel
    let settings: SettingsModel
    let actions: WindowActions
    /// Settings → History and privacy.
    let openSettings: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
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

    @ViewBuilder private var empty: some View {
        if !settings.settings.saveHistory {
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
        return List(model.lines) { line in
            switch line {
            case .day(let day):
                DayTitle(day: day)
                    .padding(EdgeInsets(top: 12, leading: DayGroup.margin + 2, bottom: 2, trailing: DayGroup.margin))
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
            case .entry(let row):
                DictationRow(row: row, clock: clock, open: model.open.contains(row.entry.id), toggle: { model.toggle(row.entry.id) },
                             copy: { actions.perform(.copyText(row.entry.text)) }, delete: { model.question = row.entry })
                    .padding(.horizontal, DayGroup.margin + DayGroup.inside)
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(DayGroup(first: row.first, last: row.last))
                    // After the table's own update: a page read inside it made AppKit warn of a reentrant operation.
                    .onAppear { Task { model.appeared(row.entry.id) } }
            }
        }
        .listStyle(.inset(alternatesRowBackgrounds: false))
    }
}

/// "Today · 3 dictations · 50 words": Today in the accent colour, other days in black (Dictations look design §4).
private struct DayTitle: View {
    let day: DictationPage.Day

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(day.title).font(.headline).foregroundStyle(day.isToday ? Color.accentColor : .primary)
            Text("· \(day.counts)").foregroundStyle(.secondary)
        }
    }
}

/// One row's part of its day's rounded group: corners on the day's first and last rows, a hairline between rows. The rows
/// have no list insets, so these widths alone place the group, the row and the hairline.
private struct DayGroup: View {
    let first: Bool
    let last: Bool

    /// From the list's edge to the group.
    static let margin: CGFloat = 10
    /// From the group's edge to the row's icon.
    static let inside: CGFloat = 10

    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: first ? 8 : 0, bottomLeadingRadius: last ? 8 : 0,
                               bottomTrailingRadius: last ? 8 : 0, topTrailingRadius: first ? 8 : 0)
            .fill(Color(nsColor: .quaternarySystemFill))
            .overlay(alignment: .top) { if !first { Divider().padding(.leading, Self.inside + 20 + 10) } } // under the text
            .padding(.horizontal, Self.margin)
    }
}

/// The app's icon, the text (two lines and "…" until a click opens it) with "Slack · 7 words" under it, the time and Copy.
private struct DictationRow: View {
    let row: DictationPage.Row
    let clock: DateFormatter
    let open: Bool
    let toggle: () -> Void
    let copy: () -> Void
    let delete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            AppIcon(bundleID: row.entry.appBundleID)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.entry.text)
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
        }
        .padding(.vertical, 6)
        .contextMenu {
            Button("Copy", action: copy)
            Divider()
            Button("Delete…", action: delete)
        }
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
