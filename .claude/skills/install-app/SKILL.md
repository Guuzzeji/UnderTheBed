---
name: install-app
description: Build a Release copy of UnderTheBed, replace /Applications/UnderTheBed.app with it, relaunch it, and test or drive the app. Use after any code change that should be tried in the real app, or when the user says "install", "deploy locally", "update the app", "try it" or "run the new build".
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

## Try it before handing over
Try what changed yourself. Do not leave the first test to the user.
- Bean and his box of apps: rest the pointer at the top center of the screen, then click. Settings: open UnderTheBed again.
- Capture only that window: `screencapture -x -o -l <window number>`. If anything moves, record it and check the frames.
- Start the app with `open`, never its binary from the shell: that borrows the terminal's Accessibility permission and hides a missing one.
- Use a throwaway app for restart tests. Put settings and the pointer back afterwards.

Then tell the user what you tested and what you did not.

## Permissions after reinstalling
With the default ad hoc signing, every build has a new code signature, so macOS forgets the Accessibility permission. If clicking an app in Bean's box no longer opens its menu, open the right page for the user:
```shell
open "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility"
```
On macOS 27.3 that page is called "System & App Protection Override". The user removes UnderTheBed with − if it is listed, then adds `/Applications/UnderTheBed.app` with +. Never grant it for them. Signing with their own identity (the `connect-developer-id` skill) keeps the permission across builds.
