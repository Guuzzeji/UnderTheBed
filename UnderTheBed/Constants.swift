/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults

extension Defaults.Keys {
    static let hideAfterDelayEnabled: Defaults.Key<Bool> = Key<Bool>("hideAfterDelayEnabled", default: false)
    static let hideAfterDelay: Defaults.Key<TimeInterval> = Key<TimeInterval>("hideAfterDelay", default: 10)
    /// The user hides icons in System Settings; the app only lists them.
    static let macOSHidesIcons: Defaults.Key<Bool> = Key<Bool>("macOSHidesIcons", default: false)
    /// Bundle identifiers under the bed.
    static let hiddenApps: Defaults.Key<[String]> = Key<[String]>("hiddenApps", default: [])
}

struct UserDefaultKeys {
    struct Shortcuts {
        static let ToggleMenuItems: String = "toggleMenuItems"
    }
}

struct AppInfo {
    static let bundleIdentifier: String = Bundle.main.bundleIdentifier!
    static var releaseVersionNumber: String? {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    }
    static var buildVersionNumber: String? {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String
    }
}
