import SwiftUI

/// Mikrofon, Tastenkürzel und lokaler Modus.
struct GeneralSettingsView: View {
    @Bindable var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            MicrophoneSettingsView(selection: $appState.appSettings.microphone)
            shortcutSection
            localModeSection
        }
        .onDisappear { appState.cancelShortcutRecording() }
    }

    // MARK: - Tastenkürzel

    private var shortcutSection: some View {
        SettingsSection(
            title: "Tastenkürzel",
            footer: "Rechts: zweites Kürzel ohne fn, zum Ändern anklicken.",
            accessory: {
                Button("Zurücksetzen") { appState.resetAlternativeShortcuts() }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(BlitzPalette.faint)
                    .buttonStyle(SubtleButtonStyle())
            },
            content: {
                SettingsRow("Auslösen") {
                    SegmentedControl(
                        selection: $appState.appSettings.hotkeyMode,
                        options: HotkeyMode.allCases.map { ($0, $0.displayName) }
                    )
                    .frame(width: 160)
                    .help(appState.appSettings.hotkeyMode.description)
                }

                ForEach(WorkflowType.allCases) { type in
                    SettingsDivider()
                    ShortcutRow(appState: appState, type: type)
                }

                if let errorText = appState.shortcutErrorText {
                    SettingsMessage(text: errorText, color: BlitzPalette.red)
                }
            }
        )
    }

    // MARK: - Lokaler Modus

    private var localModeSection: some View {
        SettingsSection(
            "Lokaler Modus",
            footer: "Nichts verlässt diesen Mac. Dafür pausieren Blitztext+, $%&! und :)."
        ) {
            SettingsRow("Nur lokal verarbeiten") {
                SettingsToggle(title: "Nur lokal verarbeiten", isOn: Binding(
                    get: { appState.appSettings.secureLocalModeEnabled },
                    set: { isOn in
                        appState.appSettings.secureLocalModeEnabled = isOn
                        if isOn && !appState.selectedLocalModelIsInstalled {
                            appState.installSelectedLocalModel()
                        }
                    }
                ))
            }

            SettingsDivider()
            SettingsRow("Modell") {
                Picker("Modell", selection: Binding(
                    get: { appState.selectedLocalModelName },
                    set: { appState.appSettings.selectedLocalTranscriptionModelName = $0 }
                )) {
                    ForEach(LocalTranscriptionService.modelOptions()) { model in
                        Text("\(model.displayName) · \(model.installStateLabel)").tag(model.id)
                    }
                }
                .labelsHidden()
                .controlSize(.small)
                .fixedSize()
                .disabled(appState.isDownloadingLocalModel)

                Link(destination: LocalTranscriptionService.modelPageURL(for: appState.selectedLocalModelName)) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 12))
                        .foregroundStyle(BlitzPalette.muted)
                }
                .help("Modellseite öffnen")
                .accessibilityLabel("Modellseite öffnen")
            }

            if let progress = appState.localModelDownloadProgress {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: progress)
                    Text(appState.localModelDownloadStatusText ?? "Modell wird geladen ...")
                        .font(.system(size: 10.5))
                        .foregroundStyle(BlitzPalette.muted)
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            } else if !appState.selectedLocalModelIsInstalled {
                Button(appState.localModelDownloadButtonTitle) { appState.installSelectedLocalModel() }
                    .buttonStyle(ChipButtonStyle(isWide: true))
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
            }

            if let errorText = appState.localModelDownloadErrorText {
                SettingsMessage(text: errorText, color: BlitzPalette.red)
            }
        }
    }
}

private struct ShortcutRow: View {
    @Bindable var appState: AppState
    let type: WorkflowType

    @State private var isHovered = false

    private var isRecording: Bool { appState.recordingShortcutType == type }

    var body: some View {
        let shortcut = appState.alternativeShortcut(for: type)
        let isRejected = shortcut != nil && appState.hotkeyService.rejectedAlternatives.contains(type)

        HStack(spacing: 8) {
            Image(systemName: type.icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(type.color)
                .frame(width: 18)

            Text(appState.displayName(for: type))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(BlitzPalette.text)
                .lineLimit(1)

            Spacer(minLength: 4)

            if shortcut != nil, isHovered, !isRecording {
                Button {
                    appState.clearAlternativeShortcut(for: type)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(BlitzPalette.faint)
                }
                .buttonStyle(SubtleButtonStyle())
                .help("Zweites Kürzel entfernen")
                .accessibilityLabel("Zweites Kürzel entfernen")
            }

            if isRejected {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(BlitzPalette.orange)
                    .help("macOS hat dieses Kürzel abgelehnt. Bitte ein anderes wählen.")
            }

            if !isRecording {
                HStack(spacing: 3) {
                    ForEach(type.hotkeySymbols, id: \.self) { KeyCap(label: $0) }
                }
            }

            Button {
                if isRecording {
                    appState.cancelShortcutRecording()
                } else {
                    appState.startShortcutRecording(for: type)
                }
            } label: {
                Text(isRecording ? "Tasten drücken \u{2026}" : (shortcut?.displayLabel ?? "Festlegen"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(
                        isRecording ? BlitzPalette.blue : (shortcut == nil ? BlitzPalette.faint : BlitzPalette.text)
                    )
                    .lineLimit(1)
                    .frame(width: isRecording ? 110 : 68, height: 22)
                    .fieldBackground()
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(isRecording ? BlitzPalette.blue : .clear, lineWidth: 1)
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Klicken und neue Tastenkombination drücken, Escape bricht ab")
        }
        .padding(.horizontal, 12)
        .frame(height: 36)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .contextMenu {
            if shortcut != nil {
                Button("Zweites Kürzel entfernen") { appState.clearAlternativeShortcut(for: type) }
            }
        }
    }
}
