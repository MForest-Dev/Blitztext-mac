import SwiftUI

struct MicrophoneSettingsView: View {
    @Binding var selection: MicrophoneSelection

    @State private var devices: [AudioInputDevice] = []
    @State private var active: AudioInputDevice?

    var body: some View {
        SettingsSection(
            title: "Mikrofon",
            footer: "Gilt nur für Blitztext. Fehlt eins, springt ein anderes ein.",
            accessory: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(active == nil ? BlitzPalette.orange : BlitzPalette.green)
                        .frame(width: 6, height: 6)
                    Text(active.map { "Jetzt: \($0.shortName)" } ?? "Keins gefunden")
                        .font(.system(size: 11))
                        .foregroundStyle(BlitzPalette.muted)
                        .lineLimit(1)
                }
                .help(active?.name ?? "")
            },
            content: {
                row("Deckel offen", selection: $selection.lidOpen, includesBuiltIn: true)
                SettingsDivider()
                row("Deckel zu", selection: $selection.lidClosed, includesBuiltIn: false)
            }
        )
        .onChange(of: selection, initial: true) { refresh() }
        .task {
            // Deckel und iPhone können sich ändern, während die Einstellungen offen sind.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                refresh()
            }
        }
    }

    private func row(_ title: String, selection: Binding<String>, includesBuiltIn: Bool) -> some View {
        SettingsRow(title) {
            Picker(title, selection: selection) {
                if includesBuiltIn {
                    Text("MacBook").tag(MicrophoneSelection.builtIn)
                }
                Text("iPhone").tag(MicrophoneSelection.iPhone)
                Text("Wie in macOS").tag(MicrophoneSelection.system)
                ForEach(otherDevices) { Text($0.name).tag($0.id) }
                if !isKnown(selection.wrappedValue) {
                    Text("Gerät nicht verbunden").tag(selection.wrappedValue)
                }
            }
            .labelsHidden()
            .controlSize(.small)
            .fixedSize()
        }
    }

    private var otherDevices: [AudioInputDevice] {
        devices.filter { $0.kind == .other || $0.kind == .virtual }
    }

    private func isKnown(_ value: String) -> Bool {
        [MicrophoneSelection.builtIn, MicrophoneSelection.iPhone, MicrophoneSelection.system].contains(value)
            || otherDevices.contains { $0.id == value }
    }

    private func refresh() {
        devices = AudioInputDevices.all()
        active = selection.candidates(
            devices: devices,
            systemDefaultID: AudioInputDevices.systemDefaultID,
            isLidClosed: LidState.isClosed
        ).first
    }
}
