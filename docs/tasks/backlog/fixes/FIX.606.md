---
id: "FIX.606"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 6f4e4b192 (2026-11-30) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.606 — A room with a way down gets a plate that holds its opening (HOLE_REACH + HOLE_MARGIN = 2.65 radius)
## Goal and scope

Filed from FIX.600 (decided by Fable, 2026-11-22; the user may overturn). A way down's opening and the lining under it reach
RoomGround.HOLE_REACH (2.15) round its middle, kept HOLE_MARGIN (0.5) inside the plate's rim: a 2.65 radius. Some rooms with a
way down (101063, 101262, 101445, ...) have plates of rim 2-3 that hold the opening nowhere; RoomGround.hole_on_plate() (FIX.518)
then puts the way at the plate's centre, just south of the room's middle. The plate of a room with a way down must hold its
opening: the land grows just enough to hold the opening, never huge (the user's "modest entrance, enough land" rule). Owned: the
bake's plate rims (the surface's `plates`), not hole_on_plate().

## Acceptance

- Every room with a visible way down has a plate on which RoomGround.opening_on() holds somewhere in its north half.
- tests/way_placement_smoke.gd's WARNING list (a way down in the south half on a plate that cannot hold the opening) is empty;
  then that exemption is removed and the south rule is strict again.
- No change to hole_on_plate(); plates grow no more than the opening needs.

## Validation

tests/way_placement_smoke.gd via `tools/quick_gate.sh way_placement_smoke` on the baked map (its WARNING line at 0); the
change is a bake change, so the landing bake and the map tier.

## Decisions and evidence

FIX.600 Handoff 2 (the plate wins now; the south check exempts these rooms by a derived rule and prints them as a WARNING).

## Handoff / resume

Updated: 2026-11-30 CET (B10 step a, branch caves/b10a-opening-spot; MAPEDIT.1285 14532 is its proof room)
Commit: see the branch
Implemented: the bake decides the opening spot (bake/vertical_ways.py: the rules moved from the game, one implementation shared with
tools/vertical_ways_census.py); bake/planes_region.py core_holding_opening() grows a natural room's flat core just enough for its plate to hold
the opening at that spot (OPENING_GROW_MAX 6 points a side); vertical_ways.write() (after the paint) fits what still does not hold (the
search that lived in the game) and writes surface.json plates `openings` {"down": [east, north, r]}; the game reads it (RoomGround.opening_of(),
opening_spot()); hole_on_plate()/nearest_opening() deleted; tests/test_opening_spot_contract.py (ratchet 0).
Still game-side (not mirrored): a hand's place, GroundWays, linked ways, well pairs, off_deck_way, arrange(); shell rooms (B10b); built/floor
plates (their core never moves): the final fit moves their way onto the plate or leaves it at the middle.
Validation: python tests green; Godot smokes opening_record_smoke, way_placement_smoke (synthetic part); no bake run (workers do not bake).
Next action: Coordinator preview bake, then `python3 tools/vertical_ways_census.py --world=<bake out>`: opening_off_plate "nowhere" from 791 toward 0;
then remove way_placement_smoke's plate_south exemption (acceptance 2) once the bake's WARNING list is empty.
Blockers / unverified: the growth is unproven on the real map until the preview bake.
