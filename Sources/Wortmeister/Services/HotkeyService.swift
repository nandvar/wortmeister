import AppKit

final class HotkeyService {
    private var timer: Timer?
    private var lastChangeCount: Int
    private var copyTimestamps: [Date] = []
    private var paused = false

    var onDoubleCopy: (() -> Void)?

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
        copyTimestamps.removeAll()
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            self?.paused = false
            self?.lastChangeCount = NSPasteboard.general.changeCount
            self?.copyTimestamps.removeAll()
        }
    }

    private func checkPasteboard() {
        guard !paused else { return }
        let current = NSPasteboard.general.changeCount
        guard current != lastChangeCount else { return }
        lastChangeCount = current

        let now = Date()
        copyTimestamps.removeAll { now.timeIntervalSince($0) > Constants.doubleTapInterval }
        copyTimestamps.append(now)

        if copyTimestamps.count >= 2 {
            copyTimestamps.removeAll()
            onDoubleCopy?()
        }
    }

    deinit {
        unregister()
    }
}
