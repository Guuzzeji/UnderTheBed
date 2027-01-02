# UnderTheBed

macOS menu bar app that hides other apps' menu bar icons. Originally based on Dozer. Swift + one Objective-C shim, AppKit with a SwiftUI settings window. Requires macOS 27.

## Commands
```shell
make            # build Debug (generates the Xcode project if project.yml changed)
make run        # quit running copy, build Debug, launch it from build/
make install    # Release build into /Applications/UnderTheBed.app, relaunch (skill: install-app)
make release    # Release build, zipped to build/UnderTheBed.zip
make test       # unit tests
make lint       # swiftlint
make clean      # remove build/ and the generated project
```
- `project.yml` (XcodeGen) is the source of truth. `UnderTheBed.xcodeproj` is generated and git-ignored: never edit it.
- Derived data, products and SPM checkouts live in `build/`.
- Verify changes with `make test` and `make`, then `make install`, check the app yourself as the `install-app` skill says, and report what was not tested.
- Signing is ad hoc unless git-ignored `Configs/Signing.local.xcconfig` sets a signing identity (skill: connect-developer-id). Never commit signing details.
- xcodebuild prints DVTCoreDevice / CoreSimulator plug-in errors on this machine. They are Xcode noise, not build failures. The 4 `-Wundeclared-selector` warnings in `MenuBarRestriction.m` are expected (private API).

## Layout (`UnderTheBed/`)
- `AppDelegate.swift`, `Other/main.swift`: startup; binds the MASShortcut toggle.
- `HiddenIcons.swift`: singleton for show/hide/toggle and the auto-hide timers; observes the `Defaults` keys that settings write.
- `BeanNotch.swift`: Bean's window: pointer and shortcut, where it opens (`NotchFrame.swift`), restarting apps. `BeanView.swift` is what it shows.
- `BeanCat.swift`: draws Bean. `BeanMotion` is a pure function of time (tests check nothing jumps); `BeanMood` is what the pointer and app states change.
- `NativeHiding.swift`: does the hiding. Calls the private MenuBarClientCore allow-list API through `Other/MenuBarRestriction.{h,m}`, which catches Objective-C exceptions if the API changes.
- `AppActions.swift`: starts a hidden app, or reveals it and presses its icon via Accessibility.
- `SettingsView.swift`: SwiftUI settings window hosted in an AppKit `NSWindow` (agent apps have no SwiftUI `Settings` scene).
- `Constants.swift`: `Defaults` keys and app info.

## How hiding works
macOS 27 ignores the old Dozer trick (a 10,000 pt status item that pushes other items off screen). `NativeHiding` instead gives macOS an allow-list: every running app except the hidden ones. There is no status item: Bean's notch lists the hidden apps. With `macOSHidesIcons` on, the user hides icons in System Settings and `NativeHiding` does nothing. macOS 26 support was removed on purpose; don't add OS version checks back.

## Rules
- Bundle id is `com.guuzzeji.UnderTheBed`. Renaming a `Defaults` key string resets that setting for existing users.
- New source files start with the MPL 2.0 header used in every existing file.
- `ponytail:` comments mark known, deliberate shortcuts and their limit.
- Dependencies are SPM packages in `project.yml`: Defaults, LaunchAtLogin-Modern, MASShortcut (pinned to a revision).

## CI and releases (`.github/workflows/`)
- `ci.yml`: lint, tests and a Release build on every push to `master` and every pull request.
- `codeql.yml`: security scan of the Swift code, only when that code changes and weekly (`codeql-workflows.yml` scans the workflows). Builds with Xcode 26 because CodeQL can't scan Xcode 27 builds; GitHub's CodeQL default setup must stay off.
- `pr.yml`: a pull request ticks exactly one Release box in its body, and adds to `## [Unreleased]` in `CHANGELOG.md` unless the box is "none".
- `nightly.yml`: every day at 8pm Pacific, replaces the `nightly` pre-release.
- `release.yml`: run by hand. Bumps `MARKETING_VERSION` in `project.yml`, turns "Unreleased" into the new version, tags it and publishes the zip. Never bump the version yourself.
- Every build is named `UnderTheBed.zip`. `ReleaseLookup.swift` looks for that exact name.

## Notes and learnings
Record non-obvious findings in `docs/learnings.md` (one short entry each). Longer write-ups, plans and reviews go in `docs/notes/YYYY-MM-DD-topic.md`. Read `docs/learnings.md` before touching menu bar hiding.

Project skills in `.claude/skills/`: `install-app` (after code changes), `update-learnings` (end of a task that taught something), `update-readme` (after user-visible changes), `connect-developer-id` (signing).
