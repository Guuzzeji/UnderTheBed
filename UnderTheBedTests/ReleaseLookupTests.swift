/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Foundation
import XCTest

/// What a tagged release owes its users, and what the update lookup can see:
///
/// - The release workflow stamps the tag's `X.Y.Z` into the source
///   `Info.plist` *before* `make release` builds and signs the app, so the
///   shipped `CFBundleShortVersionString` matches the tag instead of the
///   hardcoded `4.2.0`.
/// - `ReleaseLookup` answers "is there something newer, and where is its
///   zip?" — GitHub currently answers 404 (no published release), which is
///   "nothing newer", never an error.
///
/// `UnderTheBed/ReleaseLookup.swift` does not exist yet, so this file does not
/// compile until the card lands. That is the expected failure.
final class ReleaseLookupTests: XCTestCase {
    private let currentVersion = "4.2.0"
    private let apiURL = "https://api.github.com/repos/Guuzzeji/UnderTheBed/releases/latest"
    private let zipBaseURL = "https://github.com/Guuzzeji/UnderTheBed/releases/download"

    override func setUp() {
        super.setUp()
        StubGitHubAPI.answer(statusCode: 404, body: Data())
        _ = URLProtocol.registerClass(StubGitHubAPI.self)
    }

    override func tearDown() {
        URLProtocol.unregisterClass(StubGitHubAPI.self)
        super.tearDown()
    }

    // MARK: - Fixtures

    /// A GitHub release body: `tag_name` plus the asset list with names and
    /// `browser_download_url`s, exactly what the API returns.
    private func responseBody(tag: String, assets: [(name: String, url: String)]) -> Data {
        let assetJSON = assets.map { asset in
            #"{"name":"\#(asset.name)","browser_download_url":"\#(asset.url)"}"#
        }.joined(separator: ",")
        return Data(#"{"tag_name":"\#(tag)","assets":[\#(assetJSON)]}"#.utf8)
    }

    /// The asset `gh release create build/UnderTheBed.zip` attaches to a
    /// release.
    private func zipAsset(named name: String = "UnderTheBed.zip",
                          tag: String) -> (name: String, url: String) {
        (name, "\(zipBaseURL)/\(tag)/\(name)")
    }

    private func newer(from body: Data, statusCode: Int) -> ReleaseLookup.Release? {
        ReleaseLookup.newer(fromResponseBody: body,
                            statusCode: statusCode,
                            current: currentVersion)
    }

    // MARK: - The pure lookup

    func testGitHub404MeansNothingNewer() {
        XCTAssertNil(newer(from: Data(#"{"message":"Not Found"}"#.utf8), statusCode: 404))
    }

    func testRateLimited403MeansNothingNewer() {
        XCTAssertNil(newer(from: Data(#"{"message":"API rate limit exceeded"}"#.utf8),
                           statusCode: 403))
    }

    func testUnparseableBodyMeansNothingNewer() {
        XCTAssertNil(newer(from: Data("<html>maintenance</html>".utf8), statusCode: 200))
    }

    func testSameVersionIsNotNewer() {
        let body = responseBody(tag: "v4.2.0", assets: [zipAsset(tag: "v4.2.0")])
        XCTAssertNil(newer(from: body, statusCode: 200))
    }

    func testOlderVersionIsNotNewer() {
        let body = responseBody(tag: "v4.1.0", assets: [zipAsset(tag: "v4.1.0")])
        XCTAssertNil(newer(from: body, statusCode: 200))
    }

    func testReleaseWithoutAnyAssetIsNothingToInstall() {
        let body = responseBody(tag: "v4.3.0", assets: [])
        XCTAssertNil(newer(from: body, statusCode: 200))
    }

    func testOnlyTheUnderTheBedZipAssetCounts() {
        let body = responseBody(tag: "v4.3.0",
                               assets: [zipAsset(named: "UnderTheBed-4.3.0.zip", tag: "v4.3.0")])
        XCTAssertNil(newer(from: body, statusCode: 200))
    }

    func testNewerReleaseYieldsItsVersionAndItsZipURL() throws {
        let body = responseBody(tag: "v4.3.0", assets: [zipAsset(tag: "v4.3.0")])
        let release = try XCTUnwrap(newer(from: body, statusCode: 200))
        XCTAssertEqual(release.version, "4.3.0")
        XCTAssertEqual(release.zipURL, URL(string: "\(zipBaseURL)/v4.3.0/UnderTheBed.zip"))
    }

    func testVersionsCompareAsNumbersNotAsStrings() throws {
        // "4.10.0" sorts before "4.2.0" as a string, yet it is the newer release.
        let body = responseBody(tag: "v4.10.0", assets: [zipAsset(tag: "v4.10.0")])
        let release = try XCTUnwrap(newer(from: body, statusCode: 200))
        XCTAssertEqual(release.version, "4.10.0")
    }

    // MARK: - Asking GitHub for real

    func testLookupAsksGitHubForTheLatestRelease() async {
        StubGitHubAPI.answer(statusCode: 404, body: Data(#"{"message":"Not Found"}"#.utf8))
        _ = await ReleaseLookup.newer(current: currentVersion)
        let request = StubGitHubAPI.requests.first
        XCTAssertEqual(request?.url?.absoluteString, apiURL)
        XCTAssertEqual(request?.value(forHTTPHeaderField: "Accept"),
                       "application/vnd.github+json")
    }

    func testLookupTreatsTodaysGitHubAnswerAsNothingNewer() async {
        StubGitHubAPI.answer(statusCode: 404, body: Data(#"{"message":"Not Found"}"#.utf8))
        let release = await ReleaseLookup.newer(current: currentVersion)
        XCTAssertNil(release)
    }

    func testLookupHandsBackTheZipURLOfANewerRelease() async {
        let body = responseBody(tag: "v9.9.9", assets: [zipAsset(tag: "v9.9.9")])
        StubGitHubAPI.answer(statusCode: 200, body: body)
        let release = await ReleaseLookup.newer(current: currentVersion)
        XCTAssertEqual(release?.version, "9.9.9")
        XCTAssertEqual(release?.zipURL,
                       URL(string: "\(zipBaseURL)/v9.9.9/UnderTheBed.zip"))
    }

    // MARK: - Stamping the tag's version before the build

    private func releaseWorkflow() throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // UnderTheBedTests/
            .deletingLastPathComponent() // repository root
            .appendingPathComponent(".github/workflows/release.yml")
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// The workflow's `steps:` list; every step starts on its own line at the
    /// six-space indent below `steps:`.
    private func steps(in workflow: String) -> [String] {
        Array(workflow.components(separatedBy: "\n      - ").dropFirst())
    }

    private func stepIndex(_ steps: [String], containing text: String) -> Int? {
        steps.firstIndex { $0.contains(text) }
    }

    /// The lookup compares against the version CI stamped into the built app,
    /// so a `v*` tag build must write `X.Y.Z` (the tag without its `v`) into
    /// the checked-out `Info.plist` before `make release` builds and signs
    /// from it. A `workflow_dispatch` run on a branch must leave `4.2.0`
    /// alone.
    func testTagBuildStampsTheTagsVersionIntoInfoPlistBeforeBuilding() throws {
        let allSteps = try steps(in: releaseWorkflow())
        guard let stampIndex = stepIndex(allSteps, containing: "PlistBuddy") else {
            return XCTFail("release.yml must stamp CFBundleShortVersionString from the tag before the build")
        }
        let stamp = allSteps[stampIndex]
        XCTAssertTrue(stamp.contains("if: startsWith(github.ref, 'refs/tags/v')"),
                      "only a v* tag may stamp the version; a manual run on a branch keeps 4.2.0")
        XCTAssertTrue(stamp.contains("REF_NAME: ${{ github.ref_name }}"),
                      "the stamp must read the tag name from github.ref_name")
        XCTAssertTrue(stamp.contains(
            #"/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${REF_NAME#v}" UnderTheBed/Other/Info.plist"#),
            "the stamp must write the tag without its leading v into the checked-out Info.plist")
        let brewIndex = try XCTUnwrap(stepIndex(allSteps, containing: "brew install xcodegen"),
                                      "release.yml must still install xcodegen")
        let releaseIndex = try XCTUnwrap(stepIndex(allSteps, containing: "make release"),
                                         "release.yml must still run make release")
        XCTAssertLessThan(brewIndex, stampIndex,
                          "the stamp comes after xcodegen is installed")
        XCTAssertLessThan(stampIndex, releaseIndex,
                          "the stamp must happen before make release builds and signs the app")
    }
}

// MARK: - Stub GitHub API

/// Intercepts the lookup's `URLSession.shared` request to the GitHub API and
/// answers with a canned status code and body, so the tests run without a
/// network.
private final class StubGitHubAPI: URLProtocol {
    static var statusCode = 404
    static var body = Data()
    static private(set) var requests: [URLRequest] = []

    /// Points the next lookup at this answer and forgets earlier requests.
    static func answer(statusCode: Int, body: Data) {
        self.statusCode = statusCode
        self.body = body
        requests = []
    }

    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.host == "api.github.com"
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        Self.requests.append(request)
        let response = HTTPURLResponse(url: request.url!,
                                       statusCode: Self.statusCode,
                                       httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
