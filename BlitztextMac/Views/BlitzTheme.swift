import SwiftUI

/// Farben und Flächen für Menü und Aufnahme-Pille, angelehnt an Raycast.
/// Blitztext ist bewusst immer dunkel, unabhängig vom Systemmodus.
enum BlitzPalette {
    static let surface = Color(red: 0.067, green: 0.071, blue: 0.078)
    static let text = Color(red: 0.957, green: 0.957, blue: 0.965)
    static let muted = Color(red: 0.612, green: 0.612, blue: 0.616)
    static let faint = Color(red: 0.43, green: 0.435, blue: 0.45)

    static let blue = Color(red: 0.341, green: 0.757, blue: 1.0)
    static let green = Color(red: 0.349, green: 0.831, blue: 0.600)
    static let red = Color(red: 1.0, green: 0.388, blue: 0.388)
    static let orange = Color(red: 1.0, green: 0.624, blue: 0.263)
    static let yellow = Color(red: 1.0, green: 0.773, blue: 0.200)
    static let purple = Color(red: 0.702, green: 0.561, blue: 1.0)
    static let cyan = Color(red: 0.369, green: 0.890, blue: 0.871)

    static let hairline = Color.white.opacity(0.08)
    static let control = Color.white.opacity(0.07)
    static let hover = Color.white.opacity(0.08)
}

extension WorkflowType {
    var color: Color {
        switch self {
        case .transcription: return BlitzPalette.blue
        case .localTranscription: return BlitzPalette.green
        case .textImprover: return BlitzPalette.purple
        case .dampfAblassen: return BlitzPalette.orange
        case .emojiText: return BlitzPalette.cyan
        }
    }
}

// MARK: - Building Blocks

struct Hairline: View {
    var body: some View {
        Rectangle().fill(BlitzPalette.hairline).frame(height: 1)
    }
}

/// Farbiges Symbol auf getönter Kachel.
struct IconTile: View {
    let systemName: String
    let color: Color

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 24, height: 24)
            .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

struct KeyCap: View {
    let label: String

    var body: some View {
        Text(label)
            .font(.system(size: 10.5, weight: .medium))
            .foregroundStyle(BlitzPalette.muted)
            .padding(.horizontal, 5)
            .frame(minWidth: 20, minHeight: 19)
            .background(BlitzPalette.control, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}

/// Getönter Hinweis mit einer Aktion.
struct NoticeCard: View {
    let icon: String
    let title: String
    let detail: String
    var actionTitle: String?
    var action: () -> Void = {}

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(BlitzPalette.orange)
                .frame(width: 18, height: 18)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(BlitzPalette.text)
                Text(detail)
                    .font(.system(size: 10.5))
                    .foregroundStyle(BlitzPalette.muted)
            }
            .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            if let actionTitle {
                Button(actionTitle, action: action)
                    .buttonStyle(ChipButtonStyle())
            }
        }
        .padding(10)
        .background(BlitzPalette.orange.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(BlitzPalette.orange.opacity(0.16), lineWidth: 1)
        )
    }
}

struct SegmentedControl<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [(value: Value, title: String)]

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                let isSelected = option.value == selection
                Button {
                    selection = option.value
                } label: {
                    Text(option.title)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(isSelected ? BlitzPalette.text : BlitzPalette.muted)
                        .frame(maxWidth: .infinity, minHeight: 24)
                        .background(
                            isSelected ? Color.white.opacity(0.13) : .clear,
                            in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(2)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .animation(.easeOut(duration: 0.12), value: selection)
    }
}

// MARK: - Styles

/// Für Symbole und Textlinks ohne eigene Fläche.
struct SubtleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.5 : 1.0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct ChipButtonStyle: ButtonStyle {
    var tint: Color = BlitzPalette.text
    var isWide = false

    func makeBody(configuration: Configuration) -> some View {
        ChipLabel(configuration: configuration, tint: tint, isWide: isWide)
    }

    private struct ChipLabel: View {
        let configuration: Configuration
        let tint: Color
        let isWide: Bool
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(tint)
                .lineLimit(1)
                .padding(.horizontal, 9)
                .frame(maxWidth: isWide ? .infinity : nil, minHeight: 24)
                .background(
                    Color.white.opacity(configuration.isPressed ? 0.18 : (isHovered && isEnabled ? 0.13 : 0.08)),
                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                )
                .contentShape(Rectangle())
                .opacity(isEnabled ? 1 : 0.45)
                .onHover { isHovered = $0 }
        }
    }
}

private struct FieldBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(BlitzPalette.hairline, lineWidth: 1)
            )
    }
}

extension View {
    func fieldBackground() -> some View { modifier(FieldBackground()) }

    /// Einzeiliges Eingabefeld auf dunkler Fläche.
    /// Den Platzhalter zeichnen wir selbst, weil macOS seine Farbe nicht übernimmt.
    func fieldStyle(placeholder: String?) -> some View {
        textFieldStyle(.plain)
            .font(.system(size: 11.5))
            .padding(.horizontal, 8)
            .frame(height: 27)
            .overlay(alignment: .leading) {
                if let placeholder {
                    Text(placeholder)
                        .font(.system(size: 11.5))
                        .foregroundStyle(BlitzPalette.faint)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .fieldBackground()
    }
}
