---
name: install-app
description: Build a Release copy of BeanUnderTheBed, replace /Applications/BeanUnderTheBed.app with it, and relaunch it. Use after any code change that should be tried in the real app, or when the user says "install", "deploy locally", "update the app", "try it" or "run the new build".
---

# Install BeanUnderTheBed into /Applications

Run from the repo root:

```shell
make install
```

`make install` does, in order:
1. Builds Release into `build/`. On a build error, stop and report it. `/Applications` is left untouched.
2. Quits the running BeanUnderTheBed and waits until it exits.
3. Deletes `/Applications/BeanUnderTheBed.app` and copies the new build there.
4. Launches `/Applications/BeanUnderTheBed.app`.

xcodebuild also prints DVTCoreDevice and CoreSimulator plug-in errors. These are noise. Only `error:` lines from the sources or a non-zero exit mean failure.

## Check it worked
```shell
pgrep -lx BeanUnderTheBed
ps -o comm= -p "$(pgrep -x BeanUnderTheBed)"   # expect /Applications/BeanUnderTheBed.app/...
plutil -p /Applications/BeanUnderTheBed.app/Contents/Info.plist | grep -E 'CFBundle(ShortVersionString|Version)"'
```
Then ask the user to check by hand what changed: Bean (point at the top center of the screen), his box of apps, and the Settings window (open BeanUnderTheBed again).

## Permissions after reinstalling
With the default ad hoc signing, every build has a new code signature, so macOS forgets the Accessibility permission. Tell the user to turn BeanUnderTheBed off and on again in System Settings → Privacy & Security → Accessibility if clicking an app in Bean's box no longer opens its menu. Signing with a Developer ID (the `connect-developer-id` skill) keeps the permission across builds.
