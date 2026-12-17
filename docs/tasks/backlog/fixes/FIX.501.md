---
id: "FIX.501"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "fix/501-hand-lines@7e2810a31"
stage_note: "verification 2026-12-01: failed, see the record"
---

# FIX.501 — hand_edits_hold_smoke red on main: clash 110704/110713 at 51,-87; hand positions lost for 48/18059 and 104816
## Goal and scope

`tests/hand_edits_hold_smoke.gd` goes red on main's own layers (found by the batch 1 map-edit worker's preview, 2026-11-14,
log storage/tmp/preview-batch1-fornost.log; none of them Fornost rooms):
- a clash: Shallow Shoreline 110704 and Narrow Pier 110713 share 51,-87 (with the shipped layers alone);
- hand positions newly lost for 48/18059 (the Blue Mountains stair of map-edit batch 1113) and Rope Bridge 104816.
Find why each hand line no longer holds (a later layer or rule overriding it, a space change, a key change) and fix the
cause, not the three rooms one by one.

## Acceptance

- hand_edits_hold_smoke passes on main's layers; no hand line is lost silently (the smoke names any that is).

## Validation

hand_edits_hold_smoke on a preview of main; quick_gate.

## Decisions and evidence

Seen first on the batch 1 preview (arch, 2026-11-14); the batch 3 worker was told to expect them.
2026-11-14: the first landing of the package failed at land_package step 4: stripping `was`/`queries` from 118 old specs
made it re-apply all of them with --force over today's hand layer (arrows.json still placed 99388 in the world after
batch 6 made Thorny Cavern a cave again). The old specs are now byte-identical to main and the tool ignores a `was` or
`queries` a spec states (with a note), reading every base from the layout; the package re-applies no spec.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: rerun hand_edits_hold_smoke on main, then trace each of the three
Blockers / unverified: none

Capture rooms: 110704, 110713, 18059

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: a test-red ticket (hand_edits_hold_smoke clash and lost hand positions); the pictures of 110704 show the shoreline and a pier line on water but cannot show whether 110704/110713 still share 51,-87 or whether 18059 and 104816 hold their hand positions.

Look at: hand_edits_hold_smoke result on main; pictures of 110713 beside 110704 (no overlap), the Blue Mountains stair 18059 and Rope Bridge 104816.

Pictures:

## Rerun 2026-12-03 (UI Fixes, lane 6 of the wide session)

tests/hand_edits_hold_smoke.gd on main 4d573a4ff (a fresh worktree, the shipped layers, the store's map): "hand_edits_hold_smoke: passed,
11235 checks". No clash (110704/110713 at 51,-87 gone), no newly lost hand position (48/18059, 104816 hold). The smoke is the rule and runs
in the map tier, so a return of any of the three is caught there; nothing to change in code. Log: h501-smoke.log in the storage scratch folder.
Next action: none; closed on the smoke (no picture: the verifier's UNSURE was about what a picture cannot show).
