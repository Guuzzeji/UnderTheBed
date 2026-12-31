# UnderTheBed

macOS menu bar app that hides other apps' menu bar icons. Originally based on Dozer. Swift + one Objective-C shim, AppKit with a SwiftUI settings window. Requires macOS 27.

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
- `BedIcons.swift`: singleton that owns the bed status item, show/hide/toggle, auto-hide timers, and observes the `Defaults` keys that settings write.
- `NativeHiding.swift`: does the hiding. Calls the private MenuBarClientCore allow-list API through `Other/MenuBarRestriction.{h,m}`, which catches Objective-C exceptions if the API changes.
- `AppMenu.swift`: the bed menu: lists hidden apps, reveals one and presses its icon via Accessibility.
- `SettingsView.swift`: SwiftUI settings window hosted in an AppKit `NSWindow` (agent apps have no SwiftUI `Settings` scene).
- `Constants.swift`: `Defaults` keys and app info.

## How hiding works
macOS 27 ignores the old Dozer trick (a 10,000 pt status item that pushes other items off screen). `NativeHiding` instead gives macOS an allow-list: every running app except the hidden ones. One bed icon; its menu (`AppMenu`) lists hidden apps. macOS 26 support was removed on purpose; don't add OS version checks back.

## Rules
- Bundle id is `com.guuzzeji.UnderTheBed`. Renaming a `Defaults` key string resets that setting for existing users.
- New source files start with the MPL 2.0 header used in every existing file.
- `ponytail:` comments mark known, deliberate shortcuts and their limit.
- Dependencies are SPM packages in `project.yml`: Defaults, LaunchAtLogin-Modern, MASShortcut (pinned to a revision).

## Notes and learnings
Record non-obvious findings in `docs/learnings.md` (one short entry each). Longer write-ups, plans and reviews go in `docs/notes/YYYY-MM-DD-topic.md`. Read `docs/learnings.md` before touching menu bar hiding.

Project skills in `.claude/skills/`: `install-app` (after code changes), `update-learnings` (end of a task that taught something), `update-readme` (after user-visible changes), `connect-developer-id` (signing).

## Factory workers
- Factory workers never commit, push, or rewrite git history. The factory commits.
- Factory workers never run `make install`, `make run`, `make release`, `make open`, `brew bundle`, or the `install-app` / `connect-developer-id` skills, and never start UnderTheBed or write to `/Applications`. Nobody is there to look at the app.
- Factory workers have no internet: do not add SPM packages, `brew` entries, or anything else that needs a download. Use only what `project.yml` and `Brewfile` already list.
- Whether hiding actually works, or how the menu bar looks, can only be judged by the owner on a real macOS 27 desktop. Do not claim it works because a build passed.
- A worker's checks must stay hermetic: nothing that needs the user's Accessibility permission, a login session, or the user's own `Defaults` values.
