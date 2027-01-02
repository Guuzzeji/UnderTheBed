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
        XCTAssertEqual(Defaults.Keys.macOSHidesIcons.name, "macOSHidesIcons")
        XCTAssertEqual(Defaults.Keys.hiddenApps.name, "hiddenApps")
    }

    func testDefaultsKeyDefaults() {
        XCTAssertFalse(Defaults.Keys.hideAfterDelayEnabled.defaultValue)
        XCTAssertEqual(Defaults.Keys.hideAfterDelay.defaultValue, 10)
        XCTAssertFalse(Defaults.Keys.macOSHidesIcons.defaultValue)
        XCTAssertEqual(Defaults.Keys.hiddenApps.defaultValue, [String]())
    }

    func testShortcutKeyName() {
        XCTAssertEqual(UserDefaultKeys.Shortcuts.ToggleMenuItems, "toggleMenuItems")
    }
}
