import SwiftUI

/// Aufnahme, Verarbeitung und Ergebnis im geöffneten Menü, gleich für alle Modi.
struct WorkflowActiveView: View {
    let workflow: any Workflow
    let onDiscard: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            switch workflow.phase {
            case .idle, .running:
                if workflow.isRecording {
                    recording
                } else {
                    processing
                }
            case .done(let text):
                result(
                    icon: "checkmark",
                    color: BlitzPalette.green,
                    title: "Fertig",
                    detail: text,
                    lineLimit: 3
                )
            case .error(let message):
                result(
                    icon: "exclamationmark.triangle.fill",
                    color: BlitzPalette.red,
                    title: "Das hat nicht geklappt",
                    detail: message,
                    lineLimit: nil
                )
                Button("Nochmal versuchen") {
                    workflow.reset()
                    workflow.start()
                }
                .buttonStyle(ChipButtonStyle(isWide: true))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
    }

    private var recording: some View {
        Group {
            WaveformView(audioLevel: workflow.audioLevel, isRecording: true, accentColor: workflow.type.color)

            Text(workflow.microphoneWaitingText ?? "Ich höre zu \u{2026}")
                .font(.system(size: 12))
                .foregroundStyle(BlitzPalette.muted)

            HStack(spacing: 8) {
                Button("Verwerfen", action: onDiscard)
                    .buttonStyle(ChipButtonStyle(tint: BlitzPalette.muted, isWide: true))
                Button("Stoppen und einfügen") { workflow.stop() }
                    .buttonStyle(ChipButtonStyle(isWide: true))
            }
        }
    }

    private var processing: some View {
        Group {
            ProgressView()
                .controlSize(.small)
            if case .running(let message) = workflow.phase {
                Text(message)
                    .font(.system(size: 12))
                    .foregroundStyle(BlitzPalette.muted)
            }
            Button("Verwerfen", action: onDiscard)
                .buttonStyle(ChipButtonStyle(tint: BlitzPalette.muted))
        }
    }

    private func result(
        icon: String,
        color: Color,
        title: String,
        detail: String,
        lineLimit: Int?
    ) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.14), in: Circle())
            Text(title)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(BlitzPalette.text)
            Text(detail)
                .font(.system(size: 11.5))
                .foregroundStyle(BlitzPalette.muted)
                .multilineTextAlignment(.center)
                .lineLimit(lineLimit)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
