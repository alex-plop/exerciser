import AppKit

final class PulseView: NSView {
    var color: NSColor = .systemRed {
        didSet { needsDisplay = true }
    }
    var pulseAlpha: CGFloat = 0 {
        didSet { needsDisplay = true }
    }

    /// Primary (left) click — reset the timer.
    var onPrimaryClick: (() -> Void)?
    /// Secondary (right or control) click — show the menu.
    var onSecondaryClick: (() -> Void)?

    // Handle clicks here rather than via the status button's action: as the
    // hit-test target, this view reliably receives both left and right mouse
    // events, whereas NSStatusBarButton's cell only tracks the left button.
    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) {
            onSecondaryClick?()
        } else {
            onPrimaryClick?()
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        onSecondaryClick?()
    }

    override var intrinsicContentSize: NSSize {
        let thickness = NSStatusBar.system.thickness
        return NSSize(width: thickness, height: thickness)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let margin: CGFloat = 4
        let diameter = bounds.height - margin * 2
        let rect = NSRect(
            x: (bounds.width - diameter) / 2,
            y: (bounds.height - diameter) / 2,
            width: diameter,
            height: diameter
        )
        let path = NSBezierPath(ovalIn: rect)

        color.setFill()
        path.fill()

        if pulseAlpha > 0 {
            NSColor.white.withAlphaComponent(pulseAlpha).setFill()
            path.fill()
        }
    }
}
