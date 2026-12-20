// Zeichnet das App-Icon in allen Größen. Aufruf: tools/app-icon/render.sh
import AppKit
import SwiftUI

func rgb(_ hex: UInt) -> Color {
    Color(
        red: Double((hex >> 16) & 255) / 255,
        green: Double((hex >> 8) & 255) / 255,
        blue: Double(hex & 255) / 255
    )
}

func vertical(_ top: Color, _ bottom: Color) -> LinearGradient {
    LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)
}

struct AppIcon: View {
    /// Kräftigere Formen für kleine Größen.
    let compact: Bool

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: 185, style: .continuous)
        ZStack {
            tile.fill(vertical(rgb(0x2A2C31), rgb(0x0D0E11)))
            tile.fill(RadialGradient(
                colors: [rgb(0xFFB347).opacity(0.2), .clear],
                center: .center, startRadius: 0, endRadius: 430
            ))
            tile.strokeBorder(vertical(.white.opacity(0.28), .white.opacity(0.04)), lineWidth: 5)
            ZStack {
                BlitzMark(part: .bars, compact: compact).fill(vertical(.white, rgb(0xD5D6DC)))
                BlitzMark(part: .bolt, compact: compact).fill(vertical(rgb(0xFFD95A), rgb(0xFF9F43)))
            }
            .frame(width: compact ? 700 : 530, height: compact ? 700 : 530)
            .shadow(color: rgb(0xFFA030).opacity(0.35), radius: 38)
        }
        .frame(width: 824, height: 824)
        .frame(width: 1024, height: 1024)
    }
}

@MainActor
func write(_ view: some View, scale: CGFloat, to path: String) throws {
    let renderer = ImageRenderer(content: view)
    renderer.scale = scale
    let data = NSBitmapImageRep(cgImage: renderer.cgImage!).representation(using: .png, properties: [:])!
    try data.write(to: URL(fileURLWithPath: path))
}

// Argumente: Paare aus Pixelgröße und Zieldatei.
try MainActor.assumeIsolated {
    var arguments = CommandLine.arguments.dropFirst()
    while let size = arguments.popFirst().flatMap(Int.init), let path = arguments.popFirst() {
        try write(AppIcon(compact: size <= 32), scale: CGFloat(size) / 1024, to: path)
    }
}
