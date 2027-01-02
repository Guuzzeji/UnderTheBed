/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults

/// The bed icon's menu. It lists the hidden apps; picking one shows only that app's
/// icon and opens its menu, so the bar never fills up with every hidden icon at once.
final class AppMenu: NSObject, NSMenuDelegate {
    private static let shared = AppMenu()
    private static var watcher: Timer?
    private static var askedForAccessibility = false

    /// Gives the status item a menu, so macOS opens and places it like any native menu bar menu.
    static func attach(to statusItem: NSStatusItem) {
        let menu = NSMenu()
        menu.delegate = shared
        statusItem.menu = menu
    }

    /// Rebuilt on every open, since running and hidden apps change.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let hidden = Defaults[.hiddenApps]
        for bundle in hidden {
            let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first
            let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle)
            let name = running?.localizedName ?? url?.deletingPathExtension().lastPathComponent ?? bundle
            let item = menu.addItem(withTitle: name, action: #selector(openApp(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = bundle
            // A hidden app that is not running shows dimmed, but stays enabled so picking it launches it.
            if running == nil {
                item.attributedTitle = NSAttributedString(
                    string: name, attributes: [.foregroundColor: NSColor.secondaryLabelColor])
            }
            let icon = (running?.icon?.copy() as? NSImage)
                ?? url.map { NSWorkspace.shared.icon(forFile: $0.path) }
                ?? NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil)
            icon?.size = NSSize(width: 16, height: 16)
            item.image = icon
        }
        if menu.items.isEmpty {
            menu.addItem(withTitle: "No Hidden Apps", action: nil, keyEquivalent: "").isEnabled = false
        }
        menu.addItem(.separator())

        let add = NSMenu()
        for (bundle, name) in NativeHiding.candidates(hidden: Set(hidden)) where !hidden.contains(bundle) {
            let item = add.addItem(withTitle: name, action: #selector(addApp(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = bundle
        }
        menu.addItem(withTitle: "Add App", action: nil, keyEquivalent: "").submenu = add

        menu.addItem(withTitle: NativeHiding.isHiding ? "Show All Icons" : "Hide Icons",
                     action: #selector(toggleAll), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",").target = self
    }

    @objc private func openApp(_ sender: NSMenuItem) {
        guard let bundle = sender.representedObject as? String else { return }
        Self.open(bundle)
    }

    /// Opens a hidden app's menu, or launches the app when it is off.
    static func open(_ bundle: String) {
        // Not running now: launch it instead of pressing an icon that is not in the bar yet.
        if NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first == nil {
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle) else { return }
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration(),
                                               completionHandler: nil)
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

    @objc private func addApp(_ sender: NSMenuItem) {
        guard let bundle = sender.representedObject as? String else { return }
        Defaults[.hiddenApps] = Set(Defaults[.hiddenApps]).union([bundle]).sorted()
        NativeHiding.reapply()
    }

    @objc private func toggleAll() {
        BedIcons.shared.toggle()
    }

    @objc private func openSettings() {
        SettingsWindow.show(.apps)
    }

    /// Opens the app's menu bar menu by pressing its icon. Needs Accessibility; without it, the icon
    /// is only shown and the user clicks it.
    // ponytail: presses the app's first menu bar item; apps with several items get the first.
    private static func press(_ bundle: String) {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): !askedForAccessibility] as CFDictionary
        askedForAccessibility = true
        guard AXIsProcessTrustedWithOptions(options) else { return }
        // The icon can belong to an app inside this one's bundle (Docker).
        let running = NSWorkspace.shared.runningApplications
        let bundles = CandidateFilter.withNestedApps([bundle], running: running.compactMap { app in
            app.bundleIdentifier.map { (bundle: $0, path: app.bundleURL?.path ?? "") }
        })
        let item = running.lazy.filter { bundles.contains($0.bundleIdentifier ?? "") }
            .compactMap { firstMenuBarItem(of: $0.processIdentifier) }.first
        if let item {
            AXUIElementPerformAction(item, kAXPressAction as CFString)
        }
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
            if BedIcons.shared.isUserInteractingWithStatusBar() {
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
