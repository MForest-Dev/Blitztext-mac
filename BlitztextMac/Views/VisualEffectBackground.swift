import SwiftUI
import AppKit

/// Frosted-glass backdrop for the popover, backed by `NSVisualEffectView`.
/// Preferred over SwiftUI's `.ultraThinMaterial` here because the popover already
/// carries its own material; a real vibrancy view reads cleaner than stacking blurs.
struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .popover
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
        view.blendingMode = blendingMode
    }
}
