import AppKit
import SwiftUI
import Combine

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    private var statusItem: NSStatusItem!
    private var hotkeyService: HotkeyService!
    private var panel: FloatingPanel?
    private var menuPanel: NSPanel?
    private var menuClickMonitor: Any?
    private var sizeObserver: AnyCancellable?
    private var scoreObserver: AnyCancellable?

    let processManager = OllamaProcessManager()
    let setupManager: ModelSetupManager
    let gameStateManager = GameStateManager()
    let viewModel: TranslatorViewModel

    override init() {
        let host = Constants.ollamaHost
        self.setupManager = ModelSetupManager(host: host)
        self.viewModel = TranslatorViewModel(gameStateManager: gameStateManager)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateStatusBar()

        if let button = statusItem.button {
            button.action = #selector(statusBarClicked)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        scoreObserver = gameStateManager.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.updateStatusBar() }
        }

        viewModel.onCopied = { [weak self] in
            self?.hotkeyService.pause()
        }

        hotkeyService = HotkeyService()
        hotkeyService.onDoubleCopy = { [weak self] in
            Task { @MainActor in self?.handleDoubleCopy() }
        }
        hotkeyService.register()

        Task {
            await processManager.startServer()
            if processManager.state == .running {
                await setupManager.checkModelAvailability()
                if setupManager.state == .needsDownload {
                    await setupManager.pullModel()
                }
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        processManager.stopServer()
    }

    private func updateStatusBar() {
        guard let button = statusItem?.button else { return }
        button.image = makeStatusBarIcon()
        button.title = ""
        button.imagePosition = .imageOnly
    }

    private func makeStatusBarIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let bgRect = NSRect(x: 1, y: 1, width: 16, height: 16)
            let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: 3, yRadius: 3)
            NSColor(red: 0.08, green: 0.08, blue: 0.12, alpha: 1.0).setFill()
            bgPath.fill()
            NSColor(red: 0.35, green: 0.15, blue: 0.55, alpha: 1.0).setStroke()
            bgPath.lineWidth = 1
            bgPath.stroke()

            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .bold),
                .foregroundColor: NSColor(red: 1.0, green: 0.25, blue: 0.5, alpha: 1.0)
            ]
            let str = NSAttributedString(string: "W", attributes: attrs)
            let strSize = str.size()
            let strOrigin = NSPoint(
                x: bgRect.midX - strSize.width / 2,
                y: bgRect.midY - strSize.height / 2
            )
            str.draw(at: strOrigin)
            return true
        }
        image.isTemplate = false
        return image
    }

    @objc private func statusBarClicked() {
        if menuPanel != nil {
            dismissMenuPanel()
        } else {
            showMenuPanel()
        }
    }

    private func showMenuPanel() {
        dismissMenuPanel()

        let menuView = RetroMenuView(
            processState: processStateString(),
            score: gameStateManager.state.score,
            vocabCount: gameStateManager.state.vocabulary.count,
            difficulty: gameStateManager.state.difficulty,
            writingStyle: viewModel.writingStyle,
            totalRewrites: gameStateManager.state.totalRewrites,
            totalTranslations: gameStateManager.state.totalTranslations,
            totalReads: gameStateManager.state.totalReads,
            onStyleChange: { [weak self] style in
                self?.viewModel.writingStyle = style
                self?.refreshMenuPanel()
            },
            onDifficultyChange: { [weak self] diff in
                self?.gameStateManager.state.difficulty = diff
                self?.gameStateManager.save()
                self?.refreshMenuPanel()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )

        let hostingView = NSHostingView(rootView: menuView)
        let size = hostingView.fittingSize
        hostingView.frame = NSRect(origin: .zero, size: size)

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.nonactivatingPanel, .fullSizeContentView, .borderless],
            backing: .buffered,
            defer: false
        )
        panel.contentView = hostingView
        panel.isFloatingPanel = true
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false

        if let buttonFrame = statusItem.button?.window?.frame {
            let origin = NSPoint(
                x: buttonFrame.midX - size.width / 2,
                y: buttonFrame.minY - size.height - 4
            )
            panel.setFrameOrigin(origin)
        }

        panel.makeKeyAndOrderFront(nil)
        self.menuPanel = panel

        menuClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self, let mp = self.menuPanel else { return }
            let screenPoint = NSEvent.mouseLocation
            if !mp.frame.contains(screenPoint) {
                DispatchQueue.main.async { self.dismissMenuPanel() }
            }
        }
    }

    private func refreshMenuPanel() {
        guard menuPanel != nil else { return }
        showMenuPanel()
    }

    private func dismissMenuPanel() {
        if let m = menuClickMonitor { NSEvent.removeMonitor(m); menuClickMonitor = nil }
        menuPanel?.orderOut(nil)
        menuPanel = nil
    }

    private func processStateString() -> String {
        switch processManager.state {
        case .running:
            return setupManager.state == .ready ? "Ready" : "Setting up..."
        case .starting:
            return "Starting..."
        case .failed(let msg):
            return "Error: \(String(msg.prefix(40)))"
        case .notStarted:
            return "Not running"
        }
    }

    private func handleDoubleCopy() {
        guard setupManager.state == .ready else { return }
        if viewModel.isVisible {
            dismissPanel()
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            self?.viewModel.showModeSelection()
            self?.showPanel()
        }
    }

    private func showPanel() {
        dismissMenuPanel()

        if let existing = panel {
            existing.showCentered()
            return
        }

        let hostingView = NSHostingView(
            rootView: TranslatorView(viewModel: viewModel)
        )

        let initial = hostingView.fittingSize
        hostingView.frame = NSRect(origin: .zero, size: initial)

        let newPanel = FloatingPanel(contentView: hostingView)
        newPanel.setContentSize(initial)

        newPanel.onDismiss = { [weak self] in
            self?.dismissPanel()
        }

        newPanel.onKeyPress = { [weak self] key in
            guard let self, self.viewModel.mode == nil else { return }
            switch key.lowercased() {
            case "c":
                self.viewModel.selectWriteAndScore()
            case "x":
                self.viewModel.selectReadAndTranslate()
            default:
                break
            }
        }

        sizeObserver = viewModel.objectWillChange.sink { [weak hostingView, weak newPanel] _ in
            DispatchQueue.main.async {
                guard let hv = hostingView, let p = newPanel else { return }
                let fitted = hv.fittingSize
                let size = NSSize(
                    width: max(fitted.width, 560),
                    height: fitted.height
                )
                if abs(p.frame.size.width - size.width) > 1 || abs(p.frame.size.height - size.height) > 1 {
                    p.setContentSize(size)
                    p.recenter()
                }
            }
        }

        self.panel = newPanel
        newPanel.showCentered()
    }

    private func dismissPanel() {
        sizeObserver?.cancel()
        sizeObserver = nil
        viewModel.dismiss()
        panel?.dismiss()
        panel = nil
    }
}
