---
id: "FIX.268"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.268"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.268 — Bake: natural faces stood straight on the cell line (one wandering face line for the planes stage's makers)
## Goal and scope

The user's standing rule: "No straight lines in nature: cliffs, sides, tops, edges: nothing natural on a cell line; the land itself is
the cliff." Seen at 7658 A Washed-out Trail (MAPEDIT.92, after FIX.267: a square pool, straight faces at its north and west edges),
FIX.115 (a ruled dark edge where a mountain trail's floor ends over lower land, Redhorn Pass 15258/15263) and FIX.121 (tall falls
outdoors: a flat-topped table with sheer straight faces). Natural faces wander off the cell line; built faces (walls, towns, built
floors, the hand's square rooms) stay straight. Links: FIX.115, FIX.121, MAPEDIT.92 (and FIX.267, whose record names the L wall as
left open).

Owned paths: `bake/face_line.py` (new), `bake/straight_faces.py` (new), `bake/planes_region.py`
(`face_bands_step`, `side_strips_step`), `tools/massifs.py` (`lay`, `lay_step`), `tools/word_cliffs.py` (`lay`, `lay_on`),
`tools/land_features.py`, `tools/planes_faces.py` (`carve_and_fill`: the closing, the discs' labels), `bake/verify.py`,
`tests/test_face_line.py`, `docs/current/bake-pipeline.md`.

## Cause

Every maker of a natural face in the planes stage laid it on the cell line, with at most a wobble under the grid's resolution:

- `bake/planes_region.py` `face_bands_step()`: `tt = (sdh - sdl) / 2.0` -- the band's top on the bisector of the two stand
  areas, which for two rooms side by side is the cell line; no wander at all.
- `tools/massifs.py` `lay_step()` (up/down steps, FEAT.74): `wob = STEP_WOBBLE * 2.0 * (value_noise(...) - 0.5)`, `s_ = dist + wob`,
  STEP_WOBBLE 2.5; `lay()` (massifs' plateaus): WOBBLE 3.5 per room, the line between two rooms at half the difference of two noises.
- `tools/word_cliffs.py` `lay()`: WOBBLE 2.5; `planes_region.side_strips_step()`: `pf.SIDE_WOBBLE` 1.2; `tools/land_features.py`:
  WOBBLE 1.2.
- value noise has a spread of 0.2, so 2.5 units of it stand about a unit off the line, and a cell line lies a unit from the fine
  points either side of it (UNIT 2): the face kept the cell line's two points over half to three quarters of its length.

And at 7658: `planes_faces.carve_and_fill()` closed the label ("a dry point with water on both sides within CLOSE_REACH joins the
water") across the strip between the pool (7658, its own water body at 71.5) and the river below it (7713/7715, 63.5-64.1): the river's
level ran up to the pool's held core and stood a straight wall on its core box; the pool's middle disc points were labelled the lowest
water beside them (the river's).

## The rule

One natural face line, `bake/face_line.py`: a meander over the world (`warp(xs, zs)`: east and north offsets in units, a function
of the point alone), WANDER 3.5 units (less up to 40 % by a slow noise), a bay and back every LENGTH 40 units, its phase pushed by a
slow noise that never stops it (bays 27 to 80 units long). `toward(xs, zs, letter)` is the line's offset out of a room's side; the
room across reads the opposite sign, the side round a corner reads the same field, so the two rooms of a side, two tiles and the
corners agree. Every natural face maker stands its face on it: the face band's top (`bounded()` within the gap the band leaves
between the two stand areas, so it never enters a core; a face beside a built room keeps the bisector), the side strips' foot
(built rooms: none), the up/down steps' cut, the massifs' plateau parting (each natural rect read at the warped point; square/nested
rooms not), the word cliffs' foot (shallower bays, `SHARES` 1.0/0.6/0.35, where the whole would stand a blade), the land features'
feet and corners. The river's closing joins no dry strip between waters FACE_DROP (2.4) or more apart; a water room's middle disc is
labelled its own water.

## Acceptance

- No natural face between two rooms runs on a cell line for a cell's whole side (8 points, 16 units): `world_bake.py --verify`
  (`bake/straight_faces.py`). A meander crosses the cell line's two points within five points (tests.test_face_line), so a run of
  eight is a face laid on the line.
- 7658: the pool at 71.5 on its core (70.8 bed), its north and west falling to the river as a bank over 3-4 points (70.8 -> 69 -> 67
  -> 64), no wall on the core box.
- Word cliffs cut as many sides as before (main 273 cut, 34 skipped as blades; branch: see the handoff).

## Validation

`python3 -m unittest tests.test_face_line` (the line: one field, bounded, never a cell's run on the line where the old wobble ran
hundreds; bounded(); the check fails a cliff on the cell line, passes it on the face line, leaves a built wall and a slope alone);
`tests.test_word_cliffs tests.test_massifs tests.test_updown_steps tests.test_land_features` unchanged. Release trials main vs branch,
compare.py, --verify, captures and the map tier: the handoff.

## Decisions and evidence

- Measure (`bake/straight_faces.py` on the shipped world 2026-10-24, = main's trial): natural creases (a step of 2.4 or more standing
  1.5 over the steps beside it) running 8 points or more on a cell line: 158 (87 between rooms, 66 toward open land, 5 at water),
  against 10 a line on the seven lines inside the cells. By the stage that made them (stage snapshots of the release run): up/down
  steps and massifs 71, the surface's stamp 31 (kept by the planes stage), word cliffs 27, the tiles 26, the end 3.
- Not changed (listed by the check, not failing): faces toward open land (a natural room beside a cell no room holds, 66 -> 23 on the
  branch): the surface's FACED edge where the land beside a room stands far over or under its floor, laid on the room's rect before
  the planes stage (FIX.121 item 3: "which needs the land's own line there"); and faces at water (a fall's lip on its reaches' line, a
  flume's sheet ending on the cell line: bake/pits.py's straight banks). Each is another maker (the surface's stamp, water_bake's
  steps); face_line is the line for them when they are taken up.
- Rejected: a noise round the line with a bigger amplitude (value noise of 4.5 shaped by tanh): it lingers near the line where the
  noise lingers near its middle (a cell's run once in 1,600 points); bays of 16 and 28 units (slopes 1.8 and 0.9) stepped a point a
  row, the word cliffs' blade check skipped 97 sides (main 34).

Closed 2026-10-25 by test: world_bake.py --verify straight_faces check (no natural face runs a cell's whole side on a cell line), release bake verify ok at 7574f6012, map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-24 (Europe), round 2 (the coordinator: both map-tier reds fixed at their source)
Commit: branch fix/cliff-lines (the SHA is in the report to the coordinator)
Implemented: face_line.py and its use in the six makers; the closing and the discs' labels in carve_and_fill; the check in --verify;
tests.test_face_line; bake-pipeline.md; height_invariants_smoke measures a trial bake (MUME_WORLD_FINE) in release mode. Round 2:
ring 0's Adaptive tiles cut the ring of quads round each cut quad 4x4 too (`GroundHeight.quad_refined()`, one rule for
`Ring0Tiles.tile_cuts()` and `drawn_tiled()`; performance.md's "Open" cure); `MapProps.seat()` reads a prop's footprint on its own
axes (SEAT_EDGE 0.9 of each half) and a stone beds up to 0.9 of its height (was 0.6) to its low side's ground.
Validation: release trials (`bake/release.sh --run --no-push --snapshots --out`), main from a clean origin/main worktree (e0defd200)
and the branch, both exit 0. The branch's --verify on both: main FAILS only on the new check (87 natural faces between rooms a cell long
on a cell line; 66 toward open land, 5 at water listed), the branch passes (0; 23 toward open land, 2 at water). compare.py: 16-17 of
24 files differ; the branch's planes stage on main's own pre-planes snapshot gives the same grid differences, so every difference is the
planes stage's: 71,074 points over 0.5 (20,959 over 2, max 31.8), 95 % of those over 2 within 6 points of a face; word cliffs cut 281
sides (main 273), 32 skipped as blades (34); 101623 A Flat Marsh lost its one-point puddle. Round 2 on the branch's trial world:
float_smoke tiled 3954 -> 2046 of 97140 off (2.1 %, held 3.1 %; the untiled 2046), redhorn_pass_smoke green (15161's boulder bedded),
props_smoke, figures_ground_smoke, placement_contract_smoke, ring0_tiles_smoke, ground_height/field, walk_ground, height_invariants
green; the map tier again on the branch trial world: 140 of 140 green. Ring 0's square (169 tiles, vertices counted from Ring0Tiles.tile_arrays() on the trial's
cuts): 7014 80.9 k -> 101.4 k, Redhorn 15258 85.4 k -> 116.1 k, Broken Trail 8444 90.1 k -> 127.4 k, 7658 81.5 k -> 106.1 k.
Captures: `storage/tmp/cliff-lines/captures/{main,branch}/` (before round 2's client changes). quick_gate PASSED.
Next action: the coordinator lands with a release bake; the user looks at 7658, the Redhorn Pass and a hill step (8731).
Blockers / unverified: the faces toward open land and at water; the play view at 7658 walked live; frame times of the larger ring 0
not measured (frame_cost_probe's Mobile run on the NVIDIA desktop counted the lattice alone, 70,473 vertices at both places: its
tiles saw no cuts); the map tier not run whole on main's trial.
Proposed TODO / changelog text: FIX.268: natural faces in the bake's planes stage stand on one wandering line (bake/face_line.py) instead
of the cell line: faces between rooms, steps, massifs, word cliffs and side strips; 7658's pool keeps a bank to the river below;
--verify fails on a natural face between rooms running a cell's side on its line; the Adaptive ring 0 cuts the quads round a cut
4x4 too, and stones bed into steep banks.
