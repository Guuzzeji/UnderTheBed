/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Foundation
import XCTest

/// The marketing version has exactly one home: `MARKETING_VERSION: 0.0.0` on
/// the `UnderTheBed` target's `settings.base` in `project.yml`. Xcode's
/// Info.plist preprocessing fills `$(MARKETING_VERSION)` in
/// `UnderTheBed/Other/Info.plist` from that build setting, so a fresh build
/// reports `0.0.0` instead of a hand-typed `4.2.0`.
final class MarketingVersionTests: XCTestCase {

    private var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // UnderTheBedTests/
            .deletingLastPathComponent() // repository root
    }

    private func file(_ relativePath: String) throws -> String {
        let url = repositoryRoot.appendingPathComponent(relativePath)
        let data = try Data(contentsOf: url)
        return String(decoding: data, as: UTF8.self)
    }

    // MARK: - project.yml

    /// The `UnderTheBed` target's block: from its `  UnderTheBed:` line up to
    /// the next key at the same (two-space) indent, e.g. `  UnderTheBedTests:`.
    private func underTheBedTargetBlock(in projectYML: String) -> [String] {
        let lines = projectYML.components(separatedBy: "\n")
        guard let start = lines.firstIndex(where: { $0 == "  UnderTheBed:" }) else { return [] }
        var block: [String] = []
        for line in lines[(start + 1)...] {
            if line.hasPrefix("  "), !line.hasPrefix("   ") { break } // next target
            block.append(line)
        }
        return block
    }

    /// The lines under `settings:` → `base:` of a target block, i.e. the
    /// `settings.base` build settings Xcodegen writes into the generated
    /// project.
    private func baseSettingsLines(in targetBlock: [String]) -> [String] {
        guard let baseIndex = targetBlock.firstIndex(where: { $0 == "      base:" }) else { return [] }
        var settings: [String] = []
        for line in targetBlock[(baseIndex + 1)...] where !line.trimmingCharacters(in: .whitespaces).isEmpty {
            let indent = line.prefix { $0 == " " }.count
            if indent <= 6 { break } // left the `base:` block
            settings.append(line)
        }
        return settings
    }

    private func settingLines(mentioning key: String, in lines: [String]) -> [String] {
        lines.filter { $0.trimmingCharacters(in: .whitespaces).hasPrefix(key + ":") }
    }

    func testMarketingVersionIsDeclaredInTheUnderTheBedTargetsBaseSettings() throws {
        let projectYML = try file("project.yml")
        let targetBlock = underTheBedTargetBlock(in: projectYML)
        XCTAssertFalse(targetBlock.isEmpty, "project.yml has no UnderTheBed target")

        let base = baseSettingsLines(in: targetBlock)
        XCTAssertFalse(base.isEmpty, "the UnderTheBed target declares no settings.base")

        let marketing = settingLines(mentioning: "MARKETING_VERSION", in: base)
        XCTAssertEqual(marketing.map { $0.trimmingCharacters(in: .whitespaces) },
                       ["MARKETING_VERSION: 0.0.0"],
                       "settings.base of the UnderTheBed target must set MARKETING_VERSION to 0.0.0")

        let buildNumber = settingLines(mentioning: "CURRENT_PROJECT_VERSION", in: base)
        XCTAssertEqual(buildNumber.map { $0.trimmingCharacters(in: .whitespaces) },
                       ["CURRENT_PROJECT_VERSION: 30"],
                       "CURRENT_PROJECT_VERSION: 30 must stay in the same settings.base, next to MARKETING_VERSION")
    }

    func testMarketingVersionAppearsNowhereElseInProjectYML() throws {
        let projectYML = try file("project.yml")
        let lines = projectYML.components(separatedBy: "\n")
        let mentions = lines.enumerated().filter { $0.element.contains("MARKETING_VERSION") }
        XCTAssertEqual(mentions.count, 1,
                       "project.yml must mention MARKETING_VERSION exactly once, got lines: \(mentions.map { $0.offset + 1 })")

        let targetBlock = underTheBedTargetBlock(in: projectYML)
        let base = baseSettingsLines(in: targetBlock)
        for mention in mentions {
            XCTAssertTrue(base.contains(where: { $0 == mention.element }),
                          "line \(mention.offset + 1) sets MARKETING_VERSION outside the UnderTheBed target's settings.base: \"\(mention.element)\"")
        }
    }

    // MARK: - Info.plist

    func testInfoPlistShortVersionStringIsTheMarketingVersionSetting() throws {
        let data = try Data(contentsOf: repositoryRoot.appendingPathComponent("UnderTheBed/Other/Info.plist"))
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        guard let info = plist as? [String: Any] else {
            return XCTFail("UnderTheBed/Other/Info.plist is not a dictionary")
        }
        XCTAssertEqual(info["CFBundleShortVersionString"] as? String, "$(MARKETING_VERSION)",
                       "CFBundleShortVersionString must be filled from the MARKETING_VERSION build setting, "
                       + "so project.yml is the only place the marketing version is set")
    }
}
