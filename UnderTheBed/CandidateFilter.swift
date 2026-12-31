/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

/// Which running apps are worth offering in the Add App menu and the Hidden Apps pane.
/// Pure string checks, so the rule can be unit tested without AppKit or a running app.
enum CandidateFilter {
    /// macOS's own apps and Apple's background agents live here and own no icon the user picked.
    static func isSystemPath(_ path: String) -> Bool {
        path.hasPrefix("/System/") || path.hasPrefix("/Library/Apple/")
    }

    /// Some agents have no name, or one made only of invisible marks (U+200E, a bidi mark), so the row reads blank.
    static func hasVisibleName(_ name: String) -> Bool {
        name.unicodeScalars.contains { scalar in
            let properties = scalar.properties
            return !properties.isWhitespace
                && properties.generalCategory != .control
                && properties.generalCategory != .format
        }
    }

    /// A hidden app is always kept, so it still shows in the Hidden Apps pane and can be switched off.
    static func keeps(path: String?, name: String, isHidden: Bool) -> Bool {
        if isHidden {
            return true
        }
        if let path, isSystemPath(path) {
            return false
        }
        return hasVisibleName(name)
    }
}
