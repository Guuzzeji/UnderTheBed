/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Foundation
import XCTest

/// `ReleaseLookup` answers "is there something newer, and where is its zip?" GitHub's 404 (no published
/// release) means "nothing newer", never an error.
final class ReleaseLookupTests: XCTestCase {
    private let currentVersion = "4.2.0"
    private let apiURL = "https://api.github.com/repos/Guuzzeji/BeanUnderTheBed/releases/latest"
    private let zipBaseURL = "https://github.com/Guuzzeji/BeanUnderTheBed/releases/download"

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

    /// The asset `gh release create build/BeanUnderTheBed.zip` attaches to a
    /// release.
    private func zipAsset(named name: String = "BeanUnderTheBed.zip",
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

    func testOnlyTheBeanUnderTheBedZipAssetCounts() {
        let body = responseBody(tag: "v4.3.0",
                               assets: [zipAsset(named: "BeanUnderTheBed-4.3.0.zip", tag: "v4.3.0")])
        XCTAssertNil(newer(from: body, statusCode: 200))
    }

    func testNewerReleaseYieldsItsVersionAndItsZipURL() throws {
        let body = responseBody(tag: "v4.3.0", assets: [zipAsset(tag: "v4.3.0")])
        let release = try XCTUnwrap(newer(from: body, statusCode: 200))
        XCTAssertEqual(release.version, "4.3.0")
        XCTAssertEqual(release.zipURL, URL(string: "\(zipBaseURL)/v4.3.0/BeanUnderTheBed.zip"))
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
                       URL(string: "\(zipBaseURL)/v9.9.9/BeanUnderTheBed.zip"))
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
