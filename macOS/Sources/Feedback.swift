import AppKit

/// Brief feedback without bringing the companion forward or taking keyboard
/// focus away from the editor. Never includes the user's draft.
@MainActor final class RewriteFeedback {
    private var panel: NSPanel?
    private let label = NSTextField(labelWithString: "")
    private var hide: DispatchWorkItem?

    func show(_ message: String, busy: Bool) {
        hide?.cancel()
        let pending = DispatchWorkItem { [weak self] in self?.panel?.orderOut(nil) }
        hide = pending
        if !busy && (message.hasPrefix("Send pressed") || message.hasPrefix("Preview only")) {
            panel?.orderOut(nil)
            return
        }
        guard busy || panel?.isVisible == true else { return }
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main else { return }
        if panel == nil {
            let window = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = true
            window.hidesOnDeactivate = false
            window.ignoresMouseEvents = true
            window.level = .floating
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient]
            let view = NSView()
            view.wantsLayer = true
            view.layer?.cornerRadius = 14
            view.layer?.backgroundColor = NSColor(white: 0.09, alpha: 0.94).cgColor
            label.font = .systemFont(ofSize: 13, weight: .semibold)
            label.textColor = .white
            view.addSubview(label)
            window.contentView = view
            panel = window
        }
        label.stringValue = message
        label.sizeToFit()
        label.setFrameOrigin(NSPoint(x: 15, y: 10))
        let width = label.frame.width + 30
        let frame = screen.visibleFrame
        panel?.setFrame(NSRect(x: frame.midX - width / 2, y: frame.maxY - 62,
                               width: width, height: label.frame.height + 20), display: true)
        panel?.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + (busy ? 14 : 3), execute: pending)
    }
}
