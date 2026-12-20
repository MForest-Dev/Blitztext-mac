import SwiftUI

/// Wie die einzelnen Modi schreiben, dazu die Eigennamen für alle.
struct ModeSettingsView: View {
    @Bindable var appState: AppState
    @State private var newTerm = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsSection(appState.displayName(for: .textImprover)) {
                SettingsRow("Schreibstil") {
                    SegmentedControl(
                        selection: $appState.textImprovementSettings.tone,
                        options: TextImprovementSettings.TextTone.allCases.map { ($0, $0.displayName) }
                    )
                    .frame(width: 210)
                }
                SettingsDivider()
                SettingsRow("Kontext") {
                    TextField("Kontext", text: $appState.textImprovementSettings.context, prompt: Text(""))
                        .fieldStyle(
                            placeholder: appState.textImprovementSettings.context.isEmpty
                                ? "z. B. E-Mails in der Beratung"
                                : nil
                        )
                        .frame(width: 210)
                }
                SettingsDivider()
                SettingsTextArea(
                    title: "Eigene Anweisung",
                    placeholder: "z. B. Schreibe prägnant und ohne Füllwörter.",
                    height: 52,
                    text: $appState.textImprovementSettings.systemPrompt
                )
            }

            SettingsSection(appState.displayName(for: .dampfAblassen)) {
                SettingsTextArea(
                    title: "Eigene Anweisung",
                    placeholder: "z. B. Formuliere den Text sachlich und freundlich um.",
                    height: 84,
                    text: $appState.dampfAblassenSettings.systemPrompt
                )
            }

            SettingsSection(appState.displayName(for: .emojiText)) {
                SettingsRow("Emojis") {
                    SegmentedControl(
                        selection: $appState.emojiTextSettings.emojiDensity,
                        options: EmojiTextSettings.EmojiDensity.allCases.map { ($0, $0.displayName) }
                    )
                    .frame(width: 210)
                }
            }

            termSection
        }
    }

    private var termSection: some View {
        SettingsSection("Eigennamen", footer: "Namen und Begriffe, die Blitztext richtig schreiben soll.") {
            VStack(alignment: .leading, spacing: 10) {
                if !appState.textImprovementSettings.customTerms.isEmpty {
                    FlowLayout(spacing: 5) {
                        ForEach(appState.textImprovementSettings.customTerms, id: \.self, content: termChip)
                    }
                }

                HStack(spacing: 8) {
                    TextField("Neuer Begriff", text: $newTerm, prompt: Text(""))
                        .fieldStyle(placeholder: newTerm.isEmpty ? "Neuer Begriff" : nil)
                        .onSubmit { addTerm() }
                    Button("Hinzufügen") { addTerm() }
                        .buttonStyle(ChipButtonStyle())
                        .disabled(newTerm.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding(12)
        }
    }

    private func termChip(_ term: String) -> some View {
        HStack(spacing: 5) {
            Text(term)
                .font(.system(size: 11))
                .foregroundStyle(BlitzPalette.text)
            Button {
                withAnimation(.easeOut(duration: 0.15)) {
                    appState.textImprovementSettings.customTerms.removeAll { $0 == term }
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 7.5, weight: .bold))
                    .foregroundStyle(BlitzPalette.muted)
                    .contentShape(Rectangle())
            }
            .buttonStyle(SubtleButtonStyle())
            .accessibilityLabel("\(term) entfernen")
        }
        .padding(.horizontal, 8)
        .frame(height: 22)
        .background(BlitzPalette.control, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    private func addTerm() {
        let trimmed = newTerm.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !appState.textImprovementSettings.customTerms.contains(trimmed) else { return }
        withAnimation(.easeOut(duration: 0.15)) {
            appState.textImprovementSettings.customTerms.append(trimmed)
        }
        newTerm = ""
    }
}
