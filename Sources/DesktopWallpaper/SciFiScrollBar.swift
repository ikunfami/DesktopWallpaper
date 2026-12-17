import AppKit
import SwiftUI

struct SciFiScrollView<Content: View>: NSViewRepresentable {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.hasHorizontalScroller = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = false
        scrollView.scrollerStyle = .overlay
        scrollView.verticalScroller = SciFiScroller()

        let hostingView = NSHostingView(rootView: content)
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        hostingView.setContentCompressionResistancePriority(.required, for: .vertical)
        scrollView.documentView = hostingView
        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: scrollView.contentView.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: scrollView.contentView.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: scrollView.contentView.topAnchor),
            hostingView.bottomAnchor.constraint(greaterThanOrEqualTo: scrollView.contentView.bottomAnchor)
        ])
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        (nsView.documentView as? NSHostingView<Content>)?.rootView = content
    }
}

private final class SciFiScroller: NSScroller {
    override func draw(_ dirtyRect: NSRect) {
        NSColor.clear.setFill()
        dirtyRect.fill()

        let slotPath = NSBezierPath(
            roundedRect: rect(for: .knobSlot).insetBy(dx: 5, dy: 4),
            xRadius: 3,
            yRadius: 3
        )
        NSColor.white.withAlphaComponent(0.055).setFill()
        slotPath.fill()

        let knobRect = rect(for: .knob).insetBy(dx: 3.5, dy: 3)
        guard !knobRect.isEmpty else { return }
        let knobPath = NSBezierPath(
            roundedRect: knobRect,
            xRadius: min(4, knobRect.width / 2),
            yRadius: min(4, knobRect.height / 2)
        )
        NSGradient(colors: [
            NSColor(srgbRed: 0.16, green: 0.82, blue: 0.9, alpha: 0.9),
            NSColor(srgbRed: 0.28, green: 0.45, blue: 0.95, alpha: 0.92)
        ])?.draw(in: knobPath, angle: 90)
    }
}
