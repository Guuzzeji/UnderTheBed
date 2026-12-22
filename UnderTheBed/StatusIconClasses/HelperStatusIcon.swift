/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults

private struct StatusIconLength {
    static var show: CGFloat {
        Defaults[.buttonPadding]
    }
    static let hide: CGFloat = 10_000
}

class HelperstatusIcon {
    var type: StatusIconType

    let statusIcon: NSStatusItem = NSStatusBar.system.statusItem(withLength: StatusIconLength.show)

    init() {
        type = .normal
        statusIcon.length = StatusIconLength.show
        statusIcon.highlightMode = false

        guard let statusIconButton = statusIcon.button else {
            fatalError("helper status item button failed")
        }

        statusIconButton.target = self
        statusIconButton.action = #selector(statusIconClicked(_:))
        setIcon()
        statusIconButton.sendAction(on: [.leftMouseDown, .rightMouseDown])
    }

    deinit {
        print("status item has been deallocated")
    }

    /// On macOS 27+ the length trick no longer hides anything, so only the state changes
    /// and `BedIcons` hides apps through `NativeHiding`.
    private(set) var isShown = true

    func show() {
        isShown = true
        if !NativeHiding.isNeeded {
            statusIcon.length = StatusIconLength.show
        }
    }

    func hide() {
        isShown = false
        if !NativeHiding.isNeeded {
            statusIcon.length = StatusIconLength.hide
        }
    }

    func toggle() {
        if isShown {
            hide()
        } else {
            show()
        }
    }

    func setIcon() {
        guard let statusIconButton = statusIcon.button else {
            fatalError("helper status item button failed")
        }
        statusIconButton.image = Icons().helperstatusIcon
    }

    func setSize() {
        if isShown || NativeHiding.isNeeded {
            statusIcon.length = StatusIconLength.show
        }
        // Re-render the symbol at the new point size; resizing the image would squash the wide bed.
        setIcon()
    }

    func showRemoveIcons() {}

    @objc
    func statusIconClicked(_ sender: AnyObject?) {}

    var xPositionOnScreen: CGFloat {
        guard let bedIconFrame = statusIcon.button?.window?.frame else {
            return 0
        }
        let bedIconXPosition = bedIconFrame.origin.x
        return bedIconXPosition
    }
}
