import SwiftUI
import Observation

enum PillContent: Equatable {
    case recording
    case processing
    case success
    case error(String)

    var isCancellable: Bool {
        self == .recording || self == .processing
    }
}

@Observable
@MainActor
final class RecordingPillModel {
    var content: PillContent = .recording
    var icon = "mic.fill"
    var accent = BlitzPalette.blue
    var isVisible = false
    /// Die Pille kommt als Kreis hoch und geht danach auf.
    var isExpanded = false
    /// Geglätteter Mikrofonpegel, 0...1.
    var level: Double = 0
    var time: Double = 0
    /// Ersetzt die Welle, solange das Mikrofon noch verbindet.
    var waitingText: String?
    var onCancel: () -> Void = {}

    func tick(_ dt: Double, rawLevel: Float) {
        time += dt
        // Grundrauschen abschneiden, normale Sprache auf die volle Höhe bringen.
        let target = min(1, max(0, (Double(rawLevel) - 0.22) / 0.5))
        let speed = target > level ? 22.0 : 9.0
        level += (target - level) * min(1, dt * speed)
    }
}

struct RecordingPillView: View {
    /// Platz um die Pille herum, damit der Schatten nicht abgeschnitten wird.
    static let shadowMargin: CGFloat = 28
    static let height: CGFloat = 36

    var model: RecordingPillModel
    var usesBlur = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHoveringCancel = false

    var body: some View {
        PillRevealLayout(progress: isExpanded ? 1 : 0, iconCenter: 21) {
            HStack(spacing: 10) {
                leadingIcon
                HStack(spacing: 10) {
                    center
                    if model.content.isCancellable {
                        cancelButton
                    }
                }
                .opacity(isExpanded ? 1 : 0)
            }
            .padding(.leading, 13)
            .padding(.trailing, model.content.isCancellable ? 8 : 15)
            .frame(height: Self.height)
        }
        .clipShape(Capsule())
        .background { background }
        // Steht innen, damit Breite und Hochkommen ihr eigenes Tempo haben.
        .animation(model.isExpanded ? Self.expand : Self.collapse, value: model.isExpanded)
        .shadow(color: .black.opacity(0.38), radius: 14, y: 7)
        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        .scaleEffect(model.isVisible || reduceMotion ? 1 : 0.7, anchor: .bottom)
        .offset(y: model.isVisible || reduceMotion ? 0 : 24)
        .opacity(model.isVisible ? 1 : 0)
        .animation(model.isVisible ? Self.rise : Self.sink, value: model.isVisible)
        .animation(.spring(response: 0.3, dampingFraction: 0.86), value: model.content)
        .animation(.spring(response: 0.3, dampingFraction: 0.86), value: model.waitingText)
        .padding(Self.shadowMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.colorScheme, .dark)
    }

    // MARK: - Motion

    /// Abstand zwischen Hochkommen und Aufgehen.
    static let expandDelay: TimeInterval = 0.24
    /// So lange braucht die Pille zum Verschwinden.
    static let hideDuration: TimeInterval = 0.5

    private static let rise = Animation.spring(response: 0.42, dampingFraction: 0.82)
    private static let expand = Animation.spring(response: 0.58, dampingFraction: 0.88)
    private static let collapse = Animation.spring(response: 0.32, dampingFraction: 1)
    private static let sink = Animation.easeIn(duration: 0.24).delay(0.16)

    private var isExpanded: Bool { model.isExpanded || reduceMotion }

    // MARK: - Parts

    private var leadingIcon: some View {
        Image(systemName: iconName)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(iconColor)
            .shadow(color: iconColor.opacity(model.content == .recording ? 0.55 : 0), radius: 5)
            .frame(width: 16)
            .contentTransition(.opacity)
    }

    @ViewBuilder
    private var center: some View {
        switch model.content {
        case .recording where model.waitingText != nil:
            label(model.waitingText ?? "")
        case .recording, .processing:
            PillWaveform(
                isRecording: model.content == .recording,
                level: model.level,
                time: reduceMotion ? 0 : model.time,
                accent: model.accent
            )
            .frame(width: 104, height: 20)
            .accessibilityLabel(model.content == .recording ? "Aufnahme läuft" : "Wird verarbeitet")
        case .success:
            label("Fertig")
        case .error(let message):
            label(message)
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12.5, weight: .medium))
            .foregroundStyle(BlitzPalette.text)
            .lineLimit(1)
            .truncationMode(.tail)
            .fixedSize(horizontal: text.count <= 44, vertical: true)
    }

    private var cancelButton: some View {
        Button(action: model.onCancel) {
            Image(systemName: "xmark")
                .font(.system(size: 8.5, weight: .bold))
                .foregroundStyle(isHoveringCancel ? BlitzPalette.text : BlitzPalette.muted)
                .frame(width: 20, height: 20)
                .background(Circle().fill(.white.opacity(isHoveringCancel ? 0.2 : 0.09)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { isHoveringCancel = $0 }
        .help("Verwerfen (Escape)")
        .accessibilityLabel("Aufnahme verwerfen")
    }

    private var background: some View {
        ZStack {
            if usesBlur {
                VisualEffectBackground(material: .hudWindow, blendingMode: .behindWindow)
                    .clipShape(Capsule())
            }
            Capsule().fill(BlitzPalette.surface.opacity(0.84))
            // Feiner Lichtverlauf von oben, wie bei Raycasts Panels.
            Capsule().fill(
                LinearGradient(colors: [.white.opacity(0.07), .clear], startPoint: .top, endPoint: .center)
            )
            Capsule().strokeBorder(
                LinearGradient(
                    colors: [.white.opacity(0.24), .white.opacity(0.08)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1
            )
        }
    }

    private var iconName: String {
        switch model.content {
        case .recording, .processing: return model.icon
        case .success: return "checkmark"
        case .error: return "exclamationmark.triangle.fill"
        }
    }

    private var iconColor: Color {
        switch model.content {
        case .recording: return model.accent
        case .processing: return BlitzPalette.muted
        case .success: return BlitzPalette.green
        case .error: return BlitzPalette.red
        }
    }
}

/// Gibt den Inhalt von links nach rechts frei: 0 ist ein Kreis um das Symbol, 1 die ganze Pille.
private struct PillRevealLayout: Layout {
    var progress: CGFloat
    /// Mitte des Symbols, gemessen vom linken Rand des Inhalts.
    let iconCenter: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first?.sizeThatFits(.unspecified) else { return .zero }
        return CGSize(
            width: max(content.height, content.height + (content.width - content.height) * progress),
            height: content.height
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        // Im Kreis sitzt das Symbol genau in der Mitte.
        let shift = (bounds.height / 2 - iconCenter) * (1 - progress)
        subviews.first?.place(
            at: CGPoint(x: bounds.minX + shift, y: bounds.minY),
            proposal: .unspecified
        )
    }
}

/// Balken, die beim Sprechen ausschlagen. Während der Verarbeitung läuft eine ruhige Welle durch.
private struct PillWaveform: View {
    var isRecording: Bool
    var level: Double
    var time: Double
    var accent: Color

    private static let barCount = 21

    var body: some View {
        Canvas { context, size in
            let barWidth: CGFloat = 2.4
            let step = (size.width - barWidth) / CGFloat(Self.barCount - 1)

            for index in 0..<Self.barCount {
                let value = isRecording ? recordingValue(index) : processingValue(index)
                let height = 3 + (size.height - 3) * value
                let rect = CGRect(
                    x: CGFloat(index) * step,
                    y: (size.height - height) / 2,
                    width: barWidth,
                    height: height
                )
                let color = isRecording
                    ? accent.opacity(0.5 + 0.5 * min(1, value * 1.8))
                    : BlitzPalette.muted.opacity(0.4 + 0.6 * value * 2)
                context.fill(Capsule().path(in: rect), with: .color(color))
            }
        }
    }

    private func recordingValue(_ index: Int) -> Double {
        let position = Double(index) / Double(Self.barCount - 1)
        let envelope = 0.3 + 0.7 * sin(position * .pi)
        // Zwei gegenläufige Schwingungen, damit die Balken nicht im Gleichschritt laufen.
        let seed = Double(index)
        let wobble = 0.5 + 0.28 * sin(time * 9 + seed * 1.7) + 0.22 * sin(time * 14.3 - seed * 2.9)
        return min(1, max(0, level * envelope * (0.3 + 0.9 * wobble)))
    }

    private func processingValue(_ index: Int) -> Double {
        let wave = (sin(time * 5.5 - Double(index) * 0.42) + 1) / 2
        return 0.42 * wave * wave
    }
}
