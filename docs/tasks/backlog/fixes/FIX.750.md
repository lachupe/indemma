---
id: "FIX.750"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "UI Fixes (arch)"
stage: "user"
stage_note: "verified 2026-12-02: hud_lower_right_smoke passes on main (25 checks), fix landed with fix/main-reds-1201 (UI Fixes)"
proven: "2ee3a12a30ec 2026-12-02 hud_lower_right_smoke,quiet_looks_smoke"
---

# FIX.750 — hud_lower_right_smoke red on main: the notices check still reads the effects as one row (stale since ADR 0191's column)
## Goal and scope

tests/hud_lower_right_smoke.gd fails on main 0fe34d9a9 at one check, "the notices stand over the ongoing states" (the
other 24 pass). The HUD is right; the check is stale. First bad commit: bb7721449 (FEAT.412 C, ADR 0191), found by
reading, not by a run at its parent: it made `effects` the troubles' column, sized from the minimap's foot down to the
figures with its used rows at the foot, and put the notices over those rows (hud.gd layout()). The check still compared
the notices' foot with `effects.position.y + STATUS_HEIGHT`, i.e. the column's top. Found by the coordinator
(Release, 2026-11-30 22:45); it blocks the Release 5d hand-over.

## Acceptance

- The check reads the column: the notices' foot is at or above the top of the troubles' used rows (the column's foot
  when none are used).
- hud_lower_right_smoke passes on the branch.

## Validation

`./run.sh --headless --script tests/hud_lower_right_smoke.gd`; quick_gate with hud_lower_right_smoke quiet_looks_smoke.

## Decisions and evidence

- UI Fixes (arch), 2026-12-01, the user asleep: fix the test, not the layout. The layout is what ADR 0191 and the
  user's words in bb7721449 ask for ("the negative effects should go UP on the list ... aligned to the right side").

## Handoff / resume

Updated: 2026-12-01 CET
Commit: branch fix/main-reds-1201 (with FIX.751)
Implemented: the check reads the column's used rows (tests/hud_lower_right_smoke.gd)
Validation: see the branch's hand-over line
Next action: land with FIX.751, NO BAKE
Blockers / unverified: the first bad commit is from reading the diff, not a bisect run
