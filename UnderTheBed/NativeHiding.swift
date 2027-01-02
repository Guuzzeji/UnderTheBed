/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults

/// Hides menu bar icons. On macOS 27 a 10_000 pt status item no longer pushes other items off-screen,
/// so macOS is asked to keep every running app visible except the ones the user picked in the Apps pane.
/// Hiding is per app, and needs no permission: UnderTheBed never reads where other apps' items sit.
enum NativeHiding {
    private static var assertion: AnyObject?
    // Status items owned by macOS itself (clock, Control Center, ...) always stay visible.
    private static let systemItems = (0..<64).map { NSNumber(value: $0) }
    /// What the bar should look like now, kept so an app launch or a list edit can re-apply it.
    private static var hiding = false
    private static var keepSelf = true
    private static var launchObserver: NSKeyValueObservation?
    /// A hidden app shown for now, picked from the UnderTheBed menu.
    static var revealed: String?
    static var isHiding: Bool { hiding }
    /// The stop button of a macOS screen recording is a Live Activity, and macOS shows none of those while
    /// any restriction is active, whatever is on the allow-list. So nothing is hidden while the recorder is open.
    // ponytail: the recorder also runs for screenshots, so icons show for those few seconds too. Live Activities
    // of other apps stay hidden; macOS offers no way to see that one started.
    private static var isRecorderOpen: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.screencaptureui").isEmpty
    }

    /// Hides the apps in `Defaults[.hiddenApps]`, or shows everything when `hidden` is false.
    /// `keepSelf: false` also hides UnderTheBed's own icon. `completion` runs once macOS has answered.
    static func apply(hidden: Bool, keepSelf: Bool, completion: (() -> Void)? = nil) {
        hiding = hidden
        self.keepSelf = keepSelf
        guard hidden else {
            release()
            completion?()
            return
        }
        observeLaunches()
        guard !isRecorderOpen else {
            release()
            completion?()
            return
        }
        var hiddenApps = Set(Defaults[.hiddenApps])
        if !keepSelf {
            hiddenApps.insert(AppInfo.bundleIdentifier)
        }
        if let revealed {
            hiddenApps.remove(revealed)
        }
        // macOS takes an allow-list, so list every running app except the hidden ones.
        let running = NSWorkspace.shared.runningApplications.compactMap { app in
            app.bundleIdentifier.map { (bundle: $0, path: app.bundleURL?.path ?? "") }
        }
        let visible = Set(running.map(\.bundle))
            .subtracting(CandidateFilter.withNestedApps(hiddenApps, running: running))
        UTBMenuBarRestrictionActivate(systemItems, Array(visible)) { newAssertion, error in
            defer { completion?() }
            if let error {
                NSLog("NativeHiding: hiding failed: \(error)")
                return
            }
            // Shown again while macOS was still answering.
            guard hiding, !isRecorderOpen, let newAssertion else {
                newAssertion.map(UTBMenuBarRestrictionInvalidate)
                return
            }
            // Swap after the new restriction holds, so the bar doesn't flash everything in between.
            release()
            assertion = newAssertion as AnyObject
        }
    }

    /// Running apps that can own a menu bar icon, plus hidden apps that are not running now.
    static func candidates(hidden: Set<String>) -> [(bundle: String, name: String)] {
        var names: [String: String] = [:]
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy != .prohibited {
            // Helpers nested in another app's bundle (Claude Helper, Raycast Prewarm, ...) never own their own icon.
            guard let bundle = app.bundleIdentifier, bundle != AppInfo.bundleIdentifier,
                  let url = app.bundleURL, url.pathExtension == "app",
                  !url.deletingLastPathComponent().path.contains(".app/") else { continue }
            let name = app.localizedName ?? url.deletingPathExtension().lastPathComponent
            guard CandidateFilter.keeps(path: url.path, name: name,
                                        isHidden: hidden.contains(bundle)) else { continue }
            names[bundle] = name
        }
        for bundle in hidden where names[bundle] == nil {
            names[bundle] = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle)?
                .deletingPathExtension().lastPathComponent ?? bundle
        }
        return names.map { ($0.key, $0.value) }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Re-applies the current state, after the hidden-apps list changed.
    static func reapply(completion: (() -> Void)? = nil) {
        apply(hidden: hiding, keepSelf: keepSelf, completion: completion)
    }

    private static func release() {
        if let assertion {
            UTBMenuBarRestrictionInvalidate(assertion)
        }
        assertion = nil
    }

    /// An app launched while hiding is not on the allow-list yet, so macOS would hide it.
    /// `didLaunchApplicationNotification` never arrives for agent apps (`LSUIElement`), which is what
    /// menu bar apps are, so observe the running-apps list instead. KVO fires on whatever queue the
    /// change happens on, so hop back to the main queue before touching `hiding` or applying.
    private static func observeLaunches() {
        guard launchObserver == nil else { return }
        launchObserver = NSWorkspace.shared.observe(\.runningApplications, options: [.new]) { _, _ in
            DispatchQueue.main.async {
                if hiding {
                    reapply()
                }
            }
        }
    }
}
