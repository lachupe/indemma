---
id: "FIX.725"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.795"
landed: "79f450773333 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.725 — stairs_smoke red on main: ways up in tunnels and caverns reach about 5, not a storey (105740, 105370, 100835)
## Goal and scope

tests/stairs_smoke.gd is red on main (seen 2026-11-30 night, on main and on fix/opening-dark-715 alike) for three ways up under rock
whose drawn top stands about 5 over their bottom, not a storey (4.6):

- 105740 End of a Small Tunnel, climb up, TUNNEL: top 5.02, bottom 0.52; also drawn outside its footprint.
- 105370 Humid Pit, hole up, TUNNEL: top 5.23, bottom 0.73.
- 100835 Small Cavern, tree up, CAVERN: top 5.08, bottom 0.58; also drawn outside its footprint.

Each bottom stands about half a unit over its floor (0.52 to 0.73), so the whole way is lifted, as if laid on a raised cave floor.
FIX.177 (done) was an older red on 100835 (its slope down: no way built). The other red the same night, door_ways_down_smoke's
"12926's trapdoor opens", is FIX.430's (open, its verification failed 2026-11-27).

## Acceptance

- stairs_smoke green on main: every way up under rock reaches its storey from its room's floor, inside its footprint.
- The fix at the source (the floor the way is laid from, or the footprint), never a tolerance or a room list.

## Validation

`tools/godot_slot.sh ./run.sh --headless --script tests/stairs_smoke.gd -- --map=$(tools/store_paths.py map)`; quick gate.

## Decisions and evidence

- Filed by Cities Icons, 2026-11-30, at the Coordinator's ask while gating FIX.715 (both reds shared with main, not FIX.715's).

## Handoff / resume

Updated: 2026-12-02 CET
Commit: fix/stairs-lift-725
Implemented: the cause, measured on main 925d2c9e6 (stairs_smoke still red for the three): the game sets a way on the drawn ground
over its footprint (RoomWaysBuilder.way_floor(), sunk() for ways up on fine ground) and keeps its full storey height; the cave shell's
ground rose there to meet the wall (mesh.floor_field(): FOOT_RISE and the roll), as a way up stands against a wall, so each way stood
0.4 to 0.7 over its storey. Fix at the source: mesh.stands_flat() lays the ground level over the footprint of every way up and down of
the storey, hidden ones too (100835's way up is hidden in the bake's way_spots, a tree once found), rising again over WAY_LEVEL 1.5.
After, the ground over each of the three ways' footprints: 0.03 (FLOOR_OVER) everywhere. Rule test:
test_cave_shell_ways.WaysStandLevel (0.18 of rise without the fix).
Validation: cave shell tests; stairs_smoke after the package bake.
Next action: land with a bake; stairs_smoke on the landed world.
Blockers / unverified: 100835's "outside its footprint" (the tree's box past its footprint by 0.08 on one side) may be the tree's own
lean, not the lift: see stairs_smoke after the bake.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/stairs-lift-725
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Covered by FIX.795 (2026-12-02)

This defect is one case of root-cause ticket FIX.795, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.795's proof must cover: when FIX.795 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)
