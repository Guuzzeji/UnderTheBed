/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import XCTest

final class BeanMotionTests: XCTestCase {
    /// No part of Bean may jump between two frames, in his drop or in the idle loops after it.
    func testNothingJumps() {
        let step = 1.0 / 240
        let limits: [(String, Double, (BeanMotion) -> Double)] = [
            ("lift", 0.03, \.lift), ("stretch", 0.025, \.stretch), ("left ear", 2, \.leftEar),
            ("right ear", 2, \.rightEar), ("tail", 1.5, \.tail), ("blink", 0.1, \.blink),
            ("alert", 0.03, \.alert), ("doze", 0.03, \.doze)
        ]
        for (name, limit, value) in limits {
            for frame in 0..<(20 * 240) {
                let time = Double(frame) * step
                let change = abs(value(.at(time + step)) - value(.at(time)))
                XCTAssertLessThan(change, limit, "\(name) jumps at \(time) s")
            }
        }
    }

    func testStartsUnderTheBedAndEndsOnTheBox() {
        XCTAssertEqual(BeanMotion.at(0).lift, 1)
        XCTAssertEqual(BeanMotion.at(BeanMotion.fall).lift, 0, accuracy: 0.0001)
        XCTAssertEqual(BeanMotion.at(5).lift, 0)
        XCTAssertEqual(BeanMotion.at(5).doze, 1)
    }
}
