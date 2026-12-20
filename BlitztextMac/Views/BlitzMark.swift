import SwiftUI

/// Das Blitztext-Zeichen: ein Blitz inmitten einer Schallwelle.
/// `compact` hat weniger Balken und kräftigere Formen für kleine Größen.
struct BlitzMark: Shape {
    enum Part { case all, bolt, bars }

    var part = Part.all
    var compact = true

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if part != .bolt { path.addPath(bars) }
        if part != .bars { path.addPath(bolt) }

        let scale = min(rect.width, rect.height) / 100
        return path.applying(
            CGAffineTransform(translationX: rect.midX, y: rect.midY)
                .scaledBy(x: scale, y: scale)
                .translatedBy(x: -50, y: -50)
        )
    }

    // Gezeichnet auf 100 x 100 Einheiten.

    private var bars: Path {
        let width: CGFloat = compact ? 10 : 8
        let gap: CGFloat = compact ? 7 : 6
        let heights: [CGFloat] = compact ? [34] : [42, 20]
        var path = Path()
        var edge = boltSize.width / 2 + gap
        for height in heights {
            for x in [50 - edge - width, 50 + edge] {
                path.addPath(Capsule().path(in: CGRect(x: x, y: 50 - height / 2, width: width, height: height)))
            }
            edge += width + gap
        }
        return path
    }

    private var boltSize: CGSize {
        compact ? CGSize(width: 46, height: 84) : CGSize(width: 44, height: 80)
    }

    private var bolt: Path {
        let points: [(CGFloat, CGFloat)] = [
            (0.62, 0), (0.10, 0.56), (0.46, 0.56), (0.36, 1), (0.90, 0.40), (0.54, 0.40),
        ]
        var path = Path()
        path.addLines(points.map {
            CGPoint(x: 50 + ($0.0 - 0.5) * boltSize.width, y: 50 + ($0.1 - 0.5) * boltSize.height)
        })
        path.closeSubpath()
        // Die Kontur rundet die Ecken ab.
        return path.union(path.strokedPath(StrokeStyle(lineWidth: 5, lineJoin: .round)))
    }
}
