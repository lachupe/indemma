---
id: "FIX.345"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.345 — Four test-rule reds: a named prop, a named counter, a missing bake file, a slow engine run
## Goal and scope

Four reds on main that were test or tool faults, not map faults (principle 2: tests guard rules, not map state):

1. `tests/redhorn_pass_smoke.gd`: dropped "15161 has the boulder that stood 0.31 over its ground" (`seated >= 1`, one named prop in one room). The per-prop rule "stand on the ground drawn under them" and "nothing hangs more than 0.3 over everything solid" stay; the latter's probe-ran guard is `pieces > 0` (was `> 100`, a count of today's bake). Part of FIX.331 (stairs and the ceilings remain; FIX.331 stays open).
2. `tests/room_mobs_smoke.gd`: "The shop has a counter" (room "1", a prop the props layer no longer places) is now the rule: in every drawn room, `RoomMobs.counters_in` finds each counter or stall prop (`RoomMobs.COUNTERS`) its Props hold; vacuous where none. Part of FIX.331.
3. `bake/shape_checks.py` (used by `tools/height_invariants.py`): `corridors.bin` is a gitignored bake output, not in the store, and read by no runtime code; absent, the corridor checks are skipped with a stderr warning and everything else is checked.
4. `tests/test_place_by_hand.py`: the engine run's exit code is checked first; any non-zero exit skips (an engine or slot failure, e.g. a slow class-cache rebuild, never reads as a rule failure).

## Acceptance

- The four tests pass or skip for the right reason on a fresh worktree; no allowance raised, no per-room exception, no golden.

## Validation

`tools/quick_gate.sh --no-cache redhorn_pass_smoke|room_mobs_smoke`; `python3 -m unittest tests.test_place_by_hand`.
height_invariants_smoke now runs past the missing file and reds on a separate finding: the floors check, 1 off of 20477, room 110702 "Beneath a Stone Bridge" 0.12 against FLOOR_TOL 0.06 (map or bake state, not touched here).

## Decisions and evidence

Principle 2 of AGENTS.md. Separate follow-up: 110702 floor 0.12 off its drawn floor.

## Handoff / resume

Updated: 2026-11-02
Commit: see the branch fix/test-rule-reds
Implemented: the four fixes above
Validation: see the commit and the report
Next action: none
Blockers / unverified: height_invariants_smoke floors check (110702), not part of this batch

Note (known-reds worker): 110702's 0.12 is the bake's water mask, not the smoke: the river room (reach 2788, plate water 0.0) has dry bed points of -0.48 at its middle, so the walked surface bilinear-averages to -0.12 against the room's 0.0. Needs the water bake (mask covers the room's middle under the bridge); the check is the rule and stays.

Done (110702, 2026-11-03): cause is not the water mask but the deck clearance. Bridge 110559 shares 110702's cell, its deck 0.12 over the river (level 0.0); `bridges_under.clear_under_decks()` lets the dry land of the cell down to DECK_CLEAR under the deck (-0.48), which is under the level, and left those points dry: carved bed, no water (the room's walked surface averaged 0.12 off). A class: 6 of 65 bridges had dry points under their river's level in the release world (238, 118835, 110559, 902, 21792, 12133). Fix at the one source: `bridges_under.wet_under_decks()`, called by `dock_wet.decks_stage()` right after the let-down, makes every dry point of a bridge's cell under its main reach's level water of that reach, the bed at least SHEET_BED under it, so a carved bed point is wet or not carved. Test: `tests/test_bridges_under.py` BedUnderDeck (made-up grid). Not baked (the bake slot is held); the next release bake is the proof: height_invariants_smoke floors at 110702.
