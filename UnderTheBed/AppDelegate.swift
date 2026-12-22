/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import MASShortcut
import Defaults


final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        MASShortcutBinder.shared()?.bindShortcut(withDefaultsKey: UserDefaultKeys.Shortcuts.ToggleMenuItems) { () in
            BedIcons.shared.toggle()
        }

        // Initalize UnderTheBed Icons
        _ = BedIcons.shared
        
        // macOS 27+ reaches hidden apps through the UnderTheBed menu, so start hidden.
        // Elsewhere, hide menu bar icons at launch if enabled.
        if NativeHiding.isNeeded {
            BedIcons.shared.hide()
        } else {
            BedIcons.shared.hideAtLaunch()
        }

        _ = BedIcons.toggleDockIcon(showIcon: false)
    }

    // Show all UnderTheBed icons when opening UnderTheBed from Finder etc.
    func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
        BedIcons.shared.showAll()
        return true
    }
}
