import AppKit

enum MenuBarStatus: Equatable {
    case idle
    case recording(WorkflowType)
    case processing(WorkflowType)
    case success(WorkflowType?)
    case error(WorkflowType?)
}

@MainActor
final class MenuBarStatusController {
    private weak var button: NSStatusBarButton?
    private var animationTimer: Timer?
    private var phase: Double = 0          // continuous animation phase in seconds
    private var currentStatus: MenuBarStatus = .idle

    func attach(to button: NSStatusBarButton) {
        self.button = button
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyDown
        renderCurrentStatus()
    }

    func update(to status: MenuBarStatus) {
        currentStatus = status
        phase = 0
        configureAnimationIfNeeded()
        renderCurrentStatus()
    }

    private func configureAnimationIfNeeded() {
        stopAnimation()

        switch currentStatus {
        case .recording, .processing:
            startAnimation(interval: 1.0 / 30.0)   // smooth breathing
        default:
            break
        }
    }

    private func startAnimation(interval: TimeInterval) {
        let timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick(interval)
            }
        }
        animationTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopAnimation() {
        animationTimer?.invalidate()
        animationTimer = nil
    }

    private func tick(_ dt: TimeInterval) {
        phase += dt
        renderCurrentStatus()
    }

    private func renderCurrentStatus() {
        guard let button else { return }
        let rendered = MenuBarRingIcon.makeImage(for: currentStatus, phase: phase)
        rendered.image.isTemplate = rendered.isTemplate
        button.image = rendered.image
        button.toolTip = tooltip(for: currentStatus)
    }

    private func tooltip(for status: MenuBarStatus) -> String {
        switch status {
        case .idle:
            return "Blitztext ist bereit"
        case .recording(let type):
            return "\(type.displayName): Aufnahme läuft"
        case .processing(let type):
            return "\(type.displayName): Verarbeitung läuft"
        case .success(let type):
            if let type {
                return "\(type.displayName): Fertig"
            }
            return "Blitztext: Fertig"
        case .error(let type):
            if let type {
                return "\(type.displayName): Fehler"
            }
            return "Blitztext: Fehler"
        }
    }

    deinit {
        animationTimer?.invalidate()
    }
}

// MARK: - Ring Icon Renderer

private enum MenuBarRingIcon {
    struct Rendered {
        let image: NSImage
        let isTemplate: Bool
    }

    private static let size = NSSize(width: 18, height: 18)
    private static let recordingYellow = NSColor(srgbRed: 1.0, green: 0.80, blue: 0.0, alpha: 1.0)
    private static let successGreen = NSColor(srgbRed: 0.30, green: 0.78, blue: 0.36, alpha: 1.0)
    private static let errorOrange = NSColor(srgbRed: 1.0, green: 0.46, blue: 0.20, alpha: 1.0)

    static func makeImage(for status: MenuBarStatus, phase: Double) -> Rendered {
        switch status {
        case .idle:
            // Monochrome template ring — adapts to light/dark menu bar.
            return Rendered(image: ring(color: .black, alpha: 1.0), isTemplate: true)

        case .processing:
            // Gentle monochrome breathing while the result is being prepared.
            let alpha = 0.55 + 0.45 * pulse(phase, period: 1.4)
            return Rendered(image: ring(color: .black, alpha: alpha), isTemplate: true)

        case .recording:
            // Yellow breathing ring with a soft halo.
            let alpha = 0.45 + 0.55 * pulse(phase, period: 1.0)
            let image = ring(color: recordingYellow, alpha: alpha, haloAlpha: alpha * 0.45)
            return Rendered(image: image, isTemplate: false)

        case .success:
            return Rendered(image: ring(color: successGreen, alpha: 1.0), isTemplate: false)

        case .error:
            return Rendered(image: ring(color: errorOrange, alpha: 1.0), isTemplate: false)
        }
    }

    /// Smooth 0...1 sine pulse.
    private static func pulse(_ phase: Double, period: Double) -> Double {
        let x = sin((phase / period) * 2 * .pi)
        return (x + 1) / 2
    }

    private static func ring(
        color: NSColor,
        alpha: CGFloat,
        haloAlpha: CGFloat = 0
    ) -> NSImage {
        let image = NSImage(size: size, flipped: false) { bounds in
            let inset: CGFloat = 3.4
            let lineWidth: CGFloat = 1.7
            let rect = bounds.insetBy(dx: inset, dy: inset)

            if haloAlpha > 0 {
                let haloRect = rect.insetBy(dx: -1.4, dy: -1.4)
                let haloPath = NSBezierPath(ovalIn: haloRect)
                color.withAlphaComponent(haloAlpha).setStroke()
                haloPath.lineWidth = 2.2
                haloPath.stroke()
            }

            let path = NSBezierPath(ovalIn: rect)
            color.withAlphaComponent(alpha).setStroke()
            path.lineWidth = lineWidth
            path.stroke()
            return true
        }
        image.size = size
        return image
    }
}
