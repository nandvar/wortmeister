import AppKit

final class HotkeyService {
    private var timer: Timer?
    private var lastChangeCount: Int
    private var lastCopyTime: Date?
    private var paused = false
    var onHotkeyPressed: (() -> Void)?

    init() {
        self.lastChangeCount = NSPasteboard.general.changeCount
    }

    func register() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { [weak self] _ in
            self?.checkPasteboard()
        }
    }

    func unregister() {
        timer?.invalidate()
        timer = nil
    }

    func pause(for duration: TimeInterval = 1.0) {
        paused = true
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            self?.paused = false
            self?.lastChangeCount = NSPasteboard.general.changeCount
            self?.lastCopyTime = nil
        }
    }

    private func checkPasteboard() {
        guard !paused else { return }
        let current = NSPasteboard.general.changeCount
        guard current != lastChangeCount else { return }
        lastChangeCount = current

        let now = Date()
        if let last = lastCopyTime, now.timeIntervalSince(last) < Constants.doubleTapInterval {
            lastCopyTime = nil
            onHotkeyPressed?()
        } else {
            lastCopyTime = now
        }
    }

    deinit {
        unregister()
    }
}
