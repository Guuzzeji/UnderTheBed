/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults

/// What picking a hidden app does: start it when it is off, open its menu when it is on.
enum AppActions {
    private static var watcher: Timer?
    private static var askedForAccessibility = false

    static func open(_ bundle: String) {
        // Not running now: launch it instead of pressing an icon that is not in the bar yet.
        if NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first == nil {
            launch(bundle)
            return
        }
        if Defaults[.macOSHidesIcons] {
            // An icon that is off in System Settings has no menu to press, so the app itself opens.
            if !AXIsProcessTrusted() || !pressIcon(of: bundle) {
                launch(bundle)
            }
            return
        }
        guard NativeHiding.isHiding else {
            press(bundle)
            return
        }
        NativeHiding.revealed = bundle
        NativeHiding.reapply {
            // ponytail: fixed 0.2 s for the icon to lay out; poll for the AX item if it flakes.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                press(bundle)
                hideWhenDone()
            }
        }
    }

    /// Opens the app's menu bar menu by pressing its icon. Needs Accessibility; without it, the icon
    /// is only shown and the user clicks it.
    // ponytail: presses the app's first menu bar item; apps with several items get the first.
    private static func press(_ bundle: String) {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): !askedForAccessibility] as CFDictionary
        askedForAccessibility = true
        guard AXIsProcessTrustedWithOptions(options) else { return }
        _ = pressIcon(of: bundle)
    }

    private static func launch(_ bundle: String) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration(),
                                           completionHandler: nil)
    }

    /// False when the app has no icon in the menu bar.
    private static func pressIcon(of bundle: String) -> Bool {
        // The icon can belong to an app inside this one's bundle (Docker).
        let running = NSWorkspace.shared.runningApplications
        let bundles = CandidateFilter.withNestedApps([bundle], running: running.compactMap { app in
            app.bundleIdentifier.map { (bundle: $0, path: app.bundleURL?.path ?? "") }
        })
        let item = running.lazy.filter { bundles.contains($0.bundleIdentifier ?? "") }
            .compactMap { firstMenuBarItem(of: $0.processIdentifier) }.first
        guard let item else { return false }
        return AXUIElementPerformAction(item, kAXPressAction as CFString) == .success
    }

    private static func firstMenuBarItem(of pid: pid_t) -> AXUIElement? {
        var bar: CFTypeRef?
        var items: CFTypeRef?
        guard AXUIElementCopyAttributeValue(AXUIElementCreateApplication(pid), "AXExtrasMenuBar" as CFString, &bar) == .success,
              let bar, CFGetTypeID(bar) == AXUIElementGetTypeID(),
              // swiftlint:disable:next force_cast
              AXUIElementCopyAttributeValue(bar as! AXUIElement, kAXChildrenAttribute as CFString, &items) == .success else {
            return nil
        }
        return (items as? [AXUIElement])?.first
    }

    /// Hides the revealed app again once its menu closes, or after 10 s if no menu opened.
    // ponytail: popovers are not pop-up menu windows, so a popover app hides after 10 s even if still open.
    private static func hideWhenDone() {
        watcher?.invalidate()
        var sawMenu = false
        var ticks = 0
        watcher = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { timer in
            ticks += 1
            if HiddenIcons.shared.isUserInteractingWithStatusBar() {
                sawMenu = true
                return
            }
            guard sawMenu || ticks >= 20 else { return }
            timer.invalidate()
            NativeHiding.revealed = nil
            NativeHiding.reapply()
        }
    }
}

extension BeanApp {
    /// The apps on Bean's box. Apple's background helpers stay hidden but are left out: they have no menu to open.
    static func hidden() -> [BeanApp] {
        Defaults[.hiddenApps].compactMap { bundle in
            let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first
            let url = running?.bundleURL ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle)
            // An uninstalled app can't be opened or started.
            guard let url, !CandidateFilter.isSystemPath(url.path) else { return nil }
            return BeanApp(id: bundle, name: running?.localizedName ?? url.deletingPathExtension().lastPathComponent,
                           icon: NSWorkspace.shared.icon(forFile: url.path), isRunning: running != nil)
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
