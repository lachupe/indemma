---
id: "FIX.987"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a24ec728928f 2026-12-08"
asked_user: "2026-12-08 a24ec728928f e6c531803c2e9392 the user decided 2026-12-08 evening: \"I can refresh the page, no need to wait for pictures.\""
closed: "2026-12-12"
---

# FIX.987 — Ladders' tops stored on an older ground: the bake plans the ways' stages before the world bake rewrites the fine ground (float_smoke red since 976cdc6f73)
## Goal and scope

float_smoke has been red on main since 976cdc6f73 (2026-12-04), and still is on d804d216cc: "every drawn end stands on
GroundHeight.at() within 0.1: drawn_off 2: exit|8589|8590 +0.11, exit|111427|111428 -0.73". Both are ground ways drawn as
ladders up a cliff face: Deep Valley 8589 up to Angmarian Trail 8590, and Mountain Pass beneath Two Peaks 111427 down to
Rising Mountain Pass 111428. A ladder's top stands 0.11 above the land there, or 0.73 inside the land (the cliff top rises
behind the face).

Not a drifted check, not the game's drawing: the STORED way's stages (the baked ways the game reads through
RoomLayout.placed_ways()) were computed on an older ground than the one the game loads. Owned paths: the bake's step order
(the ways step against the world bake's fine ground); GroundWays.land_stages() itself is right.

Fact and owner: the ways' stages (src/shared/map/height/ground_ways.gd land_stages(); the bake's ways step writes them).

## Acceptance

- float_smoke's drawn_off is 0 on a fresh bake, with no change to the check or its 0.1 tolerance.
- The ways' stored stages and profiles are computed on the ground the game loads (the last writer of the fine ground runs before
  the ways are planned, or the ways are planned again after it).

## Validation

float_smoke on the bake's world; the probe below again shows stored = recomputed.

## Decisions and evidence

- Probe (arch worker, 2026-12-07, main d804d216cc, a throwaway script; nothing kept): for each way the room ends (edge point,
  meet_floor, end_of) and the profile's two ends stand on the ground (dy 0.000). Only the last stage's top is off:
  - 8589|8590 (ladder up, builder 8589): stored top (7125.754, 109.782, 747.246) dy +0.110; land_stages() again on the loaded
    ground: top (7125.726, 109.670, 747.275) dy 0.000.
  - 111427|111428 (ladder down, builder 111428): stored top (9479.326, 21.906, 1255.564) dy -0.734; again: (9479.326, 22.641,
    1255.564) dy 0.000; GroundWays.plan() run now gives the same.
- land_stages() sets each top as ground.at(top) when it runs, so the stored ground there was 109.78 and 21.91 where the
  loaded one is 109.67 and 22.64: the ground changed after the ways were planned.
- Likely order (storage bake-model/switch/BAKE-CLOCKS-nochange1207.md): the ways are planned in step [6] (Godot: edges on
  land, shell rooms, ways) on step [5]'s land. Step [7], the world bake, then solves, stamps the fine field and writes the
  fine ground again (write_fine). Not checked: which writer in step [7] moved these two cliff tops (the notch, the story,
  frame_land from the 976cdc6f73 merge).
- For the Bake reshaping coordinator: an order decision (the ways after the last fine-ground writer, or a ways pass after
  step [7]), not a test change.
- Three facts (arch worker, 2026-12-07 evening, main's world pack world-451cbdae; Python, no Godot). The sampler is
  bake/shape_checks.py sample_drawn_many() with cuts.bin, which gives the Godot values at the two tops (109.6703, 22.6406):
  1. Order, not a store fault: step [6] is a fresh Godot run with no store. 612 of 614 ground ways on the land match the shipped
     ground within 0.004 (profile and stages); only the two below are off.
  2. What moved the ground there: the ledge notch of step [7]. ledges.json holds a course for both pairs (8589|8590 starts at the
     ladder's foot, 7128.159 101.938 744.842; 111427|111428 too).
     The root: all 46 shipped ledges ship in ways.json.gz as ladders, chosen_by "no shipped ledge", and no world pack read back to
     2026-12-05 holds a ledge piece. The chain:
     - stage 1 runs without --ledges, so it writes an empty ledges.json (tools/world_bake.py ~1235-1244), which the game reads as
       "shipped";
     - bake/steps/bake_ways.gd:48-52 plans the courses (LedgeInput.write), then sets plan_ledges = false and records the ways on that
       land;
     - src/shared/map/height/ground_ways.gd:576-588 then finds no key, so the piece is a ladder.
     Step [7] notches all 46 courses: 46 notches with a ladder in each, and no ledge drawn. Not established: why float_smoke turned
     red only at 976cdc6f73 (a ladder end is off only where it falls inside its notch).
  3. Size: 769 ground ways, 614 on the land, 511 with stages, 1104 stage ground points. Off by more than 0.01: 3 (8589 top +0.110,
     111427 top -0.734, 111427 foot -0.039); profiles off: the same two ways only. No step-[7] reader uses a ground way's profile or
     stages:
     - way_records.take_in (ring gates), shell_spots (skips ground ends);
     - the side stage reads the "sides" rows' windows (side_compose.py:197, side_pieces.py:528/1850);
     - the planes stage reads front_stairs.json (planes_faces_stage.py:328); the notch reads --ledges (surface_bake.py:713).
  Waits for the Bake reshaping coordinator's ruling: fix the ledge choice in step [6], seat the ways again after [7], or both.

- Ruled 2026-12-07 (the Bake reshaping coordinator, FIX.987 with FIX.533): one owner on the land the game loads. The bake decides
  every ground way, ledge or ladder, and where each stage stands, after the last ground write, with the functions that decide it
  today; the game reads the record. Cost accepted: one more whole-map Godot load. No trial bake: the package's bake is the measure.
- Regression: landing 8e3eb478ae (2026-12-02 21:38, land/w4, fix/way-records-795) was the first world pack with ways.json.gz. From it
  every pack has 0 ledges and 109-111 "no shipped ledge"; before it the game decided at load from ledges.json (54-55 courses).
- Built (fix/ground-ways-seated):
  - tools/world_bake.py: without --ledges no ledges.json and no twin (absent = not decided).
  - bake/steps/bake_ways.gd --seat=ground: records() again on the world folder after the notch.
  - bake/way_records.py seat_ground() puts its ground ends and the twin in place.
  - bake/release.sh and bake/recipe.py: step 8, before found land.
  - bake/tools/verify.py ground_ways (data/count_bands.json); docs/contracts/facts.json way.ground.
- Dry run (arch worker, 2026-12-07, on a copy of main's world-451cbdae, no bake): the pass took 45 s (24 s inside the Godot run).
  - It seated 1415 ground ends: ladder 962, rope_ladder 36, slope 111, stairs 306.
  - Ledges drawn 10 (543|744, 5001|5002, 6416|6458, 7065|7505, 16490|16491, 98696|98712, 104637|104656, 110946|110997, 111907|111925,
    121032|121196); 36 ladders "notch lost".
  - 0 stage or lane points off the land by more than 0.01 (8589|8590, 111427|111428 and 15237|15242 are ladders on the ground).
  - verify ground_ways: ok there, FAIL on main's world as shipped.
- Left outside this slice: the 47th course, 8695|8749, is a steep path's climb (a compass exit). PathClimbPieces plans it at load through
  GroundWays.between() on the land the game loads: drawn right, but decided by the client. Moving the path climbs into a record is
  its own slice.

## Handoff / resume

Updated: 2026-12-07 CET (arch worker)
Commit: fix/ground-ways-seated
Implemented: as above.
Validation: the dry run above; tests/test_way_records_contract.py; float_smoke on the seated copy (see the hand-over).
Next action: ride the next package; its bake, verify ground_ways and float_smoke are the measure; then pictures (three returned ledges,
8589|8590 and 15237|15242 as ladders) and the read-only sizing of the 36 ladders for FIX.533.
Blockers / unverified: the path climbs' client-side decision (8695|8749), above.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (a24ec72892 2026-12-07 Ground ways seated on the final land: one pass after the world bake de); not re-verified by picture.
