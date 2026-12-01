---
id: "FIX.501"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/501-hand-lines@7e2810a31"
stage_note: "likely-fixed sweep 2026-11-27 (medium): handoff says landed/fixed and names main commit 7e2810a31"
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
