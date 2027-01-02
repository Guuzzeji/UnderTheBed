/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Foundation

/// Asks GitHub whether a release newer than the running app exists, and where its zip is.
/// Deciding what an answer means is pure, so it can be tested without a network; the `async`
/// call is a thin wrapper around it.
enum ReleaseLookup {
    /// GitHub answers 404 for a repository with no published release, and any other non-200
    /// (rate limit, offline, ...) means the same thing here: nothing newer.
    static let apiURL = URL(string: "https://api.github.com/repos/Guuzzeji/BeanUnderTheBed/releases/latest")!

    /// A release newer than the running app, with the zip to hand to whoever installs it.
    struct Release: Equatable {
        let version: String
        let zipURL: URL?
    }

    /// The asset `gh release create build/BeanUnderTheBed.zip` attaches to a release.
    private static let zipAssetName = "BeanUnderTheBed.zip"

    /// The newer release in a GitHub `releases/latest` answer, or nil when there is nothing to install.
    static func newer(fromResponseBody body: Data, statusCode: Int, current: String) -> Release? {
        guard statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
              let tag = json["tag_name"] as? String else { return nil }
        let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        guard isNewer(version, than: current),
              let assets = json["assets"] as? [[String: Any]],
              let asset = assets.first(where: { $0["name"] as? String == zipAssetName }),
              let urlString = asset["browser_download_url"] as? String,
              let zipURL = URL(string: urlString),
              zipURL.scheme == "https", zipURL.host != nil else { return nil }
        return Release(version: version, zipURL: zipURL)
    }

    /// Asks GitHub for its latest release. Offline, rate limited or malformed answers all mean nil,
    /// so the lookup never surfaces an error.
    static func newer(current: String) async -> Release? {
        var request = URLRequest(url: apiURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        guard let (body, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse else { return nil }
        return newer(fromResponseBody: body, statusCode: http.statusCode, current: current)
    }

    /// `4.10.0` is newer than `4.2.0`, so compare dot-separated integers, padding with zeros.
    private static func isNewer(_ candidate: String, than current: String) -> Bool {
        guard let candidateParts = numbers(in: candidate),
              let currentParts = numbers(in: current) else { return false }
        for index in 0..<max(candidateParts.count, currentParts.count) {
            let left = index < candidateParts.count ? candidateParts[index] : 0
            let right = index < currentParts.count ? currentParts[index] : 0
            if left != right {
                return left > right
            }
        }
        return false
    }

    /// Prerelease tags and other malformed versions are not release candidates. In particular,
    /// never turn a nonnumeric component into zero: `4.3.0-beta.1` is not `4.3.0.1`.
    private static func numbers(in version: String) -> [Int]? {
        let components = version.split(separator: ".", omittingEmptySubsequences: false)
        guard !components.isEmpty else { return nil }
        var numbers: [Int] = []
        for component in components {
            guard !component.isEmpty,
                  component.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let number = Int(component) else { return nil }
            numbers.append(number)
        }
        return numbers
    }
}
