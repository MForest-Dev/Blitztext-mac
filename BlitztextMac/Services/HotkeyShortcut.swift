import AppKit
import Carbon.HIToolbox

/// Frei belegbares Alternativ-Kürzel ohne fn-Taste.
/// Nötig, weil viele externe Tastaturen fn intern verarbeiten und macOS die Taste nie sieht.
struct HotkeyShortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt32  // Carbon-Modifier-Maske
    var keyLabel: String

    var displayLabel: String {
        var symbols = ""
        if modifiers & UInt32(controlKey) != 0 { symbols += "\u{2303}" }
        if modifiers & UInt32(optionKey) != 0 { symbols += "\u{2325}" }
        if modifiers & UInt32(shiftKey) != 0 { symbols += "\u{21E7}" }
        if modifiers & UInt32(cmdKey) != 0 { symbols += "\u{2318}" }
        return symbols + keyLabel
    }

    func hasSameKeys(as other: HotkeyShortcut) -> Bool {
        keyCode == other.keyCode && modifiers == other.modifiers
    }

    /// Verhindert Kürzel, die normales Tippen oder Standardbefehle (z. B. Cmd+C) systemweit blockieren.
    var isSafeGlobalShortcut: Bool {
        if Self.functionKeyLabels[Int(keyCode)] != nil { return true }
        if modifiers & UInt32(controlKey) != 0 { return true }
        let hasCommand = modifiers & UInt32(cmdKey) != 0
        return hasCommand && modifiers & UInt32(optionKey | shiftKey) != 0
    }

    init(keyCode: UInt32, modifiers: UInt32, keyLabel: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.keyLabel = keyLabel
    }

    init(event: NSEvent) {
        var mask = 0
        if event.modifierFlags.contains(.control) { mask |= controlKey }
        if event.modifierFlags.contains(.option) { mask |= optionKey }
        if event.modifierFlags.contains(.shift) { mask |= shiftKey }
        if event.modifierFlags.contains(.command) { mask |= cmdKey }

        self.init(
            keyCode: UInt32(event.keyCode),
            modifiers: UInt32(mask),
            keyLabel: Self.label(for: event)
        )
    }

    /// Schlüssel ist `WorkflowType.rawValue`, damit die JSON-Datei lesbar bleibt.
    static let defaults: [String: HotkeyShortcut] = {
        let keys: [(WorkflowType, Int, String)] = [
            (.transcription, kVK_ANSI_1, "1"),
            (.localTranscription, kVK_ANSI_2, "2"),
            (.textImprover, kVK_ANSI_3, "3"),
            (.dampfAblassen, kVK_ANSI_4, "4"),
            (.emojiText, kVK_ANSI_5, "5"),
        ]
        return Dictionary(uniqueKeysWithValues: keys.map { type, keyCode, label in
            (type.rawValue, HotkeyShortcut(
                keyCode: UInt32(keyCode),
                modifiers: UInt32(controlKey | optionKey),
                keyLabel: label
            ))
        })
    }()

    private static func label(for event: NSEvent) -> String {
        let keyCode = Int(event.keyCode)
        if let label = functionKeyLabels[keyCode] ?? specialKeyLabels[keyCode] {
            return label
        }

        let character = (event.characters(byApplyingModifiers: []) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !character.isEmpty else { return "Taste \(keyCode)" }
        let prefix = event.modifierFlags.contains(.numericPad) ? "Num " : ""
        return prefix + character.uppercased()
    }

    private static let functionKeyLabels: [Int: String] = [
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5",
        kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10",
        kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15",
        kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20",
    ]

    private static let specialKeyLabels: [Int: String] = [
        kVK_Space: "Leertaste", kVK_Return: "\u{21A9}", kVK_ANSI_KeypadEnter: "\u{2305}",
        kVK_Tab: "\u{21E5}", kVK_Delete: "\u{232B}", kVK_ForwardDelete: "\u{2326}",
        kVK_LeftArrow: "\u{2190}", kVK_RightArrow: "\u{2192}",
        kVK_UpArrow: "\u{2191}", kVK_DownArrow: "\u{2193}",
        kVK_Home: "\u{2196}", kVK_End: "\u{2198}",
        kVK_PageUp: "\u{21DE}", kVK_PageDown: "\u{21DF}",
    ]
}
