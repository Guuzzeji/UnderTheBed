/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults
import SwiftUI

/// Bean's window. It is off screen until the mouse rests at top center, so it never blocks a click before that.
final class BeanNotch {
    static let shared = BeanNotch()
    private static let dwell = 0.15
    private static let closeDelay = 0.3

    private let model = BeanModel()
    private lazy var panel = makePanel()
    private var monitors: [Any?] = []
    private var dwellTimer: Timer?
    private var leaveTimer: Timer?
    private var runningObserver: NSKeyValueObservation?

    private init() {}

    /// Watches the mouse. Mouse-move monitors need no permission.
    func start() {
        guard monitors.isEmpty else { return }
        monitors = [
            NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [unowned self] _ in mouseMoved() },
            NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [unowned self] event in
                mouseMoved()
                return event
            }
        ]
        runningObserver = NSWorkspace.shared.observe(\.runningApplications) { [weak self] _, _ in
            DispatchQueue.main.async {
                guard let self, self.model.isOpen else { return }
                self.refresh()
            }
        }
    }

    private func mouseMoved() {
        guard !model.isOpen else { return }
        guard Self.screenUnderMouse() != nil else {
            dwellTimer?.invalidate()
            dwellTimer = nil
            return
        }
        guard dwellTimer == nil else { return }
        dwellTimer = .scheduledTimer(withTimeInterval: Self.dwell, repeats: false) { [unowned self] _ in
            dwellTimer = nil
            if let screen = Self.screenUnderMouse() {
                open(on: screen)
            }
        }
    }

    /// The screen whose notch the mouse is in.
    private static func screenUnderMouse() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        // A mouse pushed against the top edge sits exactly on maxY, which CGRect.contains leaves out.
        return NSScreen.screens.first { NotchFrame.frame(of: $0).insetBy(dx: 0, dy: -1).contains(mouse) }
    }

    /// The keyboard shortcut: calls Bean on the screen with the pointer, or sends him back.
    func toggle() {
        if model.isOpen {
            close()
        } else if let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? .main {
            open(on: screen, calledByShortcut: true)
        }
    }

    private func open(on screen: NSScreen, calledByShortcut: Bool = false) {
        let notch = NotchFrame.frame(of: screen)
        model.notchSize = notch.size
        model.hasNotch = screen.auxiliaryTopLeftArea != nil
        model.isVisible = true
        refresh()
        let size = CGSize(width: BeanView.width + 40, height: notch.height + 420)
        panel.setFrame(CGRect(x: notch.midX - size.width / 2, y: screen.frame.maxY - size.height,
                              width: size.width, height: size.height), display: true)
        panel.orderFrontRegardless()
        // Next turn, so the notch is on screen before it grows.
        DispatchQueue.main.async { [self] in
            model.isOpen = true
            followPointer(calledByShortcut: calledByShortcut)
        }
    }

    func close() {
        leaveTimer?.invalidate()
        model.isOpen = false
        model.stuck = nil
        model.pointed = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [self] in
            if !model.isOpen {
                panel.orderOut(nil)
                model.isVisible = false
            }
        }
    }

    /// Polls only while open: a mouse that leaves quickly may never send this window an exit event.
    private func followPointer(calledByShortcut: Bool) {
        let step = 1.0 / 30
        // Called by shortcut, he waits for the pointer a while instead of leaving at once.
        var patience = calledByShortcut ? 6.0 : Self.closeDelay
        var outside = 0.0
        leaveTimer?.invalidate()
        leaveTimer = .scheduledTimer(withTimeInterval: step, repeats: true) { [unowned self] _ in
            let mouse = NSEvent.mouseLocation
            let point = CGPoint(x: mouse.x - panel.frame.minX, y: panel.frame.maxY - mouse.y)
            let pointed = model.apps.map(\.id).first { model.targets[$0]?.contains(point) == true }
                ?? (model.targets[BeanModel.bean]?.contains(point) == true ? BeanModel.bean : nil)
            if model.pointed != pointed {
                model.pointed = pointed
            }
            if contentFrame.contains(mouse) {
                outside = 0
                patience = Self.closeDelay
            } else {
                outside += step
            }
            if outside >= patience {
                close()
            }
        }
    }

    /// The visible part of the window; the rest is transparent.
    private var contentFrame: CGRect {
        CGRect(x: panel.frame.midX - BeanView.width / 2, y: panel.frame.maxY - model.height,
               width: BeanView.width, height: model.height + 1).insetBy(dx: -8, dy: -8)
    }

    private func refresh() {
        model.isHiding = NativeHiding.isHiding
        model.macOSHides = Defaults[.macOSHidesIcons]
        model.apps = BeanApp.hidden()
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .init(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let actions = BeanActions(
            open: { [unowned self] app in
                // An app that is off takes a moment to start; stay open so its icon can be seen turning on.
                if app.isRunning {
                    close()
                }
                AppActions.open(app.id)
            },
            restart: { [unowned self] app in restart(app, force: false) },
            forceRestart: { [unowned self] app in restart(app, force: true) },
            toggleIcons: { [unowned self] in
                HiddenIcons.shared.toggle()
                refresh()
            },
            settings: { [unowned self] in
                close()
                SettingsWindow.show(.apps)
            })
        panel.contentView = ClickThroughHostingView(rootView: BeanView(model: model, actions: actions))
        return panel
    }

    /// Asks the app to quit and starts it again once it has. An app that stays open gets a Force Quit button.
    private func restart(_ app: BeanApp, force: Bool) {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: app.id)
        guard let url = running.first?.bundleURL, !model.restarting.contains(app.id) else { return }
        model.stuck = nil
        model.restarting.insert(app.id)
        running.forEach { _ = force ? $0.forceTerminate() : $0.terminate() }
        var ticks = 0
        Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [unowned self] timer in
            ticks += 1
            let isGone = running.allSatisfy(\.isTerminated)
            guard isGone || ticks >= 40 else { return }
            timer.invalidate()
            guard isGone else {
                model.restarting.remove(app.id)
                model.stuck = app.id
                return
            }
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = false
            NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
                if let error {
                    NSLog("BeanNotch: restarting \(app.id) failed: \(error)")
                }
                DispatchQueue.main.async {
                    self.model.restarting.remove(app.id)
                    self.refresh()
                }
            }
        }
    }
}

/// Takes the first click, since the panel is never the key window.
private final class ClickThroughHostingView: NSHostingView<BeanView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
