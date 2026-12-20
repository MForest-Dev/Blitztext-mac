import Carbon.HIToolbox
import Cocoa
import Observation

enum HotkeyMode: String, Codable, CaseIterable, Identifiable {
    case hold    // Tasten halten = aufnehmen, loslassen = stoppen
    case toggle  // Einmal drücken = starten, nochmal = stoppen

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .hold: return "Halten"
        case .toggle: return "Drücken"
        }
    }

    var description: String {
        switch self {
        case .hold: return "Tasten halten zum Aufnehmen, loslassen zum Stoppen. Escape verwirft."
        case .toggle: return "Einmal drücken zum Starten, nochmal zum Stoppen. Escape verwirft."
        }
    }
}

enum HotkeyEvent {
    case down(WorkflowType)  // Keys pressed
    case up(WorkflowType)    // Keys released (for hold mode)
    case cancel              // Escape pressed, discards the recording
}

@Observable
@MainActor
final class HotkeyService {
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var keyMonitor: Any?
    private var localKeyMonitor: Any?
    private var activeCombo: WorkflowType?  // Which combo is currently held
    /// Nach dem Verwerfen startet erst wieder etwas, wenn die fn-Kombination losgelassen wurde.
    private var waitsForComboRelease = false

    // Alternativ-Kürzel (ohne fn), systemweit über Carbon registriert
    private static let hotKeySignature: OSType = 0x424C_5458  // "BLTX"
    private var alternativeShortcuts: [WorkflowType: HotkeyShortcut] = [:]
    private var hotKeyRefs: [EventHotKeyRef] = []
    private var hotKeyHandler: EventHandlerRef?
    private var activeAlternative: WorkflowType?
    private var alternativesSuspended = false

    /// Kürzel, die macOS abgelehnt hat (z. B. weil eine andere App sie exklusiv belegt).
    private(set) var rejectedAlternatives: Set<WorkflowType> = []

    var onHotkeyEvent: ((HotkeyEvent) -> Void)?

    func start() {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            Task { @MainActor in
                self?.handleFlags(event)
            }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            Task { @MainActor in
                self?.handleFlags(event)
            }
            return event
        }
        // Escape verwirft die Aufnahme, egal ob Blitztext oder eine andere App vorne ist.
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 {
                Task { @MainActor in self?.onHotkeyEvent?(.cancel) }
            }
            return event
        }
        keyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            Task { @MainActor in
                if event.keyCode == 53 { // Escape
                    self?.onHotkeyEvent?(.cancel)
                }
            }
        }
        installHotKeyHandler()
        registerAlternatives()
    }

    func stop() {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        if let localKeyMonitor { NSEvent.removeMonitor(localKeyMonitor) }
        globalMonitor = nil
        localMonitor = nil
        keyMonitor = nil
        localKeyMonitor = nil
        unregisterAlternatives()
        if let hotKeyHandler { RemoveEventHandler(hotKeyHandler) }
        hotKeyHandler = nil
    }

    // MARK: - Alternative Shortcuts

    func setAlternativeShortcuts(_ shortcuts: [String: HotkeyShortcut]) {
        alternativeShortcuts = [:]
        for (key, shortcut) in shortcuts {
            guard let type = WorkflowType(rawValue: key) else { continue }
            alternativeShortcuts[type] = shortcut
        }
        registerAlternatives()
    }

    /// Während der Nutzer ein neues Kürzel eingibt, dürfen die alten nicht auslösen.
    func setAlternativesSuspended(_ suspended: Bool) {
        guard alternativesSuspended != suspended else { return }
        alternativesSuspended = suspended
        registerAlternatives()
    }

    private func installHotKeyHandler() {
        guard hotKeyHandler == nil else { return }

        var eventTypes = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }

                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard status == noErr else { return status }

                let index = Int(hotKeyID.id)
                let isPressed = GetEventKind(event) == UInt32(kEventHotKeyPressed)
                let service = Unmanaged<HotkeyService>.fromOpaque(userData).takeUnretainedValue()
                // Carbon liefert Hotkey-Events immer auf dem Main Thread.
                MainActor.assumeIsolated {
                    service.handleAlternative(index: index, isPressed: isPressed)
                }
                return noErr
            },
            eventTypes.count,
            &eventTypes,
            Unmanaged.passUnretained(self).toOpaque(),
            &hotKeyHandler
        )
    }

    private func registerAlternatives() {
        unregisterAlternatives()
        guard hotKeyHandler != nil, !alternativesSuspended else { return }

        var rejected: Set<WorkflowType> = []
        for (index, type) in WorkflowType.allCases.enumerated() {
            guard let shortcut = alternativeShortcuts[type] else { continue }

            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(
                shortcut.keyCode,
                shortcut.modifiers,
                EventHotKeyID(signature: Self.hotKeySignature, id: UInt32(index)),
                GetApplicationEventTarget(),
                0,
                &ref
            )
            if status == noErr, let ref {
                hotKeyRefs.append(ref)
            } else {
                rejected.insert(type)
            }
        }
        rejectedAlternatives = rejected
    }

    private func unregisterAlternatives() {
        hotKeyRefs.forEach { UnregisterEventHotKey($0) }
        hotKeyRefs = []

        // Das Loslassen käme nach dem Abmelden nicht mehr an.
        if let type = activeAlternative {
            activeAlternative = nil
            onHotkeyEvent?(.up(type))
        }
    }

    private func handleAlternative(index: Int, isPressed: Bool) {
        guard WorkflowType.allCases.indices.contains(index) else { return }
        let type = WorkflowType.allCases[index]

        if isPressed {
            guard activeCombo == nil, activeAlternative == nil else { return }
            activeAlternative = type
            onHotkeyEvent?(.down(type))
        } else if activeAlternative == type {
            activeAlternative = nil
            onHotkeyEvent?(.up(type))
        }
    }

    // MARK: - fn Combos

    private func handleFlags(_ event: NSEvent) {
        guard activeAlternative == nil else { return }

        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        if waitsForComboRelease {
            let comboStillHeld = flags.contains(.function)
                && !flags.isDisjoint(with: [.shift, .control, .option, .command])
            if comboStillHeld { return }
            waitsForComboRelease = false
        }

        // fn + Shift + Control -> local transcription
        if flags == [.function, .shift, .control] {
            if activeCombo == nil {
                activeCombo = .localTranscription
                onHotkeyEvent?(.down(.localTranscription))
            }
            return
        }

        // fn + Shift -> transcription
        if flags == [.function, .shift] {
            if activeCombo == nil {
                activeCombo = .transcription
                onHotkeyEvent?(.down(.transcription))
            }
            return
        }

        // fn + Control -> Textverbesserer
        if flags == [.function, .control] {
            if activeCombo == nil {
                activeCombo = .textImprover
                onHotkeyEvent?(.down(.textImprover))
            }
            return
        }

        // fn + Option -> Rage Mode
        if flags == [.function, .option] {
            if activeCombo == nil {
                activeCombo = .dampfAblassen
                onHotkeyEvent?(.down(.dampfAblassen))
            }
            return
        }

        // fn + Command -> Emoji Mode
        if flags == [.function, .command] {
            if activeCombo == nil {
                activeCombo = .emojiText
                onHotkeyEvent?(.down(.emojiText))
            }
            return
        }

        // Keys released -- fire up event
        if let combo = activeCombo {
            activeCombo = nil
            onHotkeyEvent?(.up(combo))
        }
    }

    func ignoreHeldKeysUntilRelease() {
        waitsForComboRelease = activeCombo != nil
        activeCombo = nil
        activeAlternative = nil
    }
}
