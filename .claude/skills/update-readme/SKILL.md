---
name: update-readme
description: Update README.md (and the CHANGELOG.md Unreleased section) after user-visible changes, such as a new feature, setting, menu item, icon or look, a change in behavior or requirements, or new build commands. Uses the unslop skill's copy rules so the writing stays short and readable. Use after such a change lands, or when the user says "update the readme", "document this feature" or "the readme is out of date".
---

# Update the README

README.md is for people who install or build BeanUnderTheBed. It says what the app does, how to use it, and how to build it. Code details go in `CLAUDE.md` and `docs/`, not the README.

## 1. Find what changed for users
```shell
base=$(git log -1 --format=%H -- README.md)
git log --oneline "$base"..HEAD
git diff --stat "$base"..HEAD -- BeanUnderTheBed project.yml Makefile
```
Also include uncommitted work from the current task. From these changes, list only what a user can see or do differently:
- new or removed features, settings, menu items or shortcuts
- visual changes: the icon, menus, the Settings window
- requirements (minimum macOS, permissions) and `make` commands

If nothing on the list affects users, say so and stop.

## 2. Edit README.md
- Update the sections that cover each change. A new feature gets a row in "At a glance", plus steps under "How to use" and a line under "Settings" if it has a setting. Add a section only when nothing fits.
- Remove text that the change made untrue.
- **Visual changes:** ask the user before capturing anything, and show them every image before it is committed. Save images in `docs/images/` and link them from the README. Never include the desktop, wallpaper, clock, date, battery, or the Hidden Apps pane (it lists the user's apps).
  - Settings window: run `open /Applications/BeanUnderTheBed.app` while it is running, find its window number with `CGWindowListCopyWindowInfo`, then run `screencapture -x -o -l <window number>`. This captures the window alone, with no shadow or desktop. The top of every tab shows the user's hidden apps, so ask first.
  - Bean demo GIF (`bean-demo.gif`): host `BeanView` in a small borderless window of a scratch program (compile `BeanCat.swift` and `BeanView.swift` into it), fill `BeanModel` with Apple apps, script `isOpen`, `pointed` and `apps`, and record that window with ScreenCaptureKit. Nothing of the user's screen or app list is in it.

## 3. Unslop the writing
Invoke the `unslop` skill (`unslop:unslop`) and apply only its sign audit and Copy pass (section 4) to the README text you changed. The README has no layout, color or motion to redesign, so skip its direction, visual and video steps, and do not stop to ask for a design direction. In practice:
- Lead with what the user does or gets. One idea per sentence; cut words that add nothing.
- Use plain words. No hype words like seamless, powerful or effortless, and no exclamation marks.
- No new emoji. The existing emoji section headings may stay.
- No claims that can't be checked.

If `unslop` is not installed, apply the four rules above.

## 4. CHANGELOG
Add one line per user-visible change to the `## [Unreleased]` section at the top of `CHANGELOG.md`, in the same plain style.

## 5. Finish
Show the user the README diff. Commit it with the feature, or on its own as `docs: update README for <change>`.
