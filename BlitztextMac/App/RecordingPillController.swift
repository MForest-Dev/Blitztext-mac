import AppKit
import SwiftUI

/// Zeigt unten auf dem Bildschirm, dass Blitztext gerade aufnimmt oder arbeitet.
/// Das Fenster wird nie aktiv, damit das Textfeld darunter den Fokus behält.
@MainActor
final class RecordingPillController {
    private static let panelSize = NSSize(width: 420, height: RecordingPillView.height + 2 * RecordingPillView.shadowMargin)
    private static let distanceToEdge: CGFloat = 22
    private static let frameInterval: TimeInterval = 1.0 / 60.0

    private let appState: AppState
    private let model = RecordingPillModel()
    private var panel: NSPanel?
    private var timer: Timer?
    private var dismissTask: Task<Void, Never>?
    private var expandTask: Task<Void, Never>?

    init(appState: AppState, onCancel: @escaping () -> Void) {
        self.appState = appState
        model.onCancel = onCancel
    }

    func update(to status: MenuBarStatus) {
        // Das offene Menü zeigt die Aufnahme bereits selbst.
        guard !appState.isPopoverShown else {
            hide()
            return
        }

        switch status {
        case .recording(let type):
            show(.recording, type: type)
        case .processing(let type):
            show(.processing, type: type)
        case .success:
            guard model.isVisible else { return }
            show(.success, hideAfter: 0.8)
        case .error:
            let message = Self.shortMessage(appState.currentErrorText ?? "Das hat nicht geklappt.")
            show(.error(message), hideAfter: message.count > 26 ? 3.5 : 1.4)
        case .idle:
            // Ergebnis und Fehler blenden sich nach ihrer eigenen Zeit aus.
            if model.content.isCancellable { hide() }
        }
    }

    func popoverVisibilityChanged() {
        switch appState.menuBarStatus {
        case .recording, .processing:
            update(to: appState.menuBarStatus)
        case .idle, .success, .error:
            // Was im Menü schon zu lesen war, kommt nach dem Schließen nicht noch einmal.
            if appState.isPopoverShown { hide() }
        }
    }

    private func show(_ content: PillContent, type: WorkflowType? = nil, hideAfter delay: TimeInterval? = nil) {
        dismissTask?.cancel()
        let panel = panel ?? makePanel()

        if let type {
            model.icon = type.pillIcon
            model.accent = type.color
        }
        if !model.isVisible {
            model.level = 0
            model.waitingText = nil
            model.time = 0
            position(panel)
        }
        model.content = content
        panel.ignoresMouseEvents = !content.isCancellable
        panel.orderFrontRegardless()
        if !model.isVisible {
            model.isVisible = true
            expandTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(RecordingPillView.expandDelay))
                guard !Task.isCancelled else { return }
                self?.model.isExpanded = true
            }
        }

        if content.isCancellable {
            startTimer()
        } else {
            stopTimer()
        }

        if let delay {
            dismissTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(delay))
                guard !Task.isCancelled else { return }
                self?.hide()
            }
        }
    }

    private func hide() {
        guard model.isVisible else { return }
        stopTimer()
        expandTask?.cancel()
        model.isExpanded = false
        model.isVisible = false
        panel?.ignoresMouseEvents = true

        dismissTask?.cancel()
        dismissTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(RecordingPillView.hideDuration))
            guard !Task.isCancelled else { return }
            self?.panel?.orderOut(nil)
        }
    }

    /// Die Pille zeigt nur den ersten Satz, die ganze Meldung steht im Menü.
    private static func shortMessage(_ message: String) -> String {
        guard message.count > 44, let end = message.range(of: ". ") else { return message }
        return String(message[..<end.upperBound]).trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Panel

    private func makePanel() -> NSPanel {
        let panel = PillPanel(
            contentRect: NSRect(origin: .zero, size: Self.panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        let hosting = PillHostingView(rootView: RecordingPillView(model: model))
        hosting.sizingOptions = []
        hosting.frame = NSRect(origin: .zero, size: Self.panelSize)
        panel.contentView = hosting
        self.panel = panel
        return panel
    }

    private func position(_ panel: NSPanel) {
        // NSScreen.main ist der Bildschirm mit dem aktiven Fenster.
        guard let area = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame else { return }
        panel.setFrame(
            NSRect(
                x: (area.midX - Self.panelSize.width / 2).rounded(),
                y: area.minY + Self.distanceToEdge - RecordingPillView.shadowMargin,
                width: Self.panelSize.width,
                height: Self.panelSize.height
            ),
            display: true
        )
    }

    // MARK: - Animation

    private func startTimer() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: Self.frameInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.model.waitingText = self.appState.activeWorkflow?.microphoneWaitingText
                self.model.tick(Self.frameInterval, rawLevel: self.appState.activeWorkflow?.audioLevel ?? 0)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

private final class PillPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Nimmt den ersten Klick an, obwohl das Fenster nie aktiv ist.
private final class PillHostingView: NSHostingView<RecordingPillView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

private extension WorkflowType {
    var pillIcon: String {
        self == .localTranscription ? "lock.fill" : icon
    }
}
