import AppKit
import SwiftUI
import Combine

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    private var statusItem: NSStatusItem!
    private var hotkeyService: HotkeyService!
    private var panel: FloatingPanel?
    private var sizeObserver: AnyCancellable?

    let processManager = OllamaProcessManager()
    let setupManager: ModelSetupManager
    let viewModel: TranslatorViewModel

    override init() {
        let host = Constants.ollamaHost
        self.setupManager = ModelSetupManager(host: host)
        self.viewModel = TranslatorViewModel(host: host)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "textformat.abc", accessibilityDescription: "Wortmeister")
        }
        buildMenu()

        viewModel.onCopied = { [weak self] in
            self?.hotkeyService.pause()
        }

        hotkeyService = HotkeyService()
        hotkeyService.onHotkeyPressed = { [weak self] in
            Task { @MainActor in
                self?.handleHotkey()
            }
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
            buildMenu()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        processManager.stopServer()
    }

    private func buildMenu() {
        let menu = NSMenu()

        let statusTitle: String
        switch processManager.state {
        case .running:
            statusTitle = setupManager.state == .ready ? "Ready" : "Setting up..."
        case .starting:
            statusTitle = "Starting..."
        case .failed(let msg):
            statusTitle = "Error: \(msg.prefix(40))"
        case .notStarted:
            statusTitle = "Not running"
        }

        let statusItem = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
        statusItem.isEnabled = false
        menu.addItem(statusItem)
        menu.addItem(.separator())

        let styleMenu = NSMenu()
        for style in WritingStyle.allCases {
            let item = NSMenuItem(title: style.displayName, action: #selector(changeStyle(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = style.rawValue
            if style == viewModel.writingStyle {
                item.state = .on
            }
            styleMenu.addItem(item)
        }
        let styleItem = NSMenuItem(title: "Writing Style", action: nil, keyEquivalent: "")
        styleItem.submenu = styleMenu
        menu.addItem(styleItem)

        menu.addItem(.separator())

        let shortcuts = NSMenuItem(title: "Shortcuts", action: nil, keyEquivalent: "")
        shortcuts.isEnabled = false
        menu.addItem(shortcuts)

        for (key, desc) in [
            ("\u{2318}C \u{2318}C", "Translate / Rewrite"),
            ("\u{2318}V", "Paste result"),
            ("Esc", "Dismiss")
        ] {
            let item = NSMenuItem(title: "  \(key)  \(desc)", action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Wortmeister", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        self.statusItem.menu = menu
    }

    @objc private func changeStyle(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let style = WritingStyle(rawValue: rawValue) else { return }
        viewModel.writingStyle = style
        buildMenu()
    }

    private func handleHotkey() {
        guard setupManager.state == .ready else { return }

        if viewModel.isVisible {
            dismissPanel()
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            self?.viewModel.submitFromClipboard()
            self?.showPanel()
        }
    }

    private func showPanel() {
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
