# Rules batch, worker A (land, water, cliffs): done / left / next

Branch `height/rules-land` (from `height/step4`). Review: storage `knots/review-2026-10-17.md`. Night-log numbers continue in `night-2026-10-17.md`.

## Where the separate land meshes are built today (for the coordinator's mesh decision; nothing here changed by me)

- Near/far terrain: `src/runtime/world/world_terrain.gd` (`build_rings()` :331, clipmap rings; `follow_near()` :449 cuts the near texture from the fine grid), height
  by `shaders/world_terrain.gdshader` `land_height()`; rock is painted there by `rock_face()` :409, `cliff_at()` :386, `face_rock()` :429 (strata, pale rock).
  Far ring reads `height.bin` (derived: mean of the 4x4 fine points).
- The grid itself (cliffs, bands, slopes, floors): `tools/world_bake.py` `fine_field()` :1849 (`side_kinds()` :1821; the cliff is the 1-point band in
  the `cliff_edge` branch, ~:2000, a step that wanders by +-1 point only), written by `fine_stage()` :2128.
- Room floor plates (flat sheets over the grid): `src/runtime/rooms/map_terrain.gd` `lay_floor()` :448, `relief_arrays()` :1580 (vertices = grid points in the rect).
- Band bodies (rock/growth props along a closed side, NOT terrain): `src/runtime/rooms/room_bands.gd` `build_band()` :254, `band_body()` :515;
  kinds in `src/runtime/rooms/side_kind_bands.gd` (cliff = a row of crags, :1-30).
- Rock faces / cliffs: `MapRoomView.build_face()` :1023, `lay_face()` :1030, `build_cliff()` :2270, `build_rib()` :3030, corner lips; called from
  `src/runtime/rooms/room_sides.gd` :388-425. `steps_across()` :863 returns {} for grid rooms (:877), so only miniatures/open spaces/perches still get them.
- Soil skirts (under a floor's edge): `src/runtime/rooms/soil_skirt.gd`. Sea cliffs: `src/runtime/rooms/sea_cliffs.gd`. Cave rock: `src/runtime/rooms/rock_mass.gd`.
  Camera keep-out of that rock: `src/runtime/ground/sight_land.gd`. Waterfalls: `src/runtime/world/waterfalls.gd`. Plinths under open rooms: `src/runtime/rooms/room_plinths.gd`.

## Held (coordinator, 2026-10-17): item "rock faces from the grid" (review 16 / round-3 item 8)
No new face/cliff meshes. The bake-side profile idea (cliff profile in `fine_field()`: wandering crest/foot over several points, ledges, roughness; it only
changes grid values, no mesh) waits for the go/no-go with the coordinator's design (continuous mesh, triplanar rock, small flat cores).

## Done (stopped by the coordinator, 2026-10-17: the land between rooms is being redesigned; nothing rebaked into data/world)
- `tools/shape_checks.py CENSUS [--world=DIR]`: the shape counts. Baseline on the committed data/world (storage `rules-land/shape_before.json`): walked sides with a cliff 627 of 62886,
  walked pairs over 6.9 apart 110, rooms below two walked neighbours by more than 2: 75, bands overshooting both floors on walked pairs 7 of 31737, edge fins (a point
  of the grid over the highest / under the lowest floor within two points, rooms) 67 (643 points, mostly bridge decks that are not in the grid), cell-line steep runs
  (a step over 3 between two points running 12+ points along a line at a cell or half-cell edge) 6048. NOT yet a smoke in the gate (no bounds asserted; add
  tests/shape_checks_smoke when the new surface is in).
- World bake, walked steps (review 3, 18): `story_enforce()` brings steps the first solve left over their limit back to it (`STEP_DRIFT` 14 over the limit, `STEP_ROUNDS` 8), and
  `story_dips()` raises a room that sits more than 1.0 below BOTH walked neighbours to 0.5 under the lower one (not water, caves, held rooms, or words of a dip/hollow/valley/ford...).
  Trial bake into storage `rules-land/w1` (not data/world): steps over 6.9: 110 -> 32; dips: 75 -> 46; unmet pairs 58 -> 76 (rounds 12 -> 21, water 24 -> 31); 8256 115.5 -> 105.1,
  8257 100.2 -> 96.9 (still 8.2 apart), 8260 118.5 -> 109.7 (its pin yielded), 8201 111.3 -> 111.5 (8200 120 -> 115.8). Mixed: counts fall but unmet rises and the peaks sag.
  The rules are in the code; the new surface should take them as inputs (limits as hard inequalities with the pins winning, dips as a smoothness term).
- RV.2 (review 19b): `data/overlays/rivers_hand.json`, the river through the east half of 8088's cell, north from 8194 to 8080. Trial bake: along x 439.25 the bed runs
  111.2, 110.0, 109.3, 108.7 (north), where the committed data has a hump 119.8 in the cell (the "water flows upwards"); the ledge 8207 stays at 113.5 west of it.

## Left (inputs for the new surface)
- Cliff rock faces / V waterfalls (review 16, round-3 item 8): not started (held).
- Deathtrap edges (15251 crevice, 15274 sheer drop S+E), gorge bridges (118738), D1 Deep Valley ridge (HS.5-HS.7 not held; trial: rim 7854 112.8, 7847 107.5, unchanged;
  the rim needs the rooms west of it raised: 7855/7856/7844 are 111/107/98), D3 Lhun mouth inland-water side kind and 104361-3 west sides, 12a fins (client builds none on
  grid rooms: the 67 left are bridge decks and overlaps), 19b's per-room water level (only the course RV.2 is done), the bridge look for natural slabs (D4, worker B's builder).
- The three shape checks as a gate smoke.
