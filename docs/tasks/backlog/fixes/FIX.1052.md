---
id: "FIX.1052"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bug Fixes"
---

# FIX.1052 — Main red: local_spaces_smoke: pick on high-in-a-tree at 117063 lands on room 118054
## Goal and scope

tests/local_spaces_smoke.gd picks_agree: a screen point on the space high-in-a-tree picks a room outside it. Found red on a clean main while gating PERF.43 (far ring); not caused by that branch.

Fact and owner: the owner named above finds the fact with `tools/facts.py who` while fixing.

## Acceptance

- The test passes on main for the reason its check names, the check unchanged.

## Validation

`tests/run_all.sh --jobs=1 TEST` with the test named in the title, then quick_gate.

## Decisions and evidence

Failing lines, word for word:
- ERROR: At 117063, zoom 400 pitch 0.80, (384.0, 746.6667) on space:high-in-a-tree picks one of its rooms or of a space nested in it, not 118054

Proven: main 98ba11b581, test log indemma-tests-1931037 in the storage scratch folder, throwaway worktree, test alone. First seen: 2026-12-10.
Cause so far: RoomMenu.room_at_screen() picks through ground_hit() (walker.drawn_field()) then RectIndex.pick() on the layout; neither reads lids or space models.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing; filed by mume-d6 for the coordinator.
Validation: the test named in the title fails on a clean main worktree; same checks word for word on perf/far-ring (PERF.43 Handoff).
Next action: Bug Fixes reproduces with the test alone and finds the cause.
Blockers / unverified: none
