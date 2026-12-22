---
name: install-app
description: Build a Release copy of UnderTheBed, replace /Applications/UnderTheBed.app with it, and relaunch it. Use after any code change that should be tried in the real app, or when the user says "install", "deploy locally", "update the app", "try it" or "run the new build".
---

# Install UnderTheBed into /Applications

Run from the repo root:

```shell
make install
```

`make install` does, in order:
1. Builds Release into `build/`. On a build error, stop and report it. `/Applications` is left untouched.
2. Quits the running UnderTheBed and waits until it exits.
3. Deletes `/Applications/UnderTheBed.app` and copies the new build there.
4. Launches `/Applications/UnderTheBed.app`.

xcodebuild also prints DVTCoreDevice and CoreSimulator plug-in errors. These are noise. Only `error:` lines from the sources or a non-zero exit mean failure.

## Check it worked
```shell
pgrep -lx UnderTheBed
ps -o comm= -p "$(pgrep -x UnderTheBed)"   # expect /Applications/UnderTheBed.app/...
plutil -p /Applications/UnderTheBed.app/Contents/Info.plist | grep -E 'CFBundle(ShortVersionString|Version)"'
```
Then ask the user to check by hand what changed: the bed icon in the menu bar, its menu, and the Settings window (right-click the icon on macOS 26, or "Settings…" in the menu on macOS 27).

## Permissions after reinstalling
With the default ad hoc signing, every build has a new code signature, so macOS forgets the Accessibility permission. Tell the user to turn UnderTheBed off and on again in System Settings → Privacy & Security → Accessibility if the bed menu no longer opens app menus. Signing with a Developer ID (the `connect-developer-id` skill) keeps the permission across builds.
