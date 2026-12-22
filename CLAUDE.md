# UnderTheBed

macOS menu bar app that hides other apps' menu bar icons. Fork of Dozer. Swift + one Objective-C shim, AppKit with a SwiftUI settings window. Supports macOS 26 and 27, which hide icons in two different ways.

## Commands
```shell
make            # build Debug (generates the Xcode project if project.yml changed)
make run        # quit running copy, build Debug, launch it from build/
make install    # Release build into /Applications/UnderTheBed.app, relaunch (skill: install-app)
make release    # Release build, zipped to build/UnderTheBed.zip
make lint       # swiftlint
make clean      # remove build/ and the generated project
```
- `project.yml` (XcodeGen) is the source of truth. `UnderTheBed.xcodeproj` is generated and git-ignored: never edit it.
- Derived data, products and SPM checkouts live in `build/`.
- There are no tests. Verify changes with `make`, then `make install` and ask the user to check the app.
- Signing is ad hoc unless git-ignored `Configs/Signing.local.xcconfig` sets a Developer ID (skill: connect-developer-id). Never commit signing details.
- xcodebuild prints DVTCoreDevice / CoreSimulator plug-in errors on this machine. They are Xcode noise, not build failures. The 4 `-Wundeclared-selector` warnings in `MenuBarRestriction.m` are expected (private API).

## Layout (`UnderTheBed/`)
- `AppDelegate.swift`, `Other/main.swift`: startup; binds the MASShortcut toggle.
- `BedIcons.swift`: singleton that owns the bed status items, show/hide/toggle state, auto-hide timers.
- `StatusIconClasses/`: `HelperStatusIcon` (base status item), `NormalStatusIcon` (bed), `RemoveStatusIcon` (optional second section, macOS 26 only).
- `NativeHiding.swift`: macOS 27 hiding. Calls the private MenuBarClientCore allow-list API through `Other/MenuBarRestriction.{h,m}`, which catches Objective-C exceptions if the API changes.
- `AppMenu.swift`: macOS 27 bed menu: lists hidden apps, reveals one and presses its icon via Accessibility.
- `SettingsView.swift`: SwiftUI settings window hosted in an AppKit `NSWindow` (agent apps have no SwiftUI `Settings` scene).
- `Constants.swift`: `Defaults` keys and small enums. `Util.swift`: bed icon images.

## Two hiding paths
`NativeHiding.isNeeded` (macOS 27+) picks the path.
- macOS 26: classic Dozer trick. A bed status item grows to 10,000 pt and pushes items to its left off screen. Two or three bed icons; position on screen decides which is which.
- macOS 27: the length trick no longer works. One bed icon; the user picks apps in Settings, and macOS is told to show every running app except those.
Any change to `BedIcons` or the status icon classes must keep both paths working.

## Rules
- Bundle id stays `com.mortennn.Dozer` so Dozer users keep their settings. `Defaults` key strings (including the misspelled ones) must not change for the same reason.
- New source files start with the MPL 2.0 header used in every existing file.
- `ponytail:` comments mark known, deliberate shortcuts and their limit.
- Dependencies are SPM packages in `project.yml`: Defaults, LaunchAtLogin-Modern, MASShortcut (pinned to a revision).

## Notes and learnings
Record non-obvious findings in `docs/learnings.md` (one short entry each). Longer write-ups, plans and reviews go in `docs/notes/YYYY-MM-DD-topic.md`. Read `docs/learnings.md` before touching menu bar hiding.

Project skills in `.claude/skills/`: `install-app` (after code changes), `update-learnings` (end of a task that taught something), `update-readme` (after user-visible changes), `connect-developer-id` (signing).
