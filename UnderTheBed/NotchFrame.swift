/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa

/// Where Bean's notch sits: over the real one, or a drawn bump on screens without one.
enum NotchFrame {
    static let drawnWidth: CGFloat = 190

    /// `left` and `right` are the menu bar areas beside a real notch, nil on screens without one.
    static func frame(screen: CGRect, menuBarHeight: CGFloat, left: CGRect?, right: CGRect?) -> CGRect {
        // The menu bar reports no height while it is hidden (full screen, auto-hide).
        let height = menuBarHeight > 0 ? menuBarHeight : 24
        if let left, let right, right.minX > left.maxX {
            return CGRect(x: left.maxX, y: screen.maxY - height, width: right.minX - left.maxX, height: height)
        }
        return CGRect(x: screen.midX - drawnWidth / 2, y: screen.maxY - height, width: drawnWidth, height: height)
    }

    static func frame(of screen: NSScreen) -> CGRect {
        frame(screen: screen.frame,
              menuBarHeight: max(screen.safeAreaInsets.top, screen.frame.maxY - screen.visibleFrame.maxY),
              left: screen.auxiliaryTopLeftArea, right: screen.auxiliaryTopRightArea)
    }
}
