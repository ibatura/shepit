import AppKit
import ApplicationServices
import ShepitCore
import SwiftUI

/// The SF Symbol beside a notice in the dictation panel (dictation look design §6).
enum NoticeSymbol: String, CaseIterable {
    case copied = "doc.on.clipboard", reloaded = "arrow.clockwise", cleared = "trash", dictionary = "book"
    case started = "record.circle", ready = "checkmark.circle", info = "info.circle", warning = "exclamationmark.triangle"
}

/// The dictation panel (dictation look design §4, §5): a card like the call panel, or Minimal's capsule, on the
/// screen with the focused window. It never takes the focus or the mouse.
@MainActor
final class OverlayPanel {
    private static let doneSeconds = 1.0
    private static let noticeSeconds = 2.5
    /// The draft's tail: two lines of the card at 13 pt, with room to spare (the plan review, 2026-12-01).
    private static let draftCharacters = 85

    private let style: () -> OverlayStyle
    private let tail: (Int) -> [Float]
    private let model = OverlayModel()
    private lazy var host = NSHostingView(rootView: OverlayView(model: model))
    private var panel: NSPanel?
    /// The screen it appeared on: it stays there until it hides.
    private var screen: NSScreen?
    private var ticker: Timer?
    private var clock: Timer?
    /// Counts the states, so a hide or a notice's end timed for one state leaves the next alone.
    private var generation = 0
    private var startedAt = Date()
    private var levels: [Float]?

    /// `tail(count)` gives the newest recorded samples for the meter.
    init(style: @escaping () -> OverlayStyle, tail: @escaping (Int) -> [Float]) {
        self.style = style
        self.tail = tail
    }

    func recording(_ at: Date) {
        begin(.recording)
        startedAt = at
        levels = nil
        model.draft = ""
        model.scales = OverlayLayout.meterScales([])
        model.time = OverlayLayout.formatElapsed(0)
        ticker = repeating(OverlayLayout.frameSeconds) { [weak self] in self?.updateMeter() }
        if model.showTimer {
            clock = repeating(1) { [weak self] in
                guard let self else { return }
                self.model.time = OverlayLayout.formatElapsed(Date().timeIntervalSince(self.startedAt))
                self.refit()
            }
        }
        refit(show: true)
    }

    /// The panel's frame while it shows; `overlay-test` prints it.
    var shownFrame: NSRect? { panel?.isVisible == true ? panel?.frame : nil }

    /// The live draft; only the card shows it.
    func preview(_ text: String) {
        model.draft = OverlayLayout.tailText(text, Self.draftCharacters)
        refit()
    }

    func transcribing() {
        begin(.transcribing)
        model.time = OverlayLayout.formatElapsed(Date().timeIntervalSince(startedAt))
        refit(show: true)
    }

    func done(_ text: String) {
        begin(.done(OverlayLayout.tailText(text, Self.draftCharacters)))
        refit(show: true)
        hide(after: Self.doneSeconds)
    }

    /// `detail` goes on up to three lines below the title, and keeps the notice up twice as long. Over a recording or a
    /// transcription, which goes on, the notice shows for a while and the panel comes back to it; one that `endsDictation`
    /// ("Nothing recognized") takes its place and hides it, as a notice does over anything else (end-of-branch review,
    /// 2026-12-02).
    func message(_ text: LocalizedStringResource, detail: String = "", symbol: NoticeSymbol, endsDictation: Bool = false) {
        message(verbatim: String(localized: text), detail: detail, symbol: symbol, endsDictation: endsDictation)
    }

    /// A notice already in the interface language: an error's own description, a dictation's text.
    func message(verbatim text: String, detail: String = "", symbol: NoticeSymbol, endsDictation: Bool = false) {
        let notice = OverlayModel.Content.notice(text, detail: detail, symbol)
        let seconds = Self.noticeSeconds * (detail.isEmpty ? 1 : 2)
        let goesOn = model.content == .recording || model.content == .transcribing
        if !endsDictation, goesOn, panel?.isVisible == true { return showAside(notice, for: seconds) }
        begin(notice)
        refit(show: true)
        hide(after: seconds)
    }

    /// A notice over a recording or a transcription for `seconds`; the next state ends it sooner. Neither has a hide
    /// pending, so the new generation only keeps a sooner notice's end from clearing this one.
    private func showAside(_ notice: OverlayModel.Content, for seconds: Double) {
        generation += 1
        model.aside = notice
        refit()
        let generation = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard let self, self.generation == generation else { return }
            self.model.aside = nil
            self.refit()
        }
    }

    func hide() {
        generation += 1
        stopTimers()
        model.aside = nil
        panel?.orderOut(nil)
    }

    /// A new state: the timers and anything timed for the last one stop.
    private func begin(_ content: OverlayModel.Content) {
        generation += 1
        stopTimers()
        let s = style()
        model.look = s.look
        model.showTimer = s.showTimer
        model.aside = nil
        model.content = content
    }

    /// Lays the view out, then fits the panel around it at the setting's position. `fittingSize` is stale until the
    /// layout runs (the plan review, 2026-12-01). Only a new state (`show`) brings a hidden panel up, so a late tick
    /// or a notice's end never does.
    private func refit(show: Bool = false) {
        guard let panel = show ? ensurePanel() : panel, show || panel.isVisible else { return }
        host.layoutSubtreeIfNeeded()
        let size = host.fittingSize
        let appearing = !panel.isVisible
        if appearing { screen = focusedScreen() }
        let target = frame(size) // also a new Position, from Settings' Preview
        guard appearing || target != panel.frame else { return }
        host.frame = NSRect(origin: .zero, size: size)
        panel.setFrame(target, display: true)
        // After SwiftUI has drawn the new content: the shadow follows what is drawn.
        DispatchQueue.main.async { panel.invalidateShadow() }
        guard appearing else { return }
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            panel.alphaValue = 1
            panel.orderFrontRegardless()
        } else {
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.15
                panel.animator().alphaValue = 1
            }
        }
    }

    private func ensurePanel() -> NSPanel {
        if let panel { return panel }
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 10, height: 10),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.ignoresMouseEvents = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        // A plain content view: as the content view itself, the SwiftUI view resized and moved the window on its own.
        panel.contentView = NSView()
        panel.contentView?.addSubview(host)
        self.panel = panel
        return panel
    }

    /// On its screen, converted from the layout's top-down coordinates.
    private func frame(_ size: NSSize) -> NSRect {
        let visible = (screen ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
        let area = OverlayLayout.Rect(x: visible.minX, y: 0, w: visible.width, h: visible.height)
        let f = OverlayLayout.panelFrame(screen: area, width: size.width, height: size.height, position: style().position)
        return NSRect(x: f.x, y: visible.maxY - f.y - f.h, width: f.w, height: f.h)
    }

    private func focusedScreen() -> NSScreen {
        let fallback = NSScreen.main ?? NSScreen.screens[0]
        guard AXIsProcessTrusted(), let app = NSWorkspace.shared.frontmostApplication else { return fallback }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(element, 0.2) // a hung app mustn't stall the panel
        var window: CFTypeRef?
        var position: CFTypeRef?
        var size: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXFocusedWindowAttribute as CFString, &window) == .success,
              let window, CFGetTypeID(window) == AXUIElementGetTypeID() else { return fallback }
        let axWindow = window as! AXUIElement
        AXUIElementCopyAttributeValue(axWindow, kAXPositionAttribute as CFString, &position)
        AXUIElementCopyAttributeValue(axWindow, kAXSizeAttribute as CFString, &size)
        var origin = CGPoint.zero
        var extent = CGSize.zero
        guard let position, let size,
              AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(size as! AXValue, .cgSize, &extent) else { return fallback }
        // AX uses top-left origin on the primary screen; Cocoa uses bottom-left.
        let primaryHeight = NSScreen.screens[0].frame.height
        let centre = CGPoint(x: origin.x + extent.width / 2, y: primaryHeight - (origin.y + extent.height / 2))
        return NSScreen.screens.first { $0.frame.contains(centre) } ?? fallback
    }

    private func updateMeter() {
        levels = Spectrum.smooth(levels, Spectrum.bands(tail(OverlayLayout.fftSamples), count: 4))
        model.scales = OverlayLayout.meterScales(levels ?? [])
    }

    private func hide(after seconds: Double) {
        let generation = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard let self, self.generation == generation else { return }
            self.hide()
        }
    }

    private func repeating(_ seconds: Double, _ action: @escaping @MainActor () -> Void) -> Timer {
        Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { _ in MainActor.assumeIsolated { action() } }
    }

    private func stopTimers() {
        ticker?.invalidate()
        clock?.invalidate()
        ticker = nil
        clock = nil
    }
}

@MainActor
private final class OverlayModel: ObservableObject {
    enum Content: Equatable {
        case recording, transcribing, done(String), notice(String, detail: String, NoticeSymbol)

        var isNotice: Bool { if case .notice = self { true } else { false } }
    }

    @Published var content = Content.recording
    /// A notice over a recording or a transcription, which goes on: a missing or lost microphone, or one of the app's
    /// ("Config reloaded").
    @Published var aside: Content?
    @Published var look = "card"
    @Published var showTimer = true
    @Published var time = ""
    @Published var draft = ""
    @Published var scales = OverlayLayout.meterScales([])
}

private struct OverlayView: View {
    @ObservedObject var model: OverlayModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shown = model.aside ?? model.content
        if model.look == "minimal", !shown.isNotice { capsule(shown) } else { card(shown) }
    }

    /// Like the call panel's card (dictation look design §4).
    private func card(_ shown: OverlayModel.Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                mark(shown, size: 20)
                // A notice's end is often what matters ("…to paste it"), so it may take three lines.
                Text(title(shown)).font(.headline).lineLimit(shown.isNotice ? 3 : 1).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if model.showTimer, !shown.isNotice { time }
            }
            if !body(shown).isEmpty {
                // A notice's detail often ends with what to do ("…in Meetings adds it"); a draft keeps to two lines.
                Text(body(shown)).foregroundStyle(.secondary).lineLimit(shown.isNotice ? 3 : 2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(width: 420, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    /// Minimal (dictation look design §5): the mark and the time.
    private func capsule(_ shown: OverlayModel.Content) -> some View {
        HStack(spacing: 7) {
            mark(shown, size: 18)
            if model.showTimer { time }
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 12)
        .background(.regularMaterial, in: Capsule())
    }

    private var time: some View {
        Text(model.time).monospacedDigit().foregroundStyle(.secondary)
    }

    @ViewBuilder private func mark(_ shown: OverlayModel.Content, size: CGFloat) -> some View {
        switch shown {
        case .recording:
            RhombusMeter(scales: model.scales).foregroundStyle(Color(nsColor: .systemRed)).frame(width: size, height: size)
        case .transcribing:
            TimelineView(.animation(paused: reduceMotion)) { context in
                RhombusMeter(scales: reduceMotion ? Array(repeating: 1, count: 7)
                                                  : OverlayLayout.waveScales(at: context.date.timeIntervalSinceReferenceDate))
            }
            .foregroundStyle(.secondary)
            .frame(width: size, height: size)
        case .done:
            Image(systemName: "checkmark").font(.system(size: size * 0.7, weight: .semibold)).foregroundStyle(.tint)
                .frame(width: size, height: size)
        case .notice(_, _, let symbol):
            Image(systemName: symbol.rawValue).font(.system(size: size * 0.75)).foregroundStyle(.secondary)
                .frame(width: size, height: size)
        }
    }

    private func title(_ shown: OverlayModel.Content) -> String {
        switch shown {
        case .recording: String(localized: "Listening")
        case .transcribing: String(localized: "Transcribing…")
        case .done: String(localized: "Done")
        case .notice(let text, _, _): text
        }
    }

    private func body(_ shown: OverlayModel.Content) -> String {
        switch shown {
        case .recording, .transcribing: model.draft
        case .done(let text): text
        case .notice(_, let detail, _): detail
        }
    }
}

/// The menu bar's rhombus (`MenuIcon.bars`, in an 18-unit square) as a meter: each column scaled about the middle.
private struct RhombusMeter: View {
    let scales: [Double]

    var body: some View {
        Canvas { context, size in
            let unit = size.width / 18
            let columns = Set(MenuIcon.bars.map(\.minX)).sorted()
            for bar in MenuIcon.bars {
                let column = columns.firstIndex(of: bar.minX) ?? 0
                let scale = column < scales.count ? scales[column] : 1
                let rect = CGRect(x: bar.minX * unit, y: (9 + (bar.minY - 9) * scale) * unit,
                                  width: bar.width * unit, height: bar.height * scale * unit)
                context.fill(Path(roundedRect: rect, cornerRadius: 0.4 * unit), with: .foreground)
            }
        }
        .accessibilityHidden(true)
    }
}

/// `Shepit overlay-test [light|dark] [card|minimal]`: shows each state of the dictation panel for a few seconds, for
/// looking at it without dictating. With a look named, its tour repeats until Ctrl-C.
enum OverlayTest {
    @MainActor static func run(arguments: [String]) {
        setvbuf(stdout, nil, _IOLBF, 0) // each step's line at once, also into a pipe
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        if let theme = arguments.first(where: { $0 == "light" || $0 == "dark" }) {
            NSApp.appearance = NSAppearance(named: theme == "dark" ? .darkAqua : .aqua)
        }
        let named = arguments.first { $0 == "card" || $0 == "minimal" }
        let box = StyleBox()
        let started = Date()
        let panel = OverlayPanel(style: { box.style }, tail: { count in
            // Four tones, one in each of the meter's bands, swelling in turn.
            let t = Date().timeIntervalSince(started)
            let tones: [(hz: Float, phase: Double)] = [(220, 0), (550, 0.8), (1200, 1.6), (2600, 2.4)]
            let gains = tones.map { Float(0.15 * (0.5 + 0.5 * sin(t * 3 + $0.phase))) }
            return (0..<count).map { i in
                zip(tones, gains).reduce(0) { sum, tone in sum + tone.1 * sin(Float(i) * 2 * .pi * tone.0.hz / 16_000) }
            }
        })
        let long = "Сьогодні я відкрив pull request у GitHub і попросив колегу зробити code review, а потім ми разом "
            + "розібрали зауваження до тестів, переписали дві функції, які читали налаштування двічі, і домовилися, що "
            + "реліз буде в п'ятницю після обіду, якщо нічні тести пройдуть, а документацію оновимо до четверга, щоб "
            + "колеги встигли її прочитати перед зустріччю"
        func tour(_ look: String) -> [(name: String, seconds: Double, action: () -> Void)] {
            [
                ("\(look): recording", 1.5, { box.style.look = look; panel.recording(Date()) }),
                ("\(look): a draft of a few words", 1.5, { panel.preview("Сьогодні я відкрив") }),
                ("\(look): a draft of one line", 1.5, { panel.preview(String(long.prefix(50))) }),
                ("\(look): the widest draft", 2.5, { panel.preview(long) }),
                ("\(look): transcribing", 2.5, { panel.transcribing() }),
                ("\(look): a notice while transcribing, then back to it", 2.7, { panel.message("Microphone disconnected", symbol: .warning) }),
                ("", 0.5, {}),
                ("\(look): done", 1.5, { panel.done(long) }),
                ("\(look): the Accessibility notice", 3, { panel.message(verbatim: Controller.copiedNotice, symbol: .warning) }),
                ("\(look): the longest notice", 3, {
                    // The real notice's words, so it is the longest in either language.
                    let failed = String(localized: "Transcription failed: \("The operation couldn’t be completed. (ShepitEngines.EngineError error 1.)")")
                    panel.message("\(failed) — audio kept in \("~/.local/share/dictation/failed/2026-12-01 10-00-00.wav")",
                                  symbol: .warning, endsDictation: true)
                }),
                ("\(look): a notice with a long detail", 5.5, {
                    panel.message("Transcript not added to the meetings list",
                                  detail: String(localized: "\("2026-12-01 10-00 Weekly sync.md"): \("the database is locked"). Add notes… in Meetings adds it."),
                                  symbol: .warning)
                }),
                ("\(look): a notice with a detail", 5.5, {
                    panel.message("Meeting transcript started",
                                  detail: String(localized: "Speakers won't be detected: download the speaker model in Settings → Meetings"), symbol: .started)
                }),
                ("\(look): a notice during a recording, then back to it", 2.7, {
                    panel.recording(Date())
                    panel.message("Config reloaded", symbol: .reloaded)
                }),
                ("", 0.5, {}),
                ("\(look): Nothing recognized ends the transcription, hidden after it", 2.7, {
                    panel.transcribing()
                    panel.message("Nothing recognized", symbol: .warning, endsDictation: true)
                }),
                ("", 0.5, {}),
                ("\(look): done, then a new recording within 100 ms", 0.1, { panel.done("Коротко.") }),
                ("", 2, { panel.recording(Date()) }),
                ("\(look): a hold-tap, hidden within 0.2 s", 0.2, { panel.recording(Date()) }),
                ("", 1.5, { panel.hide() }),
                ("\(look): the missing microphone, stopped after 1 s", 1, {
                    panel.recording(Date())
                    panel.message(#"Microphone "\#("USB Mic")" not found — using the system default"#, symbol: .warning)
                }),
                ("", 3, { panel.transcribing() }),
                ("", 2, { panel.done("Коротко.") }),
            ]
        }
        let looks = named.map { [$0] } ?? ["card", "minimal"]
        Task { @MainActor in
            repeat {
                for look in looks {
                    for step in tour(look) {
                        if !step.name.isEmpty { print(step.name) }
                        step.action()
                        // The frame just after the step, before a notice or Done hides itself.
                        try? await Task.sleep(for: .seconds(min(0.05, step.seconds)))
                        let f = panel.shownFrame
                        print(f.map { "  \(Int($0.width))×\(Int($0.height)) at \(Int($0.minX)),\(Int($0.minY))" } ?? "  hidden")
                        try? await Task.sleep(for: .seconds(max(0, step.seconds - 0.05)))
                    }
                }
            } while named != nil
            panel.hide()
            exit(0)
        }
        application.run()
    }

    @MainActor private final class StyleBox {
        var style = OverlayStyle.defaults
    }
}
