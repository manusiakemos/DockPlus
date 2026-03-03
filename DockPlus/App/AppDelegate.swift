import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private var panelController: DockPanelController?
    private var autoHideController: AutoHideController?
    private let viewModel = DockViewModel()
    private let preferencesManager = PreferencesManager()
    private let screenManager = ScreenManager()
    private var preferencesWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        panelController = DockPanelController(
            viewModel: viewModel,
            screenManager: screenManager,
            preferencesManager: preferencesManager
        )
        panelController?.showDock()

        autoHideController = AutoHideController(
            panelController: panelController!,
            preferencesManager: preferencesManager
        )
        autoHideController?.updateState()

        // Auto-switch to secondary screen when connected, fallback to primary when disconnected
        screenManager.onScreensChanged = { [weak self] in
            guard let self else { return }
            let currentTarget = self.preferencesManager.targetScreenID
            let screenStillExists = self.screenManager.screen(for: currentTarget) != nil

            if !screenStillExists {
                // Target screen disconnected - prefer secondary, fallback to primary
                let newTarget = self.screenManager.secondaryScreen?.displayID ?? CGMainDisplayID()
                self.preferencesManager.setTargetScreen(newTarget)
                self.panelController?.repositionPanel()
            } else if currentTarget == CGMainDisplayID(), let secondary = self.screenManager.secondaryScreen {
                // Was on primary but secondary just connected - move to secondary
                self.preferencesManager.setTargetScreen(secondary.displayID)
                self.panelController?.repositionPanel()
            }
        }

        statusBarController = StatusBarController(
            onPreferences: { [weak self] in self?.showPreferences() }
        )
    }

    private func showPreferences() {
        if let window = preferencesWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate()
            return
        }

        let view = PreferencesView(
            preferencesManager: preferencesManager,
            screenManager: screenManager,
            onScreenChanged: { [weak self] in
                self?.panelController?.repositionPanel()
            },
            onAutoHideChanged: { [weak self] in
                self?.autoHideController?.updateState()
            },
            onIconSizeChanged: { [weak self] in
                self?.panelController?.repositionPanel()
            },
            onPositionChanged: { [weak self] in
                self?.panelController?.repositionPanel()
                self?.autoHideController?.updateState()
            }
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 220),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "DockPlus Preferences"
        window.contentView = NSHostingView(rootView: view)
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        preferencesWindow = window
    }
}
