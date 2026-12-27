import AppKit
import ShepitCore
import SwiftUI

/// The floating card for calls (call offer design §5.5, visual style §6): top right of the screen with the
/// mouse, above other windows and full-screen apps, never takes keyboard focus. It keeps no timers: it is
/// redrawn from the state machine's panel value.
@MainActor
final class CallPanel {
    private let model = CallPanelModel()
    private var panel: NSPanel?
    /// The card, at the panel's left at its own size, so the panel can open out around it.
    private lazy var card = FirstClickHostingView(rootView: CallPanelView(model: model))
    private var screen: NSScreen?
    /// Counts the slides, so the end of one cut short by a hide does not settle the next.
    private var slides = 0

    /// `language` is the meeting's language on the menu left of the buttons, for Offer and Auto; nil shows no menu.
    func show(_ value: CallOffer.Panel, language: String? = nil, onMain: @escaping () -> Void, onOther: @escaping () -> Void,
              onLanguage: @escaping (String) -> Void = { _ in }) {
        let language: String? = switch value {
        case .offer, .autoStart: language
        case .ended, .ready: nil // states without the language menu
        }
        if language == nil { closeMenus() }
        model.show(value, language: language, onMain: onMain, onOther: onOther, onLanguage: onLanguage)
        let panel = ensurePanel()
        // SwiftUI draws the new state now, so the card is measured and shown finished: it came in pieces, the card
        // flying in from the top left, when it was shown first and drawn on the next pass (the author, 2026-11-16).
        card.layoutSubtreeIfNeeded()
        if panel.isVisible {
            // Only a new size moves it, so a slide that is still going lands where it was going.
            if card.fittingSize != card.frame.size { settle() }
            return
        }
        // It stays on the screen it appeared on.
        screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        guard let frame = frame() else { return }
        card.frame = NSRect(origin: .zero, size: frame.size)
        // It slides in whole from beyond the screen's edge (the author, 2026-11-24): the panel opens out leftwards from
        // that edge with the card at its left, so the card never shows on a screen beside this one.
        let edge = frame.maxX + 16
        slides += 1
        let slide = slides
        panel.setFrame(NSRect(x: edge, y: frame.minY, width: 0, height: frame.height), display: true)
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.35
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().setFrame(NSRect(x: frame.minX, y: frame.minY, width: edge - frame.minX, height: frame.height), display: true)
        } completionHandler: { [weak self] in
            // AppKit ends it on the main thread, but its type doesn't say so.
            Task { @MainActor in
                if let self, slide == self.slides { self.settle() }
            }
        }
    }

    /// The card at its size, and the panel just around it: the strip it came in through is cut off.
    private func settle() {
        guard let panel, panel.isVisible, let frame = frame() else { return }
        card.frame = NSRect(origin: .zero, size: frame.size)
        panel.setFrame(frame, display: true)
    }

    /// The card's place: the top right of its screen.
    private func frame() -> NSRect? {
        guard let visible = screen?.visibleFrame else { return nil }
        let size = card.fittingSize
        return NSRect(x: visible.maxX - size.width - 16, y: visible.maxY - size.height - 16, width: size.width, height: size.height)
    }

    /// Whether the countdowns wait for the pointer now (`CallOffer.handle`).
    func hasPointer() -> Bool {
        guard let panel, panel.isVisible else {
            pointer = PointerHold()
            return false
        }
        return pointer.holds(NSEvent.mouseLocation, card: panel.frame)
    }
    private var pointer = PointerHold()
    /// The pointer came onto the card or left it: the countdown stops or goes on at once, not with the next second.
    var onPointer: () -> Void = {}

    func hide() {
        closeMenus()
        panel?.orderOut(nil)
        model.text = nil
    }

    /// An open language menu closes with the panel, or with the menu button when the state has none (meeting languages
    /// spec §6).
    private func closeMenus() {
        func close(in view: NSView) {
            (view as? NSPopUpButton)?.menu?.cancelTracking()
            view.subviews.forEach(close)
        }
        close(in: card)
    }

    private func ensurePanel() -> NSPanel {
        if let panel { return panel }
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.becomesKeyOnlyIfNeeded = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.contentView = NSView()
        panel.contentView?.addSubview(card)
        card.onPointer = { [unowned self] in self.onPointer() }
        self.panel = panel
        return panel
    }
}

/// When the panel's countdowns wait: while the pointer is on the card, and also up to 20 points off while it comes to it (a
/// Start pressed in the last second was lost, 2026-12-16). Once it has been on the card and leaves it, they go on, however
/// near it stays: waiting there too looked as if the countdown had stopped for good (the author, 2026-12-20).
struct PointerHold {
    private var wasOn = false

    mutating func holds(_ pointer: NSPoint, card: NSRect) -> Bool {
        if NSMouseInRect(pointer, card, false) {
            wasOn = true
            return true
        }
        let near = NSMouseInRect(pointer, card.insetBy(dx: -20, dy: -20), false)
        if !near { wasOn = false }
        return near && !wasOn
    }
}

/// A click on a button works while another app is active, and so does the pointer coming and leaving.
private final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    var onPointer: () -> Void = {}
    private var tracking: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        if event.trackingArea === tracking { onPointer() }
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        if event.trackingArea === tracking { onPointer() }
    }
}

@MainActor
private final class CallPanelModel: ObservableObject {
    @Published var text: CallOffer.Panel.Text?
    /// How full the countdown bar is, 0...1.
    @Published var fraction = 1.0
    /// The countdown's first value in this state: the full width of the bar.
    private var total = 0
    /// The language on the menu left of the buttons; nil shows no menu.
    @Published var language: String?
    var onMain: () -> Void = {}
    var onOther: () -> Void = {}
    var onLanguage: (String) -> Void = { _ in }

    private var shown: CallOffer.Panel?

    func show(_ panel: CallOffer.Panel, language: String?, onMain: @escaping () -> Void, onOther: @escaping () -> Void,
              onLanguage: @escaping (String) -> Void) {
        let new = panel.text
        let sameState = switch (shown, panel) {
        case (.offer, .offer), (.autoStart, .autoStart), (.ended, .ended), (.ready, .ready): text?.seconds != nil
        default: false
        }
        shown = panel
        total = max(sameState ? total : 0, new.seconds ?? 0)
        if !sameState {
            // A new state's bar is full at once, not grown back by the bar's animation.
            var now = Transaction()
            now.disablesAnimations = true
            withTransaction(now) { fraction = 1 }
        }
        text = new
        if let seconds = new.seconds, total > 0 {
            // The bar glides through the coming second instead of jumping at its end (its animation is on the bar).
            let target = Double(max(0, seconds - 1)) / Double(total)
            DispatchQueue.main.async { self.fraction = target }
        }
        self.language = language
        self.onMain = onMain
        self.onOther = onOther
        self.onLanguage = onLanguage
    }

    /// The menu shows the pick at once, before the state machine's next redraw.
    func choose(_ value: String) {
        language = value
        onLanguage(value)
    }
}

private struct CallPanelView: View {
    @ObservedObject var model: CallPanelModel

    var body: some View {
        if let text = model.text {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(text.title).font(.headline).lineLimit(1)
                    if let problem = text.problem { Text(problem).font(.subheadline).foregroundStyle(.red).lineLimit(1) }
                    Text(text.status).font(.subheadline).foregroundStyle(.secondary).lineLimit(1).monospacedDigit()
                }
                if text.seconds != nil {
                    // Drawn by hand: the standard linear ProgressView does not animate between values.
                    GeometryReader { bar in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.quaternary)
                            Capsule().fill(Color.accentColor).frame(width: bar.size.width * model.fraction)
                                // The bar alone: an animation over the whole card drew it growing from the top left.
                                .animation(.linear(duration: 1), value: model.fraction)
                        }
                    }
                    .frame(height: 4)
                    .accessibilityHidden(true) // the status line says the seconds
                }
                HStack {
                    if let language = model.language {
                        Picker("Language", selection: Binding(get: { language }, set: { model.choose($0) })) {
                            ForEach(ShepitCore.Settings.languages, id: \.value) { Text($0.title).tag($0.value) }
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                    Spacer()
                    Button(text.other) { model.onOther() }
                    Button(text.main) { model.onMain() }.buttonStyle(.borderedProminent)
                        // The panel is never key, and macOS takes the accent colour from a prominent button of such a window
                        // but leaves its text white: unreadable in light (2026-12-28). This changes only how it is drawn.
                        .environment(\.controlActiveState, .key)
                }
            }
            .padding(14)
            // Wider with the language menu: beside it at 320 both buttons lost the ends of their names (2026-12-26).
            .frame(width: model.language == nil ? 320 : 470)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
    }
}

/// `Shepit panel-test [light|dark]`: shows each state of the panel for a few seconds, for looking at it without a call;
/// light or dark as the Appearance setting does, else as macOS is. It ticks as the app does, on a timer that runs while
/// a menu is open, and keeps the language picked on the panel.
enum CallPanelTest {
    @MainActor static func run(theme: String?) {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        application.appearance = ["light": NSAppearance.Name.aqua, "dark": .darkAqua][theme ?? ""].flatMap(NSAppearance.init(named:))
        setvbuf(stdout, nil, _IOLBF, 0) // each line as it happens, in a terminal or a log
        let panel = CallPanel()
        func count(from: Int, to: Int) -> [Int] { Array(stride(from: from, through: to, by: -1)) }
        let states: [CallOffer.Panel] =
            count(from: 40, to: 10).map { .offer(title: "Weekly sync", app: .teams, hidesIn: $0) }
            + Array(repeating: .offer(title: CallApp.zoom.callName, app: .zoom, hidesIn: nil), count: 3)
            + count(from: 20, to: 0).map { .autoStart(title: CallApp.meet.callName, app: .meet, startsIn: $0) }
            + count(from: 10, to: 5).map { .ended(stopsIn: $0) }
            + Array(repeating: .ready(detail: CallOffer.readyDetail(title: nil, duration: 42 * 60, speakers: 3)), count: 4)
            + Array(repeating: .ready(detail: CallOffer.readyDetail(title: "Weekly sync", duration: 42 * 60, speakers: nil),
                                      problem: String(localized: "People not told apart")), count: 8)
        let run = Run(panel: panel, states: states)
        run.ticker = TimerBox(repeating: 1, underMenus: true) { run.step() }
        run.step()
        application.run()
    }

    @MainActor private final class Run {
        let panel: CallPanel
        let states: [CallOffer.Panel]
        var next = 0
        var language = "uk"
        var ticker: TimerBox?

        init(panel: CallPanel, states: [CallOffer.Panel]) {
            self.panel = panel
            self.states = states
        }

        func step() {
            guard next < states.count else {
                panel.hide()
                exit(0)
            }
            let state = states[next]
            next += 1
            print("\(state.text.title) · \(state.text.status) · \(language)")
            panel.show(state, language: language, onMain: { print("main button: \(state.text.main)") },
                       onOther: { print("other button: \(state.text.other)") },
                       onLanguage: { [unowned self] in
                           language = $0
                           print("language picked: \($0)")
                       })
        }
    }
}
