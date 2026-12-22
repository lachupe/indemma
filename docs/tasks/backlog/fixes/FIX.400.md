---
id: "FIX.400"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.400 — Red on main: ground_diff_smoke, a ground patch redrawn after a change is missing from the changed list
## Goal and scope

`tests/ground_diff_smoke.gd` is red on main (01ae84349, run alone, uncached, 71 s, 2026-11-08); it failed the same way in the
FEAT.181 measurement earlier that day, so it is not a test-runner effect. Log: `storage/reds-main-2026-11-08/ground_diff/ground_diff_smoke.log`.

Failing check(s):

- `round 3, 100 rooms changed: every room drawn otherwise is named: 1 missed, 13148 ([P: (330.5, -167.5), S: (1.0, 1.0)]|65685aff|0|... -1.4897,0.6597 -> ...)`

Reading: After 100 rooms change, one ground patch at (330.5, -167.5) is drawn otherwise (only its slope value differs) but the diff does not name its room: a dirty mark is missed. Fix the class (which change does not mark the rooms it touches), not the one patch.

## Acceptance

- `ground_diff_smoke` green on main, with the rule it checks kept (no lowered limit or removed check without the user's word).

## Validation

`tests/run_all.sh --jobs=1 --no-cache ground_diff_smoke` on the branch, then the plain quick gate.

## Decisions and evidence

Found by the FEAT.181 follow-up session (nine map reds rerun on main, 2026-11-08); results `storage/reds-main-2026-11-08/results.txt`.

Cause: the missed room (13148, round 3) had its north road's offset fall from -1.49 to 0 because the room beside it (13149)
became the front of a space (`fronts_from`) with no room moved. RectIndex.crossing_shift() puts a road off the middle of
a side only if neither room has a space entered from it (`fronts_from`) or a model across its side (`side_doors`); then
the ways of both rooms leave at the middle. GroundDiff named such a room only for SPACES, never the rooms beside it. Now
every room whose `fronts_from` or `side_doors` entry appeared or went (side_doors added to MapLayout.diff_tables()) is named
with the rooms beside it, before and after. Check: ground_diff_smoke's synthetic part gives a road room each entry.

## Handoff / resume

Done 2026-11-09 (the coordinator, for the user): guarded by its tests, nothing to see on screen.

Landed on main 3d025462d (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: 2026-11-08 (Europe/Berlin)
Commit: see branch fix/400-ground-diff
Implemented: GroundDiff names rooms gaining/losing fronts_from or side_doors, and their neighbours; synthetic check
Validation: ground_diff_smoke green (65 s); file sizes, tiers declared; quick_gate PASSED in 88 s
Next action: none
Blockers / unverified: none
