# Consolidated EGM review: Dozer macOS 27 modernization plan

Target: /Users/guzzji/.claude/plans/full-buzzing-hamming.md (draft version). Mode: consolidated (Stages 5-9, uninterrupted). FeatureRange 1-11, DetailedRange 12-118 of the draft. Per-stage reports could not be written during the read-only plan session; their findings are consolidated below and were applied to the final plan.

Stage verdicts: Stage 5 approve with revisions; Stage 6 three Majors; Stage 7 one Blocker (no alternatives considered); Stage 8 plan over-scoped, cut rather than add; Stage 9 not ready (two Blockers: Dozer.xib constraints, RemoveStatusIcon.swift missing from rename).

## Traceability matrix
- 🔴 **Sparkle removal broke `Dozer.xib` constraints** (raised in Stage 5, Stage 9 implementation readiness, Stage 9 codebase details, and Stage 9 style). Now handled by hiding the controls in code; no XIB edits.
- 🔴 **`RemoveStatusIcon.swift:23` was missing from the Settings rename** (Stage 5, Stage 9 implementation readiness, Stage 9 codebase details). Moot: the rename was dropped by pinning Preferences 2.x.
- 🔴 **No alternatives considered** (Stage 7 design and structural). Added a "Rejected:" line to each entry in Decisions.
- 🟡 **The spike came last** (Stage 5, Stage 6, Stage 7, Stage 8, Stage 9 implementation readiness). Moved to Phase 0 and run against the upstream binary.
- 🟡 **The upgrade churn went against "smallest diff"** (Stage 5, Stage 8). Current majors are now pinned, with a fallback.
- 🟡 **Phase 2 (the heuristic fix) offered several options and left the choice open** (Stage 5, Stage 8, Stage 9 implementation readiness, Stage 9 codebase details, Stage 9 style). Now one rule (`level == 25` plus a range relative to the item), behind a measurement gate with a stop condition.
- 🟡 **The x == 0 crash path** (Stage 5, Stage 9 codebase details). Fixed with the identity removal; listed in Risks.
- 🟡 **The deprecation, lint and housekeeping work was out of scope for this goal** (Stage 5, Stage 8). Moved to non-goals.
- 🟡 **Risks, Goals, the "works" definition, the two-icon model, the bundle ID, and the file list were missing** (Stage 6, Stage 7, Stage 9). Each is now its own section.
- 🟡 **Steps 1–3 could not be built on their own** (Stage 9 implementation readiness, Stage 9 codebase details). Now merged into Phase 1 with a single checkpoint.
- 🟢 Rejected:
  - A separate Proposed Architecture section, because nothing architectural changes (Stage 8).
  - Leaving `ASSETCATALOG_COMPILER_APPICON_NAME` and `CFBundleIconFile` untouched, because they built before.
- 🟢 Fixed:
  - The deployment target is set in one place.
  - The wording, the "Settings" naming and the vague phrases flagged by Stage 7 and Stage 9 style.
