---
id: "FIX.538"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-29"
superseded_by: "FIX.1293"
---

# FIX.538 — Remove the rock plinth under way-in pieces: the bake seats every piece, the game adds no foot
## Goal and scope

The user, 2026-11-15: "This rock plinth, when is it added? Can we get rid of it and sit the object properly instead during bake?" and
"I guess we need to add a ticket to remove the plinth code".

The plinth is the game's: ModelFooting.seat() stands a way-in piece level, reads the land under its footprint and, where the land falls
away more than FOOT_LEAST (0.5), hangs a crag of rock from the piece's base down to the lowest land (ModelFooting.add_foot(), also
LocalSpaceRoot.build_foot() and ModelFooting.knob_on_land()). A plinth always means the land under the piece was never levelled.
Pieces the bake places never get one: bake/building_fronts.py levels the land under a tower, house, hut, chapel or gate on the open land
first, and bake/mouth_land.py cuts a cave mouth's pocket.

What the game still decides for a way in (found 2026-11-15, session "entrances-all"):
- the position of every piece the bake has no row for (a hut or door at another way in, waymarks, thickets, path markers, towns and
  villages, a piece entered from inside a town or castle, a hand's footprint) and its shift onto the side line (ModelFooting.to_side());
- the level every such piece stands at, the move off water, the plinth (ModelFooting.seat(), off_water(), add_foot());
- whether a door or cave piece is set back into a face found by probing the land (ModelFooting.inset(), InlayDoor.cliff_foot());
- the heads of ways up and down at the stairwell (LocalSpaceRoot, PortalIcon.build_stair_head()/build_shaft_rim(), StoneRing);
- the size of every piece but a seated mouth's frame and a bake-stood building (PortalIcon's builders, the layout's footprint).

Scope: the bake gives EVERY way-in piece a row (where it stands, its size, the strip of land levelled or cut under it) as it does for
buildings; where it cannot it says so (tools/entrance_report.py, the warning list); the game draws the piece at its row and adds no
foot. Owned paths: bake/building_fronts.py (or a sibling stage for the small pieces), bake/mouth_land.py, src/runtime/world/
model_footing.gd, src/runtime/world/local_space_root.gd, src/runtime/world/building_front.gd.

## Acceptance

- No way-in piece on the world's land stands on a foot of rock: ModelFooting.add_foot() and LocalSpaceRoot.build_foot() are deleted
  and a contract test forbids a piece named "Foot" under a PortalIcon (ratchet 0).
- Every way in from the open land has a row in the land stage's file or a line in the warning list; none passes silently.
- No piece floats or is buried (entrances_smoke's own checks stay green on the new bake).

## Validation

Count first: tools/entrance_seating.gd lists every model with a foot (one Godot run). Then one preview bake (edges + land) with the
warning list and captures of the pieces that had a foot; entrances_smoke, placement_contract_smoke, entrance_position_smoke.

## Decisions and evidence

- Notes of the study: the coordinator's notes folder, entrances-root-causes.md (2026-11-15).
- Related: FIX.531 (position), FIX.520 (buildings stood inside their room), FEAT.224 (a setting for every instance), FEAT.272 (ways down).

## Handoff / resume

Updated: 2026-11-15 CET
Commit: none (ticket only)
Implemented: nothing yet.
Validation: none.
Next action: count the plinths (tools/entrance_seating.gd) and list which piece kinds carry them.
Blockers / unverified: none.

## State (2026-12-17, old-bugs batch 8)

- Done on main (B3 step 2c, 385efa436f): a way-in entrance model (PortalIcon.build_entrance(), ENTRANCE_META) never gets a
  foot of rock. ModelFooting.seat() skips add_foot() for it, add_foot() asserts this, and tests/test_entrance_no_foot.py
  forbids add_foot() outside model_footing.gd.
- Left: ModelFooting.add_foot() still runs for every other way-in piece the bake did not stand. These are the house, hut,
  tower, door and waymark builders (the end of seat()), cave knobs (knob_on_land()), and LocalSpaceRoot.build_foot() for
  seated `stands: room` records. Deleting them first needs a bake row for every such piece (a stage beside
  bake/planes/building_fronts.py for the small pieces, written to mouth_seats.json). That is a design across the bake and
  the game, plus a bake. The ticket stays open; its acceptance is unchanged.

## Decision (Laptop stabilization, 2026-12-20)

- Option 2: no game-only cut. Deleting add_foot()/build_foot() alone trades feet for floating pieces, and AGENTS.md principle 1 rules
  out a game foot living beside a bake seat. The bake seats first, then the foot goes, kind by kind.
- Houses, huts and towers seated from a hand `model` (and any SET_INTO kind with no BuildingFront row) belong to FIX.1293 (House Kit,
  01a290a3, told on the board 2026-12-20): add_foot() at the end of ModelFooting.seat() still seats them.
- Waymarks and small markers, cave knobs (knob_on_land()) and the hand `stands: room` seats (LocalSpaceRoot.build_foot()) go to the
  child FIX.1304: bake rows in entrance_fronts.py, ground raised under the hand seats, then the foot deleted with the forbid at 0.
- Not counted: this laptop cannot load the full map; the census of footed pieces is FIX.1304's first step on the test machine.
- FIX.538 closes when FIX.1293 and FIX.1304 have both removed their feet and tests/test_entrance_no_foot.py forbids add_foot() and a
  `Placement.FOOT` piece everywhere (ratchet 0).

## Superseded 2026-12-29 by FIX.1293

the entrance part is done (FIX.1304); the remaining feet of houses, huts and towers are FIX.1293
