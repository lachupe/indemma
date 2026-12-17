# The new solver migration (2026-10-20)

The user, 2026-10-20: "start the new solver migration here (room planes for the whole map before any land, word facts in the
room solve, the stage replacing the old solver, contracts), and keep me posted with captures of the same places."

Why: the planes-and-faces stage (tools/planes_faces_stage.py, in the release bake since 55bbfea4d) solves each 35-cell tile's
room planes on the land the old solver left, holding the rooms earlier tiles solved. So the floors depend on the bake mode
(quick and release differ in 17,603 rooms, up to 9.6: STATE-2026-10-20.md) and on the tiles' order, and a word fact between two
rooms acts only on the room that happens to be free (side facts, branch terrain/word-facts). TERRAIN-METHOD-2026-10-19.md 5.1
puts the planes first.

## Steps, each measured (the census, shape_checks, the side facts' report, the floors quick against release)

1. **Global planes.** tools/room_planes.py solves every natural room's plane (h, gx, gy) for the whole map at once, from inputs
   that do not depend on the solved land: the story solve's floors (the specs), the plate shapes, the exits (walked sides meet,
   up/down orders with the step table), the words (numbers, "blocks the way", the side facts), the hand statements and lakes
   held. A sparse least squares by conjugate gradients (no scipy), with the stage's inequality and tilt rounds. The stage's
   tiles then hold every room at its global plane and only make the land: faces, the solve, carve and fill.
2. **The word facts in it.** The side facts' orders (tools/side_facts.py) are global: no held-room asymmetry, no tile order.
3. **Quick against release.** Both modes bake the same floors (the test height_quick_world's contract), the quick bake runs the
   stage too.
4. **The wall shapes.** The free-side walls without spires, boxed-in blocks or trenches (the captures of 2026-10-20: 4735,
   7895/101142, 8667).
5. **The stage replaces the old release solve.** The old solver's quick solve only as the far field's first guess; the release
   CG, the cover cap, the blade passes go (M4, M7).
6. **Contracts.** K1-K7 (TERRAIN-METHOD 5.3) checked by the bake; the suite and the nightly; captures of the same places
   (storage/height-field/words-caps: 8294, 8302, 8436, 15235, 4735, 7895, 8667, 8582, 13674).

Then (the user's order): the feature catalogue's land features in the bake (clefts, walls, drops, ledges; the catalogue is
being built in its own session), a dressing drawer in the client (overhangs, arches, spires, crag faces, scree, ruins), then
exits, ruined walls in the open, doors and secrets, vegetation.

## Log
- **Step 1, global planes (e750dcd68, 0f4f90ee9).** tools/room_planes.py over 21,255 rooms (17,848 free, 3,407 held), 38,847
  shared sides, 1,856 inequalities: 25 rounds, 1,081 CG iterations, 16 s; every up/down order met; rooms moved from the story's
  floors p50 0.14, p99 2.27, max 9.59. **The floors of the quick and the release bake now agree: 1 room of 21,311 differs by more
  than 0.05 (0.13, 109014)**, against 17,603 rooms (up to 9.6) with the tiles' own planes. Whole map, the stage on the release base
  (desktop, storage/height-field/words; the census and shape_checks):
  | | release c0fc14bf | global planes | global + side facts |
  |---|---|---|---|
  | w3 near rooms / water fins | 1,167 / 164 | 1,160 / 176 | 2,015 / 242 |
  | steps / dips / overshoot | 70 / 27 / 6 | 67 / 30 / 6 | 73 / 51 / 7 |
  | walked cliffs / grid over grade | 20 / 73 | 19 / 72 | 24 / 76 |
  The tiles had held only their own free rooms' floors: a room held at its global plane is the tile's to write (0f4f90ee9; before
  that the land followed the planes and heights.json kept the story's floors: steps 144, overshoot 315).
- **Side facts' shapes (f54274ee1, 95af68b08).** A clearance cone over the other rooms' stand areas (1.5 a unit), a face at most a
  cell wide, a strip at most 32 units, none over water: 4735's spires (3508's "eight hundred foot slope" ramp ran three cells over
  the hilltop's rooms) gone; 7895/101142 a peaked rock, not a box; 8667 a drop, not a trench (captures pairs2). Left: the walls are
  smooth earthen hills, not rock faces (the client's cliff dressing, readings_sides.json, is not regenerated on the new land).
- **Step 3, the quick bake runs the stage** (terrain/quick-stage merged; the stamp holds room_planes.py, side_facts.py and
  readings.json). The release bake, the suite, the quick world and the nightly on the desktop: storage/height-field/full3.
- **The walls' costs (2026-10-20, the user: "do the three fixes").** A census split (storage/height-field/words/near_census2.py: the
  w3 blades near rooms on a stated feature, beyond a fact side out to three cells, or elsewhere) shows the walls' new blades are
  their own crests: the release 390 / 777, global planes 364 / 796, global + facts 1,157 / 858. A high back behind each wall (40
  units easing) made it worse (2,402, most at rooms with no fact): off. The dips (23 new, 20 at rooms whose words say a wall rises)
  were the stated room sinking: now that room is pinned (W_FACT_STAY 8), no order against a held room (151), and the order hard
  only where the story solve agrees on the way (else the soft amount alone). Whole map then: dips 31, steps 69, walked cliffs 20,
  overshoot 6, grid over grade 75, blades 1,106 on features / 847 elsewhere, fins 233.
- **full4 (f624e0334, the three fixes and the quick bake's sea-mask fix).** Whole map: dips 31, steps 69, walked cliffs 20,
  overshoot 6, w3 near rooms 1,953. The quick world agrees with the release: 7 rooms differ, at most 0.13 (109014); before the
  sea-mask fix every quick tile failed on the 1x1 mask and 17,639 rooms differed. The suite 56 red of 381 (main 52); new:
  side_kinds_smoke (crag 112931 east, a drop of 4.82 where the nook's words state cliffs up), borders_smoke (116257 side 1, 8267
  side 3: rock, no border), placement_contract_smoke (cave:mume:5892487's icon 0.06 over), ground_edges_smoke (the 3 room|foot
  ground joins now straight). The nightly 5 red of 6 (main 3): height_invariants@quick 27 plates differ (main 14,909) and 98701
  0.42 off, rooms_eye@quick not as recorded, instance_step_perf 12.4 ms (12); new ways_ends@quick (ladder 107060, rises 1.0, no
  face) and local_spaces@full (117063 picks nothing, not 117178).
- **The land features wired (8f3ab0d26, the user: on by default).** terrain/land-features 3ae8e7714 merged with its hooks patch.
- **full5 (8f3ab0d26, running detached on the desktop: storage/height-field/release_full5.sh, full5/run.out).** As full4 plus
  readings_sides.py rebuilt on the new land after the bake (full5/readings_sides.json; on full4's land it rewrote 219 of 1,857
  rooms). Then: the four suite reds and the two new nightly reds; copy full5/world and readings_sides.json into the user's
  ~/mume/mume3d-dressing (the store's world kept beside) for a look at walls, clefts and dressing together.
