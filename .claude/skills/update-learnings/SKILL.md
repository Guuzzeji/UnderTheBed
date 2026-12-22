---
name: update-learnings
description: Record what was learned during a coding task in docs/learnings.md (and CLAUDE.md or docs/notes/ when needed). Use at the end of any task that turned up something non-obvious, such as a macOS or API quirk, a build gotcha, a failed approach or a wrong assumption. Also use when the user says "update the docs", "save what we learned", "write this down" or "add a learning".
---

# Update learnings

`docs/learnings.md` holds short, durable facts that would save the next person (or agent) time. `docs/README.md` explains the layout of `docs/`.

## 1. Collect candidates
Look back over the task: the conversation, `git diff`, and recent commits (`git log -5 --stat`). A finding is worth keeping when someone would otherwise rediscover it the hard way. For example:
- macOS or framework behavior that surprised you (status items, MenuBarClientCore, Accessibility, SwiftUI in an agent app)
- a build, signing or tooling gotcha
- an approach that was tried and failed, and why
- a belief written in `CLAUDE.md` or `docs/learnings.md` that turned out to be wrong

Skip what the code or git history already says plainly, one-off debugging steps, and anything only true for this session.

## 2. Edit the files
- **`docs/learnings.md`:** add each finding under the matching `##` section (Menu bar hiding, AppKit / SwiftUI, Build), or add a section if none fits. Each entry is one bullet: a bold one-sentence fact, then one sentence on what to do about it. Update an existing entry instead of adding a near-duplicate. Delete entries that are no longer true.
- **`docs/notes/YYYY-MM-DD-topic.md`:** use for a longer investigation, plan or review worth keeping as a record. Link it from the learning entry if one exists. Notes are snapshots; never rewrite old ones.
- **`CLAUDE.md`:** update it only when commands, the code layout, the two hiding paths or the rules changed. Keep it short; details belong in `docs/`.

## 3. Write it plainly
Apply the copy rules from the `unslop` skill (`unslop:unslop`, section 4 "Copy") to the new text:
- Short sentences in plain words. One idea per sentence.
- State facts that can be checked: name the API, file, setting or macOS version.
- No hype words, no exclamation marks, no emoji.
Use only the copy rules from `unslop`. Its design direction, visual passes and video are for interfaces, not docs. If `unslop` is not installed, follow the three rules above.

## 4. Finish
Show the user the added or changed entries as a short diff summary. Commit them with the code change they came from, or in their own `docs:` commit if the code is already committed.
