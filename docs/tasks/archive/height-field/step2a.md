# Step 2a: the game reads one function (client half)

Branch `height/step2a-ground` (from origin/main 2e2d09381, step 1's f2e538f5b merged in), worktree
`.claude/worktrees/height-step2a`. Spec: SPEC.md sections 1 and 2, table row 2a. Written 2026-10-16/17. Both halves are done: the client
reads one function, and the bake carries the `settle_surface` rules.

## State: done / left / next

**Done, client half** (the fine path is tried on step 1's trial bakes in storage and on made-up grids; today's data is unchanged: a census of this
branch on today's data equals main's census, 0 geometry differences and no `at`[1] moved):
- `src/shared/map/height/ground_height.gd` (+ .uid), `class_name GroundHeight`: `at(x, z, frame, storey)`, `at_local()`, `at_cell()`,
  `floor_of(id)`, `water_of(id)`, `is_fixed(id)`, `lattice()`, the near texture (`follow_near()`, `near_rect()`, `bind_near()`,
  `near_weight()`, `near_height()`). Sources: FINE (`height_fine.bin`), COARSE (today's `height.bin`, the fallback when the fine
  file is absent or does not fit), SAMPLER (a test's made-up land), NONE. One instance per layout (`MapLayout.ground`), pointed at
  the land by `LayoutLand.set_land()`/`use_land()` (`sync_ground()`). Mapped to the `map` layer in tests/architecture_layers.txt.
- `WorldSurface`: `load_fine()`/`read_fine()` (zstd or deflate, float16 `FORMAT_RH`, size checked against the box), `fine`,
  `room_heights`/`room_fixed`/`room_water` (heights.json `rooms`, `fixed`, `water`), `fine_error`. `world.json` without
  `"height_fine"` leaves `fine` null. **`MUME_WORLD_FINE=DIR`** reads a trial bake's world.json `height_fine`, height_fine.bin and
  heights.json from DIR instead of data/world's: for running any existing smoke or tool on the fine path before a bake lands.
- Shader: `world_terrain.gdshader` `land_height()` = near texture inside its 96-cell window (no noise), eased to the old
  coarse+noise `land_height_far()` over the window's last 2 cells. `LandHeight` is the CPU copy (`near`, `near_rect`). `WorldTerrain`
  re-centres the window when the camera is more than 24 cells from its middle (either axis), hands the uniforms to the ring
  materials, stamps no floors into the coarse heights (`show_settled()`) when the fine grid is there, and takes the focus height
  from `at()`.
- `MapLayout.floor_of()` / `surface_of()` / `elevation_of()` with the fine grid: `fine_floor()` (the grid's, heights.json's `fixed`
  or `floor`), elevation 0; `land_edge()` samples `at()` at the side or corner; `land_at()` is the old name for `ground.at_cell()`.
- Floor mesh: a whole-cell world storey-0 room (not realised, not fixed) has no hills, lift or eased edge: `TerrainFacts.land_edge()`
  returns a "grid edge" (`fine_floor()`, `floor_grid()`, `grid_height()`; 19 x 19 lattice of `at()`), `ground_height()` reads it first,
  so `MapTerrain.relief_arrays()`, what stands on the floor and the room across a side read the grid. `lands_between()` reads `at()`.
- Consumers: every `layout.land_at()` in src/ is `layout.ground.at_cell()`; `path_rules.climb_of()`, `zone_controller.land_cell()` and
  `WorldTerrain.height_under()` read the layout's ground; `RoomWaysBuilder.sunk()/way_floor()` with `fine`: a way up of the sunk
  kinds stands on the lowest ground under its footprint, as a way down does; `ExitLines.stairwell()` ends vertical ways at the way's
  sink (fine only); `MapWindow.lid_transform()` base = highest `at()` over the rooms' rectangle corners and middle (`lid_ground()`);
  `GroundField.stand_y()`/`surface()` fall back to `at_local()` when the land as drawn is none (fine only).
- Architecture: place_read lint now counts `land_edge(` and `height_at(` too; allowlist lowered (terrain_dressing, local_space_root,
  map_elevation, map_presentation, map_props, map_room_view, map_window, portal_icon).

**Done, bake half** (`tools/world_bake.py`, `tools/settle_input.gd`):
- `tools/settle_input.gd` exports what the layout finds (not arithmetic on the baked land): `surface_ids` (the rooms of the world's
  land), `under` (rivers under bridges: river, bridge, banks), `decks`, `bridges`, `afloat`, `over_by_hand`, `deathtraps`,
  `sea_rooms`, `frames`/`spaces` (the banks of bridges that stand in spaces), `cells`, and the layout's own `surface` per room.
- `world_bake.py`: `Settling`, `settle_surface()`, `held_bank()`, `deck_bank()`, `settle_bridges()`, `land_means()`: rule for rule
  with BRIDGE_CLEARANCE 5.0, RIVER_DIP 1.5, DIP_REACH 3, BANK_SHARE 0.5, AFLOAT_DECK 0.6, ARCH_LEAST 0.25, BUILT_OR_DUG.
  `--settle FILE` applies them in `fine_stage()` to the floors (start = each stamped room's f, the cell's mean for the rest);
  `--settle-parity WORLD_DIR --settle FILE --map MAP [--census CENSUS]` holds the port to the layout. `--self-check` has the cases
  (`check_settle`: built group, river under a bridge with its dip and banks, afloat, bridge over a gorge, deck in its river's cell).
- A bridge (and a deck) is not stamped into the grid: its floor is heights.json `fixed` ({room: {floor, kind}}), the grid there is
  the river's bed or the land; `water` ({room: level}) is the water's level where the floor is let down under it. The banks of a bridge
  over a river room take the deck's floor across the river's cell when their bands are worked out (`across`), joined by the exit.
- heights.json gains `fixed` and `water`; `rooms` is as step 1's.

**Left:** see "Open and not done". **Next action:** the coordinator lands this branch; then the bridges' ends (below) and step 2b.

## Results

- **Parity (today's data):** `python3 tools/world_bake.py --settle-parity data/world --settle settle_input.json --map adra.xml --census
  census_main.json` -> the port against the layout's own `_surface`: 20337 rooms, 448 the rules touch, **worst 0.0000, 0 off by more than
  0.05**; against the census (`at`[1] less storeys and raising), the 448 touched: worst 0.005, 0 off; all 20337 world rooms: 0 off.
- **tests/ground_height_smoke.gd:** 42 checks ok: the file (deflate and zstd) and `at()` against an independent bilinear on made-up
  grids and on step 1's trial; the near texture and `LandHeight` (the shader's formula) equal `at()` at 30 fixed points, eased to the coarse
  surface over the last two cells; `lattice()`; today's data (COARSE equals `height_at()` at a cell's middle); the real map with the
  trial bake: 406 rooms' heights.json floors equal `at()` at their middles, 68 fixed decks, 240 water levels, 50 whole-cell rooms' floor mesh
  vertices (14,450) each at `at()` (worst 0.00000), an opening's added lines within 0.000, 7 openings/stairs of the Misty block within 0.3
  of the lowest ground under their footprint.
- **On today's data:** architecture_smoke, ground_audit_smoke, ground_height_smoke, terrain_facts_smoke, ways_on_ground_smoke,
  world_surface_smoke, ground_field_smoke, redhorn_pass_smoke, havens_block_smoke, local_spaces_smoke, bridges_ground_smoke,
  figures_ground_smoke, layout_pipeline_smoke, elevation_smoke, ground_edges_smoke, land_signatures_smoke, under_bridge_smoke,
  buildings_smoke, walk_ground_smoke, relief_scale_smoke, miniature_ground_smoke, native_bands_smoke, props_smoke, path_*, cliff_face,
  soil_skirt, steep_ways, floors, deck_level: pass. **`ledge_smoke`, `terrain_smoke`, `exit_lines_smoke` fail on origin/main 2e2d09381
  the same way** (identical ERROR lines): not from this work. `tools/quick_gate.sh architecture_smoke ground_audit_smoke
  ground_height_smoke` PASSED. python tests test_world_bake, test_world_bake_found pass; `--self-check` ok.
- **Trial bake with --settle** (storage `~/mume/storage/height-field/step2a/trial3`, never data/world): elapsed ~50 s, 21160 rooms
  stamped, 469 overlaps, 68 fixed floors, 240 water levels, 536 rooms changed by the rules, 3 arched bridges; `--verify`: sha256, size,
  height.bin derived, floors flat to 0 (0 of 20513), rect parity 0 of 21226. Inputs: `bake_input.json`, `settle_input.json`,
  `census_main.json` beside it. (Heights differ from the shipped bake -- -2.6..288.2 -- as any re-bake does: readings, current main.)
- **Existing smokes on the fine path** (`MUME_WORLD_FINE=.../trial3`): ground_audit_smoke, ways_on_ground_smoke, ground_field_smoke (the
  deck of 5375), walk_ground_smoke, figures_ground_smoke, floors, deck_level, terrain_facts pass. A census on the trial: 0 geometry
  differences against main's; 1106 rooms' `at`[1] moved, of which 799 are rooms the second solver raised or off storey 0 (their floors
  come with step 3), 307 plain rooms (median 0.28, from the re-bake). The height audit on it: 155 plain ways more than a storey apart
  (133 on main), 76 unsaid (62).

## Open and not done

1. **Bridges' ends on the fine path** (`under_bridge_smoke` and `bridges_ground_smoke` fail with the trial bake): the deck stands at its
   `fixed` floor, the banks at their settled floors, which rise by BANK_SHARE (half) of the deck's lift, so the road meets the deck's end
   about half a lift short: walking onto 4995's bridge dips to 5.14 against a deck at 6.70 (3.81 before the banks took the deck's floor
   across the river's cell); 42 bridge ends off the ground they lead to (2 known on today's data). Options: bank bands to the deck's full
   height, an arched deck (`arch_of()`, BridgeArch) whose ends take the banks' grid heights, or a ramp in the band. Needs the eye.
2. **`ground_edges_smoke` fails on the fine path** (the eased edge, shoulders and cliff-face assertions read `land_edge()` as the old
   EDGE layout; the fine path returns a grid edge): those assertions retire with the second solver (step 2b); on today's data it passes.
3. Rock by slope in the shader (ROCK_FROM 0.8 / ROCK_FULL 1.2 from the near texture's gradient): the coarse `rock_face()`/`cliff_at()` stay.
   Needs an eye on real fine data.
4. Ways other than openings and stairs (climbs, slopes, trees, borders) keep their own rules between two rooms' edges; setting their
   ends on `at()` blind would move their joins. Left for the eye check of step 4.
5. `LocalSpaceRoot.fit_lid()` (lids of a realised miniature) and `build_ground()`'s `GROUND_DROP` ground keep the record's land
   (`layout_placement` records the mean of `at_cell()` over the footprint's cells, already `GroundHeight`).
6. Sized and indoor rooms' floors from the grid (bands inside their rect): they keep the flat/old floor at `floor_of()`.
7. `MapElevation.across()/controls()/edge_steps()`, `SettledLand` stamping, `LayoutLand.raised_rooms()`, plinths,
   `WorldSurface.height_at()/cell_mean()/edge_height()`, `land_at()` itself (about 45 tests and tools call it): step 2b.
8. The bake needs `tools/settle_input.gd` run on the same layers as `found bake-input` (`--settle FILE`); without it the bake warns and
   leaves the rules out. found.json is untouched (the settle facts are not in its `bake` section). Water of a deck is only for
   the 2 decks; rooms of a miniature (`realised`) keep the footprint land.
9. docs/world-surface.md and docs/architecture-plan.md are not updated (step 1's doc; the coordinator's landing).

## Deviations from the spec

1. **`land_at()` / `land_edge()` / `WorldSurface.height_at()` etc. are not deleted** (see 7 above); they delegate: `land_at(cell)` is
   `ground.at_cell(cell)`.
2. **`floor_of()` for a room off storey 0 is heights.json's `floor` minus `storey * 4.6`.** Its callers (`RectIndex.room_transform()`,
   `cell_origin()`, ...) add `cell.z * LEVEL_HEIGHT` themselves, so the absolute floor would be counted twice. `GroundHeight.floor_of()`
   itself returns the absolute floor; `MapLayout.fine_floor()` does the subtraction.
3. **The floor mesh keeps the RELIEF_STEP (1 unit) lattice of the old mesh**, each vertex `at()`, rather than the grid's own points plus the
   rect's edges. Only whole-cell rooms (`dims == 1`, not realised, storey 0, not fixed) get it.
4. **heights.json carries `fixed` and `water`** (top level) beside `rooms`; a bridge's floor is not on the grid (a deck over a river would
   fill the river under it). `water_of(id)` is the water's level: surface + dip for a river let down, the water under a deck.
5. **The settle facts come from the layout through tools/settle_input.gd**, not re-derived in Python (place_under_bridges, find_decks,
   bridges_among, the words of water and deathtraps are the layout's); the arithmetic is ported.
6. The near window is re-centred when the camera is more than 24 cells away along either axis (SPEC: "more than 24 cells").
7. A test hook in production code: `MUME_WORLD_FINE`.
