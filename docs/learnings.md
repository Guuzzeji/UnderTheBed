# Learnings

## Menu bar hiding
- **macOS 27 ignores the length trick.** A 10,000 pt status item no longer pushes other items off screen, so `NativeHiding` uses the private MenuBarClientCore API instead (adapted from Hidden Bar, MIT).
- **MenuBarClientCore takes an allow-list, not a block-list.** Every running app except the hidden ones must be listed, so an app launched while hiding gets hidden too. `didLaunchApplicationNotification` never arrives for agent apps (`LSUIElement`), which is what menu bar apps are, so `NativeHiding` observes `NSWorkspace.shared.runningApplications` with KVO and re-applies on the main queue (the KVO handler runs on whatever queue the change happens on).
- **System items are allowed by number.** The clock, Control Center and other macOS items are allowed as system item IDs 0..<64.
- **Any restriction hides every Live Activity,** even when its app is on the allow-list. The stop button of a macOS screen recording is one (owner `com.apple.screencaptureui`), so `NativeHiding` lifts the restriction while that app runs.
- **An app's icon can belong to an app inside its bundle.** Docker's icon is owned by `com.electron.dockerdesktop`, not `com.docker.docker`. Hide and press both.
- **A copy run from `build/` lost its own status item while hiding,** although it was on the allow-list. The copy in `/Applications` kept it. The app has no status item now, but remember this if one returns.
- **macOS's own per-app menu bar settings are out of reach.** They would be a real block-list, but they live in a protected group container (`group.com.apple.controlcenter`).
- **Swap restrictions, don't release first.** Hold the new assertion before invalidating the old one, or every icon flashes back for a moment.
- **No Accessibility permission is needed to hide.** It is only needed to press a revealed app's icon from Bean's box (`AXExtrasMenuBar`).
- **Menu bar height is not fixed.** It is 24 to 37 pt depending on the display and notch. Detect an open menu by its pop-up menu window level, not by a height.

## AppKit / SwiftUI
- **`onHover` stays silent in a panel that never becomes key.** `BeanNotch` compares the pointer with the reported frames instead. Clicks need `acceptsFirstMouse`.
- **Agent apps (`LSUIElement`) get no SwiftUI `Settings` scene.** Host the settings view in an `NSWindow` via `NSHostingController`.
- **`Slider(step:)` draws a tick mark per step.** Round the value in the binding instead.
- **`LabeledContent` wraps `MASShortcutView`.** The AppKit recorder has no ideal width; use an `HStack` with a fixed frame.

## Build
- **MASShortcut tag 2.4.0 has no `Package.swift`.** It is pinned to a master revision in `project.yml`.
- **Ad-hoc signing turns off the hardened runtime** at build time, even with `ENABLE_HARDENED_RUNTIME` set. Fine for local builds; notarized releases need a Developer ID.
- **Ad hoc builds lose the Accessibility permission on every rebuild.** Each build gets a new signature, so macOS treats it as a new app. Developer ID signing (`Configs/Signing.local.xcconfig`) keeps the permission.
- **The code in an "Apple Development: Name (CODE)" identity is not the Team ID.** The Team ID is the certificate's `OU` field: `security find-certificate -c "<identity name>" -p | openssl x509 -noout -subject`.
- **xcodebuild prints DVTCoreDevice and CoreSimulator errors** when Xcode and its simulator runtime are out of sync. They do not affect macOS builds.

## CI
- **GitHub's macOS 27 runner is called `xcode-27`,** not `macos-27`. It has no xcodegen or swiftlint, so the workflows install them.
- **CodeQL can't scan Xcode 27 builds.** It can't trace a build on macOS 27 or with Xcode 27, and reads Swift up to 6.3. `codeql.yml` builds on `macos-26` with `MACOSX_DEPLOYMENT_TARGET=26.0`, which works while no macOS 27-only API is used.
- **CodeQL's default setup can't build this repo.** Its autobuild needs a checked-in Xcode project (`no-project-found`), and it took the `Brewfile` for Ruby. While it is on, GitHub rejects results from `codeql.yml`.
- **GitHub turns schedules off after 60 days without repository activity.** If the nightly stops, enable it again on the Actions page.

## Screenshots
- **The macOS 27 menu bar is see-through.** Any crop of it shows whatever is behind it, so check every frame before publishing.
- **Open menus drop synthetic mouse moves.** When scripting clicks with CGEvent, post the click at explicit coordinates, not at the cursor's current position.
- **`screencapture -o -l <window number>` captures one window alone,** with no shadow and no desktop.
- **Strip photos before committing them.** iPhone photos carry GPS, time and device. Decode to bare pixels (PPM) and encode again with `ffmpeg -map_metadata -1`, then check the JPEG has no APP segments.
