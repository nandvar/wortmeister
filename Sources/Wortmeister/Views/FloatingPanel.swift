import AppKit
import SwiftUI

final class FloatingPanel: NSPanel {
    var onDismiss: (() -> Void)?
    var onKeyPress: ((String) -> Void)?

    private var clickMonitor: Any?
    private var localKeyMonitor: Any?
    private var globalKeyMonitor: Any?

    init(contentView: NSView) {
        super.init(
            contentRect: .zero,
            styleMask: [.nonactivatingPanel, .fullSizeContentView, .borderless],
            backing: .buffered,
            defer: false
        )
        self.contentView = contentView
        isFloatingPanel = true
        level = .popUpMenu
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { true }

    func showCentered() {
        guard let screen = NSScreen.main else { return }
        let visibleFrame = screen.visibleFrame
        let panelSize = frame.size
        let origin = NSPoint(
            x: visibleFrame.midX - panelSize.width / 2,
            y: visibleFrame.minY + visibleFrame.height * 0.7 - panelSize.height / 2
        )
        setFrameOrigin(origin)
        makeKeyAndOrderFront(nil)
        orderFrontRegardless()
        startMonitors()
    }

    func recenter() {
        guard let screen = NSScreen.main else { return }
        let visibleFrame = screen.visibleFrame
        let panelSize = frame.size
        let origin = NSPoint(
            x: visibleFrame.midX - panelSize.width / 2,
            y: visibleFrame.minY + visibleFrame.height * 0.7 - panelSize.height / 2
        )
        setFrameOrigin(origin)
    }

    func dismiss() {
        stopMonitors()
        orderOut(nil)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            onDismiss?()
            return
        }
        if let chars = event.charactersIgnoringModifiers {
            onKeyPress?(chars)
            return
        }
        super.keyDown(with: event)
    }

    private func startMonitors() {
        stopMonitors()

        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self, self.isVisible else { return }
            let screenPoint = NSEvent.mouseLocation
            if !self.frame.contains(screenPoint) {
                DispatchQueue.main.async { self.onDismiss?() }
            }
        }

        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 {
                DispatchQueue.main.async { self?.onDismiss?() }
                return nil
            }
            return event
        }

        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 {
                DispatchQueue.main.async { self?.onDismiss?() }
            }
        }
    }

    private func stopMonitors() {
        if let m = clickMonitor { NSEvent.removeMonitor(m); clickMonitor = nil }
        if let m = localKeyMonitor { NSEvent.removeMonitor(m); localKeyMonitor = nil }
        if let m = globalKeyMonitor { NSEvent.removeMonitor(m); globalKeyMonitor = nil }
    }

    deinit {
        stopMonitors()
    }
}
