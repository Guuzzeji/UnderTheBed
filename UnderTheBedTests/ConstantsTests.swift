/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults
import XCTest

final class ConstantsTests: XCTestCase {
    func testDefaultsKeyNames() {
        XCTAssertEqual(Defaults.Keys.hideAfterDelayEnabled.name, "hideAfterDelayEnabled")
        XCTAssertEqual(Defaults.Keys.hideAfterDelay.name, "hideAfterDelay")
        XCTAssertEqual(Defaults.Keys.noIconMode.name, "noIconMode")
        XCTAssertEqual(Defaults.Keys.iconSize.name, "iconSize")
        XCTAssertEqual(Defaults.Keys.buttonPadding.name, "buttonPadding")
        XCTAssertEqual(Defaults.Keys.isShortcutSet.name, "isShortcutSet")
        XCTAssertEqual(Defaults.Keys.hiddenApps.name, "hiddenApps")
    }

    func testDefaultsKeyDefaults() {
        XCTAssertFalse(Defaults.Keys.hideAfterDelayEnabled.defaultValue)
        XCTAssertEqual(Defaults.Keys.hideAfterDelay.defaultValue, 10)
        XCTAssertFalse(Defaults.Keys.noIconMode.defaultValue)
        XCTAssertEqual(Defaults.Keys.iconSize.defaultValue, 10)
        XCTAssertEqual(Defaults.Keys.buttonPadding.defaultValue, 25)
        XCTAssertFalse(Defaults.Keys.isShortcutSet.defaultValue)
        XCTAssertEqual(Defaults.Keys.hiddenApps.defaultValue, [String]())
    }

    func testShortcutKeyName() {
        XCTAssertEqual(UserDefaultKeys.Shortcuts.ToggleMenuItems, "toggleMenuItems")
    }
}
