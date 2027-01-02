/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import MASShortcut

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        MASShortcutBinder.shared()?.bindShortcut(withDefaultsKey: UserDefaultKeys.Shortcuts.ToggleMenuItems) {
            BedIcons.shared.toggle()
        }
        // Hidden apps are reached through the bed menu, so start hidden.
        BedIcons.shared.hide()
        BeanNotch.shared.start()
    }

    // Show all icons when UnderTheBed is opened again from Finder etc.
    func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
        BedIcons.shared.show()
        return true
    }
}
