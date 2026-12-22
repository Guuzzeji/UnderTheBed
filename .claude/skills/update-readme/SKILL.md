---
name: update-readme
description: Update README.md (and the CHANGELOG.md UnderTheBed section) after user-visible changes, such as a new feature, setting, menu item, icon or look, a change in behavior or requirements, or new build commands. Uses the unslop skill's copy rules so the writing stays short and readable. Use after such a change lands, or when the user says "update the readme", "document this feature" or "the readme is out of date".
---

# Update the README

README.md is for people who install or build UnderTheBed. It says what the app does, how to use it, and how to build it. Code details go in `CLAUDE.md` and `docs/`, not the README.

## 1. Find what changed for users
```shell
base=$(git log -1 --format=%H -- README.md)
git log --oneline "$base"..HEAD
git diff --stat "$base"..HEAD -- UnderTheBed project.yml Makefile
```
Also include uncommitted work from the current task. From these changes, list only what a user can see or do differently:
- new or removed features, settings, menu items or shortcuts
- visual changes: the icon, menus, the Settings window
- behavior that differs between macOS 26 and macOS 27
- requirements (minimum macOS, permissions) and `make` commands

If nothing on the list affects users, say so and stop.

## 2. Edit README.md
- Update the existing section that covers each change: Build, UnderTheBed Icons, Usage, Interactions or Requirements. Add a section only when nothing fits.
- Keep the macOS 26 and macOS 27 instructions separate, since the two work differently.
- Remove text that the change made untrue.
- **Visual changes:** ask the user for a screenshot. Save it as `docs/images/<topic>.png` and link it from the README. Never invent or describe a screenshot you have not seen.
- **Do not touch the "Why" section** (the Anton quote and the table). It is the project's voice, so leave it as it is unless the user asks.

## 3. Unslop the writing
Invoke the `unslop` skill (`unslop:unslop`) and apply only its sign audit and Copy pass (section 4) to the README text you changed. The README has no layout, color or motion to redesign, so skip its direction, visual and video steps, and do not stop to ask for a design direction. In practice:
- Lead with what the user does or gets. One idea per sentence; cut words that add nothing.
- Use plain words. No hype words like seamless, powerful or effortless, and no exclamation marks.
- No new emoji. The existing emoji section headings may stay.
- No claims that can't be checked.

If `unslop` is not installed, apply the four rules above.

## 4. CHANGELOG
Add one line per user-visible change to the `## UnderTheBed` section at the top of `CHANGELOG.md`, in the same plain style.

## 5. Finish
Show the user the README diff. Commit it with the feature, or on its own as `docs: update README for <change>`.
