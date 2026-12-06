import AppKit
import SwiftUI
import ShepitCore

/// The window's Dictionary section (dictionary look design §4): rounded groups, each with its count, its engines and a
/// line that says what it does, under headings that say where they apply.
struct DictionarySection: View {
    let model: SettingsModel
    let actions: WindowActions
    let openMeetings: () -> Void
    @State private var edit = RuleEdit()

    var body: some View {
        let page = DictionaryPage(dictionary: model.dictionary, meetings: model.settings.meetingDictionary)
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("Add word", action: actions.addWord).buttonStyle(.borderedProminent).disabled(model.dictionaryIsReadOnly)
            }
            .padding(8)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    ForEach(Array(page.parts.enumerated()), id: \.offset) { index, part in
                        VStack(alignment: .leading, spacing: 16) {
                            heading(part, opensMeetings: index == 0)
                            ForEach(part.groups, id: \.self) { group(page, $0) }
                        }
                    }
                }
                .padding(16)
            }
            .disabled(model.dictionaryIsReadOnly)
        }
        .onChange(of: model.dictionary) { edit.follow(model.dictionary) }
    }

    /// Where the groups under it apply; the first one's arrow opens Settings → Meetings, where that is switched.
    private func heading(_ part: DictionaryPage.Part, opensMeetings: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(part.title).font(.title3.weight(.semibold))
            if let note = part.note { Text("· \(note)").foregroundStyle(.secondary) }
            if opensMeetings {
                Button(action: openMeetings) { Image(systemName: "arrow.forward.circle") }
                    .buttonStyle(.borderless).help("Open Settings → Meetings").accessibilityLabel("Open Settings → Meetings")
            }
        }
    }

    @ViewBuilder private func group(_ page: DictionaryPage, _ kind: DictionaryPage.Kind) -> some View {
        switch kind {
        case .terms: GroupBlock(group: page.terms) { terms.padding(10) }
        case .replace: GroupBlock(group: page.replace) { rules(page.rules) }
        case .drop: GroupBlock(group: page.drop) { drop.padding(10) }
        }
    }

    /// The terms in the file's order; a chip dropped on another takes its place, and the ones past the prompt are dimmed.
    private var terms: some View {
        let terms = model.dictionary.terms
        let fitting = DictionaryRules.fittingTerms(style: model.settings.stylePrompt, terms: terms)
        return Flow {
            ForEach(Array(terms.enumerated()), id: \.element) { index, term in
                Chip(text: term, dimmed: index >= fitting) { model.changeDictionary { $0.terms.removeAll { $0 == term } } }
                    .draggable(term)
                    .dropDestination(for: String.self) { items, _ in
                        guard let dragged = items.first, terms.contains(dragged) else { return false }
                        model.changeDictionary { $0.move(term: dragged, to: term) }
                        return true
                    }
            }
            AddChip { term in model.changeDictionary { $0.add(term: term) } }
        }
    }

    /// One row per rule; the open one (one at a time) has two fields, Cancel and Save.
    private func rules(_ rules: [DictionaryPage.Rule]) -> some View {
        VStack(spacing: 0) {
            ForEach(rules, id: \.self) { rule in
                if edit.row == .rule(rule) {
                    OpenRuleRow(edit: $edit, save: save)
                } else {
                    RuleRow(rule: rule, open: { edit.open(rule) }) { model.changeDictionary { $0.replace[rule.heard] = nil } }
                }
                Divider().padding(.leading, 10)
            }
            if edit.row == .new {
                OpenRuleRow(edit: $edit, save: save)
            } else {
                Button { edit.open(nil) } label: { Label("Add rule", systemImage: "plus") }
                    .buttonStyle(.borderless)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
            }
        }
    }

    /// The user's phrases, then the built-in ones, folded.
    private var drop: some View {
        VStack(alignment: .leading, spacing: 8) {
            Flow {
                ForEach(model.dictionary.dropPhrases, id: \.self) { phrase in
                    Chip(text: phrase) { model.changeDictionary { $0.dropPhrases.removeAll { $0 == phrase } } }
                }
                AddChip { phrase in model.changeDictionary { $0.add(dropPhrase: phrase) } }
            }
            DisclosureGroup("\(DictionaryRules.builtinDrop.count) built in, cut in meetings too") {
                Flow {
                    ForEach(DictionaryRules.builtinDrop, id: \.self) { phrase in
                        Text(phrase).lineLimit(1).foregroundStyle(.secondary)
                            .padding(.horizontal, 9).padding(.vertical, 3)
                            .overlay(Capsule().strokeBorder(.separator))
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    /// The row closes once the change is written; a refused write keeps it open, the reason at the top of the window.
    private func save() {
        guard let change = edit.save(in: model.dictionary) else { return }
        model.changeDictionary { try $0.setRule(heard: change.heard, written: change.written, replacing: change.replacing) }
        if model.lastError == nil, !model.dictionaryIsReadOnly { edit.close() }
    }
}

/// A group's title with its count and engines, its line (the hint on hover), and its content on Dictations' rounded fill.
private struct GroupBlock<Content: View>: View {
    let group: DictionaryPage.Group
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(group.title).font(.headline)
                if let count = group.count { Text("· \(count)").foregroundStyle(.secondary) }
                Text(group.engines).font(.caption).foregroundStyle(.secondary)
                    .padding(.horizontal, 7).padding(.vertical, 1)
                    .background(Color(nsColor: .quaternarySystemFill), in: Capsule())
                    .padding(.leading, 4)
            }
            Text(group.line).font(.callout).foregroundStyle(.secondary).help(group.hint)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(nsColor: .quaternarySystemFill))
                .clipShape(RoundedRectangle(cornerRadius: 8)) // an open row's tint stays inside the corners
                .padding(.top, 2)
        }
    }
}

/// Shown on hover or while it has the keyboard focus, so Full Keyboard Access never presses a hidden button; it keeps
/// its place while hidden, so nothing moves.
private struct Revealed: ViewModifier {
    let hover: Bool
    @FocusState private var focused: Bool

    func body(content: Content) -> some View {
        content.focused($focused).opacity(hover || focused ? 1 : 0)
    }
}

/// A term or phrase; × removes it.
private struct Chip: View {
    let text: String
    var dimmed = false
    let remove: () -> Void
    @State private var hover = false

    var body: some View {
        HStack(spacing: 3) {
            Text(text).lineLimit(1)
            Button(action: remove) { Image(systemName: "xmark.circle.fill") }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Remove")
                .accessibilityLabel("Remove \(text)")
                .modifier(Revealed(hover: hover))
        }
        .padding(.leading, 9)
        .padding(.trailing, 5)
        .padding(.vertical, 3)
        .background(Color(nsColor: .controlBackgroundColor), in: Capsule())
        .overlay(Capsule().strokeBorder(.separator))
        .opacity(dimmed ? 0.45 : 1)
        .onHover { hover = $0 }
    }
}

/// "+ add", which turns into a field: Enter adds and leaves the field open for the next one; Esc or a click elsewhere
/// closes it.
private struct AddChip: View {
    let add: (String) -> Void
    @State private var editing = false
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        if editing {
            TextField("New", text: $text)
                .textFieldStyle(.plain)
                .frame(width: 160)
                .focused($focused)
                .onAppear { focused = true }
                .onSubmit {
                    let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !value.isEmpty { add(value) }
                    text = ""
                    focused = true
                }
                .onExitCommand { focused = false }
                .onChange(of: focused) { if !focused { editing = false; text = "" } }
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .overlay(Capsule().strokeBorder(.separator))
        } else {
            Button("+ add") { editing = true }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .overlay(Capsule().strokeBorder(.separator, style: StrokeStyle(lineWidth: 1, dash: [3])))
        }
    }
}

/// A rule as text: what is heard, an arrow, what is written; a click or the pencil opens it, the trash removes it.
private struct RuleRow: View {
    let rule: DictionaryPage.Rule
    let open: () -> Void
    let remove: () -> Void
    @State private var hover = false

    var body: some View {
        HStack(spacing: 8) {
            Text(rule.heard).foregroundStyle(.secondary).lineLimit(1).frame(width: 180, alignment: .leading)
            Image(systemName: "arrow.right").foregroundStyle(.secondary)
            Text(rule.written).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            Button(action: open) { Image(systemName: "pencil") }
                .buttonStyle(.borderless).help("Edit this rule").accessibilityLabel("Edit this rule")
                .modifier(Revealed(hover: hover))
            Button(action: remove) { Image(systemName: "trash") }
                .buttonStyle(.borderless).help("Delete this rule").accessibilityLabel("Delete this rule")
                .modifier(Revealed(hover: hover))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .onHover { hover = $0 }
    }
}

/// The open rule: Enter saves (in a new rule's heard field it goes on to written), Esc and Cancel close it; a refused
/// rule says why under the row.
private struct OpenRuleRow: View {
    @Binding var edit: RuleEdit
    let save: () -> Void
    @FocusState private var focus: Field?

    private enum Field { case heard, written }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                TextField("heard", text: $edit.heard, prompt: Text("heard"))
                    .focused($focus, equals: .heard)
                    .onSubmit { if edit.row == .new { focus = .written } else { save() } }
                    .onExitCommand { edit.close() }
                    .frame(width: 180)
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                TextField("written", text: $edit.written, prompt: Text("written")).focused($focus, equals: .written).onSubmit(save)
                    .onExitCommand { edit.close() }
                Button("Cancel") { edit.close() }
                Button("Save", action: save).buttonStyle(.borderedProminent)
            }
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            if let error = edit.error { Text(error).font(.callout).foregroundStyle(.red) }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.accentColor.opacity(0.12))
        .onAppear { focus = .heard }
    }
}

/// Chips in rows that wrap.
private struct Flow: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let frames = frames(width, subviews)
        return CGSize(width: width.isFinite ? width : frames.map(\.maxX).max() ?? 0, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, frame) in zip(subviews, frames(bounds.width, subviews)) {
            view.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size))
        }
    }

    /// Left to right, a new row when the next chip does not fit; a chip wider than the row is cut to it.
    private func frames(_ width: CGFloat, _ subviews: Subviews) -> [CGRect] {
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var row: CGFloat = 0
        for view in subviews {
            var size = view.sizeThatFits(.unspecified)
            size.width = min(size.width, width)
            if x > 0, x + size.width > width {
                x = 0
                y += row + spacing
                row = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            row = max(row, size.height)
        }
        return frames
    }
}
