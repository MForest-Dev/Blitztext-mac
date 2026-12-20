import SwiftUI

struct WorkflowRowView: View {
    let type: WorkflowType
    let enabled: Bool
    let title: String
    let subtitle: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                IconTile(systemName: type.icon, color: type.color)

                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(BlitzPalette.text)
                    .lineLimit(1)
                    .layoutPriority(1)

                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(BlitzPalette.faint)
                    .lineLimit(1)

                Spacer(minLength: 4)

                HStack(spacing: 3) {
                    ForEach(type.hotkeySymbols, id: \.self) { KeyCap(label: $0) }
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 38)
            .background(
                isHovered && enabled ? BlitzPalette.hover : .clear,
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
        .help(subtitle)
        .onHover { isHovered = $0 }
    }
}

extension WorkflowType {
    var hotkeySymbols: [String] {
        hotkeyLabel.components(separatedBy: " + ").map { key in
            switch key {
            case "Shift": return "\u{21E7}"
            case "Control", "Ctrl": return "\u{2303}"
            case "Option": return "\u{2325}"
            case "Cmd": return "\u{2318}"
            default: return key
            }
        }
    }
}
