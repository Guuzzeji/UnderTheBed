/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import XCTest

final class CandidateFilterTests: XCTestCase {
    private let visiblePath = "/Applications/Example.app"
    private let systemPath = "/System/Library/CoreServices/Example.app"
    private let applePath = "/Library/Apple/System/Library/Example.app"
    private let bundle = "com.example.app"

    // MARK: - isSystemPath

    func testApplicationsPathIsNotSystem() {
        XCTAssertFalse(CandidateFilter.isSystemPath(visiblePath))
    }

    func testSystemPathIsSystem() {
        XCTAssertTrue(CandidateFilter.isSystemPath(systemPath))
    }

    func testLibraryApplePathIsSystem() {
        XCTAssertTrue(CandidateFilter.isSystemPath(applePath))
    }

    // MARK: - hasVisibleName

    func testVisibleNameIsVisible() {
        XCTAssertTrue(CandidateFilter.hasVisibleName("Example"))
    }

    func testNameOfOnlyLeftToRightMarkIsNotVisible() {
        XCTAssertFalse(CandidateFilter.hasVisibleName("\u{200E}"))
    }

    func testNameOfOnlyWhitespaceIsNotVisible() {
        XCTAssertFalse(CandidateFilter.hasVisibleName(" \t\n"))
    }

    func testEmptyNameIsNotVisible() {
        XCTAssertFalse(CandidateFilter.hasVisibleName(""))
    }

    func testNameMixingLeftToRightMarkWithLettersIsVisible() {
        XCTAssertTrue(CandidateFilter.hasVisibleName("\u{200E}Example"))
    }

    // MARK: - keeps

    func testKeepsVisibleAppUnderApplications() {
        XCTAssertTrue(CandidateFilter.keeps(path: visiblePath, name: "Example", isHidden: false))
    }

    func testDropsSystemPathApp() {
        XCTAssertFalse(CandidateFilter.keeps(path: systemPath, name: "Example", isHidden: false))
    }

    func testDropsLibraryApplePathApp() {
        XCTAssertFalse(CandidateFilter.keeps(path: applePath, name: "Example", isHidden: false))
    }

    func testDropsInvisibleNameEvenUnderApplications() {
        XCTAssertFalse(CandidateFilter.keeps(path: visiblePath, name: "\u{200E}", isHidden: false))
    }

    func testKeepsHiddenSystemAppSoItCanBeSwitchedOff() {
        XCTAssertTrue(CandidateFilter.keeps(path: systemPath, name: "Example", isHidden: true))
    }

    func testKeepsAppWithoutAPathWhenNameIsVisible() {
        XCTAssertTrue(CandidateFilter.keeps(path: nil, name: "Example", isHidden: false))
    }

    func testHidesAppsInsideAHiddenApp() {
        let running = [(bundle: "com.docker.docker", path: "/Applications/Docker.app"),
                       (bundle: "com.electron.dockerdesktop", path: "/Applications/Docker.app/Contents/MacOS/Docker Desktop.app"),
                       (bundle: "com.example.dockerish", path: "/Applications/Docker.app.old"),
                       (bundle: "eu.exelban.Stats", path: "/Applications/Stats.app")]
        XCTAssertEqual(CandidateFilter.withNestedApps(["com.docker.docker"], running: running),
                       ["com.docker.docker", "com.electron.dockerdesktop"])
    }

    func testHidesNothingElse() {
        let running = [(bundle: "eu.exelban.Stats", path: "/Applications/Stats.app"), (bundle: "no.path", path: "")]
        XCTAssertEqual(CandidateFilter.withNestedApps(["not.running"], running: running), ["not.running"])
    }
}
