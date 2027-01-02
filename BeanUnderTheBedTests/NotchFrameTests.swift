/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import XCTest

final class NotchFrameTests: XCTestCase {
    func testCoversARealNotch() {
        let frame = NotchFrame.frame(screen: CGRect(x: 0, y: 0, width: 1512, height: 982), menuBarHeight: 37,
                                     left: CGRect(x: 0, y: 945, width: 663, height: 37),
                                     right: CGRect(x: 849, y: 945, width: 663, height: 37))
        XCTAssertEqual(frame, CGRect(x: 663, y: 945, width: 186, height: 37))
    }

    func testIsCenteredOnAScreenWithoutANotch() {
        let screen = CGRect(x: -2560, y: 200, width: 2560, height: 1440)
        let frame = NotchFrame.frame(screen: screen, menuBarHeight: 30, left: nil, right: nil)
        XCTAssertEqual(frame.midX, screen.midX)
        XCTAssertEqual(frame.maxY, screen.maxY)
        XCTAssertEqual(frame.height, 30)
    }

    func testKeepsAHeightWhenTheMenuBarIsHidden() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        XCTAssertEqual(NotchFrame.frame(screen: screen, menuBarHeight: 0, left: nil, right: nil).height, 24)
    }
}
