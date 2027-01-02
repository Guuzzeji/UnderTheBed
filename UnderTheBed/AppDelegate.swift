/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults
import MASShortcut

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        MASShortcutBinder.shared()?.bindShortcut(withDefaultsKey: UserDefaultKeys.Shortcuts.ToggleMenuItems) {
            BeanNotch.shared.toggle()
        }
        HiddenIcons.shared.hide()
        BeanNotch.shared.start()
        // Bean has no icon of his own, so a first launch would otherwise show nothing at all.
        if Defaults[.hiddenApps].isEmpty {
            SettingsWindow.show(.apps)
        }
    }

    /// Opened again from Finder or Spotlight: the way back in when Bean can't be reached.
    func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        HiddenIcons.shared.show()
        SettingsWindow.show(.apps)
        return false
    }
}
