---
id: "FIX.1052"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0d1619fcee07 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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
Cause: space:high-in-a-tree is a miniature whose claimed cells stand at its own level; a click on its footprint meets the ground at storey 0, where MapLayout.spaces_over() finds no space, so the pick fell to the ground room 118054. Probe 2026-12-10: drawn room 118054, zcell 0, over=[].

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/map-reds-1210
Implemented: RectIndex.spaces_at(): the spaces claimed at the cell plus the frame's spaces whose footprint holds the point; pick() asks those (a footprint picks its front, pick_in_spaces's own rule).
Validation: the test named in the title fails on a clean main worktree; same checks word for word on perf/far-ring (PERF.43 Handoff).
Next action: confirm in the batch run; hand over with the batch bake.
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (0d1619fcee 2026-12-10 A click on a space's footprint picks the space, whatever storey its ce); not re-verified by picture.
