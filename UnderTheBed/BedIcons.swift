/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults

/// The bed status item, and whether menu bar icons are shown. `NativeHiding` does the hiding.
final class BedIcons {
    static let shared = BedIcons()
    private let statusItem = NSStatusBar.system.statusItem(withLength: Defaults[.buttonPadding])
    private var hideTimer: Timer?
    private var interactionTimer: Timer?

    private init() {
        setIcon()
        AppMenu.attach(to: statusItem)

        // Settings write Defaults directly; the side effects live here.
        Defaults.observe(keys: .iconSize, .buttonPadding, options: []) { [unowned self] in
            setIcon()
        }
        .tieToLifetime(of: self)
        Defaults.observe(keys: .hideAfterDelayEnabled, .hideAfterDelay, options: []) { [unowned self] in
            resetTimer()
        }
        .tieToLifetime(of: self)
        // "Hide the bed icon too" needs a shortcut to bring icons back, so show everything when either changes.
        Defaults.observe(keys: .noIconMode, .isShortcutSet, options: []) { [unowned self] in
            show()
        }
        .tieToLifetime(of: self)
    }

    func hide() {
        hideTimer?.invalidate()
        interactionTimer?.invalidate()
        NativeHiding.apply(hidden: true, keepSelf: !(Defaults[.noIconMode] && Defaults[.isShortcutSet]))
    }

    func show() {
        resetTimer()
        interactionTimer?.invalidate()
        if Defaults[.hideAfterDelayEnabled] {
            interactionTimer = .scheduledTimer(withTimeInterval: 0.5, repeats: true) { [unowned self] _ in
                if isUserInteractingWithStatusBar() {
                    resetTimer()
                }
            }
        }
        NativeHiding.apply(hidden: false, keepSelf: true)
    }

    func toggle() {
        if NativeHiding.isHiding {
            show()
        } else {
            hide()
        }
    }

    /// Restarts the auto-hide countdown, or stops it when auto-hide is off.
    func resetTimer() {
        hideTimer?.invalidate()
        guard Defaults[.hideAfterDelayEnabled] else { return }
        hideTimer = .scheduledTimer(withTimeInterval: Defaults[.hideAfterDelay], repeats: false) { [unowned self] _ in
            // Don't hide while the user is in a menu bar menu.
            if isUserInteractingWithStatusBar() {
                resetTimer()
            } else {
                hide()
            }
        }
    }

    private func setIcon() {
        statusItem.length = Defaults[.buttonPadding]
        // Rendered at the point size; resizing the image would squash the wide bed.
        let image = NSImage(systemSymbolName: "bed.double.fill", accessibilityDescription: "UnderTheBed")?
            .withSymbolConfiguration(.init(pointSize: CGFloat(Defaults[.iconSize]), weight: .regular))
        image?.isTemplate = true
        statusItem.button?.image = image
    }

    /// Whether a menu hangs from a menu bar: an on-screen pop-up menu window whose top edge sits within
    /// the menu bar's height of a screen's top. Menu bars are 24–37 pt, so no fixed height is assumed.
    func isUserInteractingWithStatusBar() -> Bool {
        guard let windowInfoList = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]],
              let primaryHeight = NSScreen.screens.first?.frame.maxY else {
            return false
        }
        // CG window coordinates are flipped: y = 0 at the top of the primary screen.
        let screenTops = NSScreen.screens.map { primaryHeight - $0.frame.maxY }

        return windowInfoList.contains { windowInfo in
            guard windowInfo[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.popUpMenuWindow)),
                  // The settings window near the menu bar must not stop auto-hide
                  windowInfo[kCGWindowOwnerPID as String] as? pid_t != getpid(),
                  let bounds = windowInfo[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds as CFDictionary) else {
                return false
            }
            return screenTops.contains { abs(frame.minY - $0) <= 50 }
        }
    }
}
