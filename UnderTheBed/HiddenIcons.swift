/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults

/// Whether the hidden apps' icons are shown, and when they go away again. `NativeHiding` does the hiding.
final class HiddenIcons {
    static let shared = HiddenIcons()
    private var hideTimer: Timer?
    private var interactionTimer: Timer?

    private init() {
        // Settings write Defaults directly; the side effects live here.
        Defaults.observe(keys: .hideAfterDelayEnabled, .hideAfterDelay, options: []) { [unowned self] in
            resetTimer()
        }
        .tieToLifetime(of: self)
        Defaults.observe(keys: .macOSHidesIcons, .hiddenApps, options: []) {
            NativeHiding.reapply()
        }
        .tieToLifetime(of: self)
    }

    func hide() {
        hideTimer?.invalidate()
        interactionTimer?.invalidate()
        NativeHiding.apply(hidden: true)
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
        NativeHiding.apply(hidden: false)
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
