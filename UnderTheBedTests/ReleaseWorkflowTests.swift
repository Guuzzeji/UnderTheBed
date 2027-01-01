/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Foundation
import XCTest

/// What someone who pushes a `v*` tag, or starts the release workflow by hand,
/// gets: a build on the `xcode-27` runner, the zipped app kept as an artifact,
/// and — only for a `v*` tag — a GitHub release with that zip attached.
///
/// The workflow file (`.github/workflows/release.yml`) does not exist yet, so
/// every test here fails until it does.
final class ReleaseWorkflowTests: XCTestCase {

    // MARK: - Reading the workflow as YAML

    private var workflowURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // UnderTheBedTests/
            .deletingLastPathComponent() // repository root
            .appendingPathComponent(".github/workflows/release.yml")
    }

    private func workflow() throws -> YAML {
        let data = try Data(contentsOf: workflowURL)
        return WorkflowYAML.parse(String(decoding: data, as: UTF8.self))
    }

    private func jobs(in workflow: YAML) -> [(name: String, job: YAML)] {
        workflow.value("jobs")?.mapping ?? []
    }

    private func steps(in workflow: YAML) -> [YAML] {
        jobs(in: workflow).flatMap { $0.job.value("steps")?.items ?? [] }
    }

    private func run(of step: YAML) -> String {
        step.value("run")?.string?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private func uses(of step: YAML) -> String {
        step.value("uses")?.string ?? ""
    }

    /// `${{ ... }}` and spacing are not part of what GitHub evaluates in `if:`.
    private func normalized(_ text: String?) -> String {
        guard let text else { return "" }
        return text
            .replacingOccurrences(of: "${{", with: "")
            .replacingOccurrences(of: "}}", with: "")
            .components(separatedBy: .whitespacesAndNewlines)
            .joined()
    }

    // MARK: - Triggers

    func testStartsOnVTagPushOrByHand() throws {
        let workflow = try workflow()
        guard let on = workflow.value("on") else {
            return XCTFail("release.yml has no on: trigger")
        }
        let tags = on.value("push")?.value("tags")?.items.compactMap(\.string) ?? []
        XCTAssertTrue(tags.contains("v*"),
                      "pushing a v* tag must start the workflow, got push tags: \(tags)")
        XCTAssertNotNil(on.value("workflow_dispatch"),
                        "the workflow must also be startable by hand")
    }

    // MARK: - Runner and permissions

    func testBuildsOnTheXcode27Runner() throws {
        let workflow = try workflow()
        let jobList = jobs(in: workflow)
        XCTAssertFalse(jobList.isEmpty, "release.yml defines no jobs")
        for (name, job) in jobList {
            XCTAssertEqual(job.value("runs-on")?.string, "xcode-27",
                           "job \(name) must run on GitHub's xcode-27 runner (macOS 27, Xcode 27.1)")
        }
    }

    func testRunIsAllowedToCreateReleases() throws {
        let workflow = try workflow()
        let permissions = jobs(in: workflow).first?.job.value("permissions")
            ?? workflow.value("permissions")
        XCTAssertEqual(permissions?.value("contents")?.string, "write",
                       "gh release create needs contents: write")
    }

    // MARK: - Building the zip

    func testStepsCheckOutInstallXcodegenAndRunMakeRelease() throws {
        let workflow = try workflow()
        let allSteps = steps(in: workflow)
        XCTAssertTrue(allSteps.contains { uses(of: $0).hasPrefix("actions/checkout@") },
                      "the workflow must check out the repository")
        XCTAssertTrue(allSteps.contains { run(of: $0) == "brew install xcodegen" },
                      "the xcode-27 image ships no xcodegen, so it must be installed before the project can be generated")
        XCTAssertTrue(allSteps.contains { run(of: $0) == "make release" },
                      "make release builds Release and writes build/UnderTheBed.zip")
    }

    func testZippedAppIsKeptAsAnArtifact() throws {
        let workflow = try workflow()
        let uploads = steps(in: workflow).filter { uses(of: $0).hasPrefix("actions/upload-artifact@") }
        XCTAssertFalse(uploads.isEmpty, "the zipped app must be kept as a workflow artifact")
        XCTAssertTrue(uploads.contains { $0.value("with")?.value("path")?.string == "build/UnderTheBed.zip" },
                      "the artifact must be build/UnderTheBed.zip, the file make release produces")
    }

    // MARK: - Publishing

    func testReleaseIsCreatedOnlyWhenTheRefIsAVTag() throws {
        let workflow = try workflow()
        let releaseSteps = steps(in: workflow).filter { run(of: $0).contains("gh release create") }
        XCTAssertFalse(releaseSteps.isEmpty,
                       "a v* tag must publish a release with the zip attached")
        for step in releaseSteps {
            XCTAssertTrue(run(of: step).contains("build/UnderTheBed.zip"),
                          "the gh release create step must attach build/UnderTheBed.zip")
            XCTAssertEqual(normalized(step.value("if")?.string),
                           "startsWith(github.ref,'refs/tags/v')",
                           "the gh release create step itself must carry the v* ref guard, so a workflow_dispatch run on a branch uploads the artifact but publishes no release")
        }
    }
}

// MARK: - Minimal YAML subset parser

/// Just enough YAML for a GitHub Actions workflow: block mappings, block
/// sequences (including `- key: value` items), flow sequences (`['v*']`) and
/// literal block scalars (`|`). Comments and `${{ ... }}` are handled.
private indirect enum YAML {
    case scalar(String)
    case mapping([(String, YAML)])
    case sequence([YAML])

    func value(_ key: String) -> YAML? {
        guard case .mapping(let entries) = self else { return nil }
        return entries.first(where: { $0.0 == key })?.1
    }

    var string: String? {
        guard case .scalar(let text) = self else { return nil }
        return text
    }

    var items: [YAML] {
        guard case .sequence(let items) = self else { return [] }
        return items
    }

    var mapping: [(String, YAML)]? {
        guard case .mapping(let entries) = self else { return nil }
        return entries
    }
}

private enum WorkflowYAML {
    private struct Line {
        let indent: Int
        let text: String
    }

    static func parse(_ source: String) -> YAML {
        var lines: ArraySlice<Line> = ArraySlice(source
            .split(separator: "\n", omittingEmptySubsequences: true)
            .compactMap(line(from:)))
        guard let first = lines.first else { return .mapping([]) }
        return parseBlock(&lines, indent: first.indent)
    }

    // MARK: Lines

    private static func line(from raw: Substring) -> Line? {
        var indent = 0
        var index = raw.startIndex
        while index < raw.endIndex, raw[index] == " " {
            indent += 1
            index = raw.index(after: index)
        }
        guard index < raw.endIndex, raw[index] != "\t" else { return nil } // blank line
        let text = strippingComment(String(raw[index...]))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        return Line(indent: indent, text: text)
    }

    /// Drops ` # ...` that is not inside quotes.
    private static func strippingComment(_ text: String) -> String {
        var inSingle = false
        var inDouble = false
        var previous: Character?
        var result = ""
        for character in text {
            if character == "'", !inDouble { inSingle.toggle() }
            else if character == "\"", !inSingle { inDouble.toggle() }
            if character == "#", !inSingle, !inDouble,
               previous == " " || previous == "\t" {
                return result
            }
            result.append(character)
            previous = character
        }
        return result
    }

    private static func isSequenceStart(_ text: String) -> Bool {
        text == "-" || text.hasPrefix("- ")
    }

    /// Splits `key: rest` at the first `:` that ends the key (not inside
    /// quotes or brackets). Returns nil when the line is not a mapping entry.
    private static func splitKey(_ text: String) -> (key: String, rest: String)? {
        var inSingle = false
        var inDouble = false
        var depth = 0
        var index = text.startIndex
        while index < text.endIndex {
            let character = text[index]
            if character == "'", !inDouble { inSingle.toggle() }
            else if character == "\"", !inSingle { inDouble.toggle() }
            else if character == "[" || character == "{" { depth += 1 }
            else if character == "]" || character == "}" { depth -= 1 }
            else if character == ":", !inSingle, !inDouble, depth == 0 {
                let next = text.index(after: index)
                if next == text.endIndex || text[next] == " " || text[next] == "\t" {
                    let key = String(text[..<index]).trimmingCharacters(in: .whitespaces)
                    let rest = String(text[next...]).trimmingCharacters(in: .whitespaces)
                    return (key, rest)
                }
            }
            index = text.index(after: index)
        }
        return nil
    }

    // MARK: Blocks

    private static func parseBlock(_ lines: inout ArraySlice<Line>, indent: Int) -> YAML {
        guard let first = lines.first, first.indent == indent else { return .mapping([]) }
        if isSequenceStart(first.text) {
            return parseSequence(&lines, indent: indent)
        }
        return parseMapping(&lines, indent: indent)
    }

    private static func parseMapping(_ lines: inout ArraySlice<Line>, indent: Int) -> YAML {
        var entries: [(String, YAML)] = []
        while let line = lines.first, line.indent == indent, !isSequenceStart(line.text) {
            lines.removeFirst()
            guard let (key, rest) = splitKey(line.text) else { continue }
            if rest.isEmpty {
                if let next = lines.first, next.indent > indent {
                    entries.append((key, parseBlock(&lines, indent: next.indent)))
                } else if let next = lines.first, next.indent == indent, isSequenceStart(next.text) {
                    entries.append((key, parseSequence(&lines, indent: indent)))
                } else {
                    entries.append((key, .scalar("")))
                }
            } else if isBlockScalarHeader(rest) {
                entries.append((key, .scalar(collectBlockScalar(&lines, above: indent))))
            } else {
                entries.append((key, valueNode(rest)))
            }
        }
        return .mapping(entries)
    }

    private static func parseSequence(_ lines: inout ArraySlice<Line>, indent: Int) -> YAML {
        var items: [YAML] = []
        while let line = lines.first, line.indent == indent, isSequenceStart(line.text) {
            lines.removeFirst()
            let dashCount = line.text.hasPrefix("- ") ? 2 : 1
            let rest = String(line.text.dropFirst(dashCount))
                .trimmingCharacters(in: .whitespaces)
            if rest.isEmpty {
                if let next = lines.first, next.indent > indent {
                    items.append(parseBlock(&lines, indent: next.indent))
                } else {
                    items.append(.scalar(""))
                }
            } else if splitKey(rest) != nil {
                // `- key: value`: the item's keys align right after the dash.
                let column = indent + (line.text.count - rest.count)
                lines.insert(Line(indent: column, text: rest), at: lines.startIndex)
                items.append(parseBlock(&lines, indent: column))
            } else {
                items.append(valueNode(rest))
            }
        }
        return .sequence(items)
    }

    // MARK: Values

    private static func isBlockScalarHeader(_ rest: String) -> Bool {
        ["|", "|-", "|+", ">", ">-", ">+"].contains(rest)
    }

    private static func collectBlockScalar(_ lines: inout ArraySlice<Line>, above indent: Int) -> String {
        var collected: [String] = []
        while let next = lines.first, next.indent > indent {
            lines.removeFirst()
            collected.append(next.text)
        }
        return collected.joined(separator: "\n")
    }

    private static func valueNode(_ rest: String) -> YAML {
        let trimmed = rest.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("["), trimmed.hasSuffix("]") {
            let inner = String(trimmed.dropFirst().dropLast())
            let parts = inner.split(separator: ",")
                .map { unquote(String($0).trimmingCharacters(in: .whitespaces)) }
            return .sequence(parts.map { .scalar($0) })
        }
        return .scalar(unquote(trimmed))
    }

    private static func unquote(_ text: String) -> String {
        guard text.count >= 2 else { return text }
        if text.hasPrefix("'"), text.hasSuffix("'") { return String(text.dropFirst().dropLast()) }
        if text.hasPrefix("\""), text.hasSuffix("\"") { return String(text.dropFirst().dropLast()) }
        return text
    }
}
