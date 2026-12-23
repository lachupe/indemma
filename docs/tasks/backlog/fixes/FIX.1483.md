---
id: "FIX.1483"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "FIX.1483, 1462: gaps in tests, broken ground smoke"
verification: {"test": "waterfront_smoke is red with water_sides taken out of the baked records and with no ship member off storey 0; a failed made-up bake leaves no folder"}
topic_plan: "self"
fast_check: "waterfront_smoke"
deep_check: "none: test code only, the planted faults are the proof"
review: {"reviewer": "Fresh Opus reviewer for FIX.1483 and FIX.1462", "model": "opus", "day": "2026-12-23", "sha": "63cdd82a6712", "verdict": "land", "check": ["waterfront_smoke", "world_readonly_smoke"], "source": "reviewer's two reports to the session Fix 1483 1462 tests, 2026-12-23 (first a hold at 4bc7da4bfa, met)", "topic": {}, "recorded_by": "831f49c8-e68b-4b24-ac67-fa1bd734af9f"}
implementers: ["831f49c8-e68b-4b24-ac67-fa1bd734af9f", "FIX.1483, 1462: gaps in tests, broken ground smoke", "Fix 1483 1462 tests"]
stage: "handed-over"
branch: "fix/1483-1462-tests-1223@63cdd82a6712f581ae076b15a88dd73f26342e1d"
worktree: "strange-mirzakhani-3ffbf4"
stage_note: "gate passed, review land; needs the bake after tonight's"
assignment: {"session": "831f49c8-e68b-4b24-ac67-fa1bd734af9f", "name": "FIX.1483, 1462: gaps in tests, broken ground smoke", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "strange-mirzakhani-3ffbf4", "branch": "fix/1483-1462-tests-1223@63cdd82a6712f581ae076b15a88dd73f26342e1d", "started": "2026-12-23T17:43:34Z"}
---

# FIX.1483 — Three gaps in tests: the bulwarks' expected sides, a ship's lower storeys, and the made-up world's folder after a failed bake
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... Optimize, retire, find uncovered places (check bugreports from before)". Left open by that review; on 2026-12-22 the user asked for the Tests session "only wrap up and land", so nothing here is built yet.
Outcome: two rules of `tests/waterfront_smoke.gd` can no longer pass empty, and `tests/small_world.gd` leaves no folder behind after a failed bake.
Depends on: branch tools/test-review-1221 on main (13:00 package of 2026-12-22).
Constraints: ADR 0021 (rules, not map state): ask for at least one, never for today's number.

Fact and owner: none

## Acceptance

- With `water_sides` missing from the baked waterfront records the test is red. Today it is green: the expected bulwarks come from the same record the drawer reads, so none is expected and none is drawn.
- The test is red when no ship has a member off storey 0. Today the rule for the lower storeys is then empty and green.
- After a failed bake of the made-up world its `-PID` folder is gone, as `tools/lib/baked_fixture.gd` already does with its own.

## Validation

`waterfront_smoke` with each fault planted once; a test that uses `tests/small_world.gd` with a bake that fails.

## Decisions and evidence

Findings 1 to 3 of the second review of tools/test-review-1221 @ 1afca21e5d (test machine, `<storage>/test-review-1221/work/review-1222b.md`), all of the lowest rank. Read again at 76264ed361 on 2026-12-22, all three still stand:
- `check_deck` part, tests/waterfront_smoke.gd:345-352: `railed` is made of `BakedRooms.record(..., "waterfront").water_sides` and `ExitRule`. Cure: some deck and the ferry must have at least one bulwark.
- `check_ships`, tests/waterfront_smoke.gd:380-382: loops over the ship's members. Cure: count members off storey 0 and ask for at least one over all ships.
- `made()`, tests/small_world.gd:75-76: returns the error without removing `making`. Such a folder is never read as whole, so it is litter only.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: nothing
Validation: none
Next action: any worker, about three small edits and one Godot run
Blockers / unverified: none

## Independent review 2026-12-23 · 63cdd82a6712 · Fresh Opus reviewer for FIX.1483 and FIX.1462

- reviewer: Fresh Opus reviewer for FIX.1483 and FIX.1462
- model: opus
- day: 2026-12-23
- sha: 63cdd82a6712
- verdict: land
- check: waterfront_smoke, world_readonly_smoke
- source: reviewer's two reports to the session Fix 1483 1462 tests, 2026-12-23 (first a hold at 4bc7da4bfa, met)
- recorded_by: 831f49c8-e68b-4b24-ac67-fa1bd734af9f

## Note 2026-12-23

Branch fix/1483-1462-tests-1223 @ 63cdd82a67. Each fault planted once and red: water_sides missing (ships' decks and ferry), no ship room off storey 0 (waterfront_smoke, rented machine), the cleanup taken out (world_readonly_smoke, test machine, the left folder named). Unplanted all green. No bake.

## Note 2026-12-23

Correction: the landing does need a bake. ground_height.gd is an input of steps 8g and 8t (gate at 63cdd82a67), so they run again; no code under bake/ or src/shared calls ground_under(), so their output is expected to stay the same (by reading, not baked). Handed over for the bake after tonight's.

## Note 2026-12-23

Precisely: no GDScript the bake runs from bake/ or src/shared calls GroundHeight.ground_under(). The Python bake has functions of the same name (ground_choice.py, land_layout.py, space_elevation.py), which this branch does not touch and which already fall back to the floor.
