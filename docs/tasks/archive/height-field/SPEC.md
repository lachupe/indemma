# One height field: the spec (FEAT.55 steps 3-4)

Written by the desktop coordinator's spec writer, 2026-10-16, from TASK.md (this folder; the user's grilling answers,
summary and instructions OVERRIDE the brief's proposals), the audit FEAT.55 (docs/tasks/backlog/features/FEAT.55.md),
docs/ground-unification.md and docs/map-model.md. Nothing is built yet: **the user's yes on this spec comes first**
(TASK.md, instructions 2). Lines are on origin/main 81ece1f4d.

Words used below: a **cell** is one MMapper cell, 16 units (`Grid.SIZE`); a **storey** is 4.6 units
(`Grid.LEVEL_HEIGHT`); a **point** is one sample of the new grid; a room's **rect** is its rectangle in its frame
(`rect_of()` in the bake, the census's `rect`); **world-frame** rooms include realised miniature rooms, which are
rectangles of the world frame (map-model.md section 4). An **instance** or **patch** frame (Moria, Unqalome
`patch:mume:7103648`) has no land and is not on the grid.

## 1. The grid

- **File:** `data/world/height_fine.bin`, described in `data/world/world.json` under `"height_fine"`:
  `{"file", "width", "height", "points_per_cell": 8, "format": "float16 little-endian", "codec": "zstd" | "deflate",
  "row_order": "north to south", "units": "world units above the sea", "min", "max", "sha256"}`.
- **Resolution:** 8 x 8 points per cell everywhere, no zones. Single-valued (one height per point, no overhangs).
- **Box:** bake.json's box, west -360 .. east 961, south -440 .. north 181, inclusive: 1322 x 622 cells, so
  **10576 x 4976 points = 52,626,176**, 105.3 MB raw.
- **Values:** float16, little-endian, world units above the sea, as height.bin is today. The value is what is drawn:
  floors, bands and land, with the land's fine detail baked in (section 3). float16 steps are 0.125 between 128 and 256
  and 0.25 above 256 (max today 290.75). That is fine for one reason: every reader reads the same rounded value.
  float16 was chosen over a uint16 quantum because Godot loads it straight into `Image.FORMAT_RH` with no loop over
  52 M values (`Image.create_from_data`, as world_surface.gd:93 does today). Measured: uint16 deflates only 5% smaller.
- **Compression:** zstd, level 19 (Python 3.14's standard-library `compression.zstd`; Godot
  `PackedByteArray.decompress(size, FileAccess.COMPRESSION_ZSTD)`). If the baking machine's Python lacks
  `compression.zstd`, the bake writes deflate level 9 with `"codec": "deflate"`; the client reads either.
- **Expected size on disk:** at most about **33 MB with zstd**, or 47 MB with deflate. Both were measured on a 4 x 4
  bilinear upsampling of today's height.bin. Flat floors compress better than the upsample, so the real file should
  be smaller. Today's height.bin is 2.9 MB.
- **Point to world:** the points sit at texel centres. Point (i, j), with i counted from the west and j from the north,
  stands at cell coordinates
  `east = west - 0.5 + (i + 0.5) / 8`, `north = north_box + 0.5 - (j + 0.5) / 8`. A cell's centre is its integer
  coordinate, and it spans +-0.5. In world units in a frame whose origin is cell (0, 0): `x = east * 16`,
  `z = -north * 16`. That is the arithmetic of `WorldSurface.uv_of()`. Points are 2 units apart, and no point lies on
  a cell line. GPU linear filtering of this texture equals the CPU bilinear in section 2.
- **height.bin stays:** it is still 2 texels a cell, and is now *derived*: each texel is the mean of the 4 x 4 fine
  points it covers. It draws the distant land and the web build's fallback.
- **classes.bin, ground.bin and the land mask stay at 2 per cell** (no change). Only heights get finer.
- **The client:**
  - It loads the fine grid into one CPU `Image` (`FORMAT_RH`, 105 MB in memory).
  - The GPU gets the coarse `height_texture`, as today, plus a **near texture**: `NEAR_CELLS = 96` cells square,
    768 x 768 points. It is copied from the CPU image with `Image.blit_rect` and re-centred when the camera is more
    than 24 cells from its middle.
  - The full grid is wider than 8192 and 16384 texels, so it is never one texture.
  - `world_terrain.gdshader` `land_height()` samples the near texture inside the window, without noise, blended to
    coarse plus noise over the window's last 2 cells; outside the window it is unchanged.
  - `LandHeight` (src/runtime/ground/land_height.gd) becomes the CPU copy of that formula.
- **Committed only with a bake landing on main** (TASK.md 1b), together with height.bin, world.json and heights.json
  (section 4). `found_layer.gd:870` `LAND_FILES` gains `height_fine.bin` and `heights.json`, so found.json's land stamp
  covers them (C7, invariant I11).

## 2. The one ground-height function

- **File and class:** `src/shared/map/height/ground_height.gd`, `class_name GroundHeight extends RefCounted`. One instance is
  made when the surface loads and is held by the layout (`MapLayout.ground: GroundHeight`); views get it through their
  typed context.
- **Signatures:**
  - `func at(x: float, z: float, frame: StringName = MapLayout.WORLD) -> float`, with x and z in frame-absolute world
    units (origin cell 0, 0).
  - `func at_local(xz: Vector2, origin: Vector3i, frame: StringName = MapLayout.WORLD) -> float`, for window-local
    callers: `at(xz.x + origin.x * 16, xz.y - origin.y * 16, frame)`.
  - `func floor_of(id: String) -> float` (below).
  - `func water_of(id: String) -> float` (NAN if none).
- **Interpolation:** bilinear on the four surrounding points, clamped at the box's edge. Outside the box it returns
  the sea level, 0.0. Nothing is added to it (no noise).
- **Frames:**
  - **World frame:** the grid.
  - **Instance and patch frames:** there is no land. `at()` returns the floor of the room whose rect holds (x, z) on
    the storey asked (via `RectIndex`), or NAN where there is no room. Those rooms keep today's floors:
    `LEVEL_HEIGHT * storey + elevation`, from MapElevation run over non-world frames only (see the second solver,
    below).
- **Miniatures:** no special case. Their rooms are world-frame rects, and the bake stamps their floors at their drawn
  size (a third of a cell is 2-3 points). The scaled drawing of a miniature's contents (`drawn_scale`) is unchanged.
- **Water:** `at()` returns the floor as `floor_of` holds it today for a water room (the bed or channel, by the same
  rules, now baked). `water_of(id)` returns the water room's surface level, written by the bake in heights.json.
  `GroundField.surface()` keeps its role ("what stands here": kinds, decks, water) but reads ground through
  `GroundHeight`.
- **`floor_of(id)`**, i.e. `MapLayout.floor_of`:
  - A world-frame storey-0 room: `at(rect centre)`. Its centre lies in its flat floor.
  - Any other world-frame room (a storey, a deck, a stacked room): `heights.json rooms[id].floor`.
  - A room of another frame: as today.
  - `surface_of()` and `elevation_of()` stay only as names returning the parts of that value; they compute nothing.

**Callers to switch.** Each stops computing height itself and calls `GroundHeight.at()` or `floor_of()`.

- From FEAT.55 C1:
  - `WorldSurface.height_at()`, `cell_mean()`, `edge_height()` and `edge_mean()` (world_surface.gd:232-270) are
    deleted.
  - `MapLayout.land_at()` and `land_edge()` (map_layout.gd:788-797) are deleted. An edge is sampled with `at()` along
    it.
  - The floor (map_layout.gd:808-822) becomes `floor_of`, as above.
  - The floor mesh: `MapTerrain.relief_arrays` (map_terrain.gd:1570). Its vertices become the grid's points inside
    the rect, plus the rect's edges (`at()` at each). It no longer uses `MapElevation.controls()` or the eased
    `land_edge`. `TerrainFacts.ground_height()` returns `at()` in the world frame.
  - Ways: `RoomWaysBuilder.way_floor()` and `sunk()` (room_ways_builder.gd:76, 247-261). Each way end stands at
    `at()` of its own footprint corners (the lowest of them for an opening, so the lining reaches the ground). This
    covers ways up, climbs, slopes, trees and borders alike.
  - Exit-line ends (exit_lines.gd:393-428) go to `floor_of` of their rooms. This also fixes the y = 0 frame bug for
    vertical ways.
  - Lids (map_window.gd:3638, map_roof.gd:559-610, local_space_root.gd:891-935). The base is the highest `at()` over
    the lid's rect corners and centre, then lifted by walls as today.
  - Footprint ground (local_space_root.gd:941, `GROUND_DROP`): `at()`.
  - `stand_y` (ground_field.gd:132, walker.gd:727): falls back to `at()`, not the anchor.
- **By grep** (the worker re-runs it; 34 files on 81ece1f4d):
  - The patterns: `.land_at(`, `.land_edge(`, `surface_of(`, `.height_at(`, `edge_height(`, `drawn_height_at(`,
    `drawn_at(`, `cell_mean(`, `MapElevation.controls(`, `MapElevation.across(`, and the solve's `ground_at` lambda.
  - The files in src/: app/walker.gd, app/zone_controller.gd, features/room_dossier.gd, ground/ground_edges.gd,
    ground_field.gd, land_height.gd; map/forest_band.gd, layout_land.gd, layout_placement.gd, path_rules.gd,
    rect_index.gd, relief_scale.gd, room_facts.gd, room_ways.gd, terrain_facts.gd; placement/object_view.gd;
    rooms/room_bands.gd, room_hedges.gd, soil_skirt.gd; world/bridge_abutment.gd, instance_surround.gd,
    local_space_root.gd, map_elevation.gd, map_layout.gd, map_presentation.gd, map_props.gd, map_room_view.gd,
    map_terrain.gd, map_window.gd, portal_icon.gd, settled_land.gd, water_flow.gd, world_surface.gd,
    world_terrain.gd.
  - The tools named in the allowlist too.
  - `floor_of` callers (97 hits) keep calling it, unchanged.
- **The `place_read` allowlist** (tests/architecture_allowlist.json:182) is lowered file by file as reads go. The
  target is 0 outside tools/ probes. The lint's pattern gains `land_at`, `land_edge` and `height_at`.

**The second solver goes.** These are deleted, each with what replaces it:

| deleted | replaced by |
|---|---|
| `LayoutPipeline` elevation stage (layout_pipeline.gd:457) over the world frame | `MapElevation.solve()` is run with only the pairs whose two rooms are both in one non-world frame (instances, patches: Unqalome keeps its heights). The world frame's heights come from the grid and heights.json |
| `LayoutLand.raised_rooms()` (layout_land.gd:1132), and the open-world raises in `apply_elevation()` (:336) | nothing: no world-frame room is raised off its land. A storey or a deck is a heights.json floor |
| `MapLayout.settle_surface()`'s per-room `_land.call(cell)` read, its built-group flattening, RIVER_DIP, bridge clearance, bank lifts and afloat decks (map_layout.gd:812-950) | the same rules done by the bake (step 2a ports them rule for rule, with the constants `BRIDGE_CLEARANCE` 5.0, `RIVER_DIP` 1.5, `DIP_REACH` 3, `BANK_SHARE` 0.5, `AFLOAT_DECK` 0.6, `ARCH_LEAST` 0.25, `BUILT_OR_DUG`) |
| `SettledLand` height stamping: `drawn()`, `shown_height()`, `drawn_height_at()`, and `LayoutLand.settled_sampler()`, `settled_heights()`, `drawn_at()`, `relaxed()`, `edge_caps()`, `capped_height()`, `foot_height()` | the grid is the drawn land. SettledLand keeps classes, forests and `hide()` |
| `MapElevation.edge_steps()` (FIX.125, miniature crossings) and `controls()`/`across()` for world-frame rooms | the bake's constraints (section 4) and side kinds (section 3) |
| open-world plinths (room_plinths.gd:43) and cell-line faces from `across()` (map_room_view.gd:1068, 2000, 2315) for world-frame storey-0 sides | the grid's band or cliff, painted by slope |
| bake: `tilted_plates()` (world_bake.py:1723-1790) and the `tilt_plates` area flag | bands (section 3) |

## 3. Floors and edge bands (in the bake)

**Where:** a new stage `fine_field()` in tools/world_bake.py, after the coarse surface is final (after the flows'
let-downs and the seats, just before the writes at ~5329). It uses numpy, a new dependency (2.5 on the desktop); the
fine grid is too large for Python lists.

- `laid()` (5051-5133) keeps building the coarse seeds that the land's solve needs. Its per-texel averaging no longer
  decides any room's floor.
- `tilted_plates()` is deleted.

**Which rooms are stamped.**
- Every world-frame room on storey 0 is stamped, including realised miniature rooms.
- So are `left_out` rooms and rooms whose terrain does not shape the land. Their floor is the mean of the coarse land
  under their rect, so they still get a flat floor.
- A point belongs to the rect that holds its centre. Where storey-0 rects overlap, the smaller rect wins and the pair
  is listed in heights.json `overlaps`.
- Step 1 checks that the bake's rects equal the client layout's rects: `found bake-input` must carry realised
  miniature rects, and is extended if it does not.

**A room's floor `f`:**
1. Start from the room's solved height, or its flat cluster's level.
2. Add its cell's change from the coarse steps after `laid()`: the final coarse mean of the cell minus `laid()`'s mean
   of it. This carries rivers, let-downs and seats.
3. Apply the ported `settle_surface` rules (section 2).
4. Round to float16.

**The band rule** (per room, per side s; n is the room's points across, on the axis normal to s):
- **The side's kind**, from the drop `d = |f - f_across|`:
  - `cliff`:
    - the side's words say cliff, sheer, precipice, wall of rock or overhang (relief_reading_sides.json and
      readings_sides.json); or
    - the side is joined by an exit and d > 6.9 (climb_max); or
    - it is joined by no exit, or only by a climb or a way up or down, and d > 2.4 (step_max).
  - `steep`: joined by an exit and 4.6 < d <= 6.9.
  - `slope`: everything else.
  - `flat`: d < 0.05.
  - Land with no room across: `slope`, with `f_across` the land's value at the edge point.
- **Band width B** (in points):
  - The default is 2 (slope), 1 for steep, 1 for cliff (the cliff wanders inside it; below).
  - It is capped by the small-room rule: `B = min(B, floor((n - 2) / 2))`. **The floor wins:** at least 2 x 2 flat
    points always.
  - If a rect holds fewer than 2 points on an axis, the floor takes the 2 points nearest its centre, out of the
    neighbour's band. That band shrinks; at 0 the side is a cliff.
  - So a 1 x 1 room has a 4 x 4 floor and 2-point bands. A half (4 points across) has 2 floor points and B = 1. A
    third-of-a-cell miniature room (2-3 points) has B = 0, which makes it a cliff or a straight step. That is
    accepted: these are built things.
- **Shared half and half:**
  - The edge value is `e = (f + f_across) / 2`. Both rooms' bands meet at e on the shared edge.
  - A band point at u points out from the room's floor (u = 1..B) has `h = f + (e - f) * u / (B + 0.5)`. This is
    linear, so the two sides meet with one slope.
  - A point in two sides' bands (a corner) takes the side with the larger `u / (B + 0.5)`; on a tie, the mean.
- **A cliff's line wanders:**
  - The step between f and f_across falls in the strip of the two rooms' 1-point bands. At each point along the edge
    it lies at one of three places: (a) between A's floor and A's band, (b) between the two bands, or (c) between B's
    band and B's floor.
  - Which one is chosen by `value_noise(edge coordinate / 3)`, the same lattice noise as layout_land.gd:961.
  - It never enters a floor, so no cliff lies on a straight cell line (TASK and the user's rule: nothing natural on a
    line).
- **The land's detail:**
  - Points owned by no rect get the bilinear upsample of the final coarse surface, plus the shader's detail noise
    (the same `detail` amplitude and lattice), baked in.
  - Band points get that noise times `u / (B + 0.5)`: none at the floor, full at the edge. Both sides add the same
    noise at the edge, so the bands stay continuous.
- **Rooms sharing a cell** (halves, quarters, miniatures) are simply separate rects: each has its own f and its own
  floor and bands (C2 removed).

**heights.json** stores each stamped room's `sides` as four letters, in the order n, e, s, w: F (flat), S (slope),
T (steep), C (cliff). These are for the checks and the panel; nothing in the client re-derives them.

**What the shader paints:** rock by slope, read from the grid.
- The gradient comes from the near texture's neighbouring points: grass, earth, then rock blended between slope
  `ROCK_FROM = 0.8` and `ROCK_FULL = 1.2` (rise per run).
- Floors are flat, so they are never rock.
- The client builds no faces, slabs or crags on world-frame storey-0 sides any more.
- Steep land keeps its drop, as a rock face with an uneven top line (ground-unification.md, FIX.36).

## 4. Storeys, ups and downs

**A world-frame room is off storey 0 only for one of three reasons**, recorded in `heights.json rooms[id]` as
`{"storey": 1, "reason": ..., "origin": ...}`:
- **(a) Real stacking:** the up (or down) exit leads to a room whose storey-0 rect overlaps this room's rect, i.e. the
  same map spot. Reason `stacked:<other id>`, origin `layout`. A stacked lower room keeps the layout's storey order;
  nothing is moved.
- **(b) The room's words:**
  - In the name or description: `\b(flet|talan|tree ?house|platform|tower|battlements?|rampart|wall ?walk)\b`, plus
    "in/on/up a tree" or "in the branches".
  - The room must be the upper end of an up exit.
  - Reason `words:<matched word>:<name|description>`, origin `bake rule`.
  - A reading that says the same (a readings_places.json or readings_ways.json entry naming a tree, tower, platform
    or wall walk) gives reason `reading:<file>#<entry id>`.
- **(c) A hand statement with `"storey": true`** (section 5). Reason `hand:<statement id>`.

**Otherwise the room is on storey 0, and "up" is higher land.**
- A world-frame room that the layers put off storey 0 without a reason has its storey set to 0 by the client. The
  layout applies heights.json's storeys after the positions (`LayoutLand.apply_storeys()`, step 3).
- It is listed in heights.json `storeys_dropped`, with its old storey.
- Its x and y are untouched.

**A floor off storey 0** is `floor = ground at its rect centre + storey * 4.6`. A bridge deck is `floor = the ported
deck rule` instead. Either way it is written as `rooms[id].floor`.

**Exits always win (enforcement).**
- For every up exit A -> B between two world-frame rooms that are not stacked, the floors must satisfy
  `f(B) >= f(A) + step(A, B)`; for a down exit, the mirror.
- `step` is MapElevation's word table, copied to the bake: cliff or scarp 3.0; ledge, rock or climb 2.5; hill 2.0;
  slope 1.5; 2.0 when the words say nothing. The pair takes the strongest step its two rooms' words give.
- These, and the hand statements, become inequality edges in the bake's first map-wide solve, by the facts' existing
  violated-bound loop (bake.json `facts`: `inequality_weight`, `rounds`, `slack`), run over every area.
- After `fine_field()`, the bake re-reads every pair's floors from the fine grid, as the client will, and checks the
  pair.

**When it cannot,** the pair goes to heights.json `unmet` as `{a, b, dir, need, got, why}`. The values of `why`:
- `cycle`: the ups form a loop that cannot close;
- `flat_group`: both rooms are in one built group held flat (it needs a storey or a statement);
- `water`: a water room held at its water level;
- `held`: a room that must not move (the Unqalome frame, another frame, a footprint `stands: anchor`);
- `statement_vs_exit`: a hand statement contradicts an exit, so the exit wins and the statement is marked unheld;
- `rounds`: the loop ran out.

The bake writes the list and does not fail; the checks in section 6 decide. Today's soft limits report
(world_bake.py:4248) is folded into `unmet`.

**Unstacked pairs:** `data/world/unstacked_ups.json` lists every up or down pair between world-frame rooms that is not
stacked: `{a, b, exit, distance_cells, bearing (8-way, from the lower room to the upper), touching}`, sorted by
distance. It is input for the separate up/down placement task. **This work moves no rooms.**

## 5. Hand height statements

- **The file:** `data/overlays/heights_hand.json`, an overlay with provenance. Only the bake reads it; the client shows
  it.

  ```json
  {"schema": 1, "statements": [
    {"id": "HS.1", "kind": "above", "rooms": ["8254", "8253"], "by_at_least": 5.0, "storey": false,
     "reason": "the ledge looks down on the camp", "author": "the user", "made": "2026-10-20", "request": "MAPEDIT.60"},
    {"id": "HS.2", "kind": "level", "rooms": ["9301", "9302"], "reason": "...", "author": "...", "made": "..."},
    {"id": "HS.3", "kind": "share", "rooms": ["9301", "9302", "9303"], "reason": "...", "author": "...", "made": "..."}]}
  ```

- **The kinds:**
  - `above`: rooms [X, Y]. It means `f(X) >= f(Y) + by_at_least`, where `by_at_least` defaults to the step table's 2.0.
    With `storey: true`, X is a storey over Y, which is storey reason (c).
  - `level`: rooms [X, Y]. It means `|f(X) - f(Y)| <= 0.05`.
  - `share`: two or more rooms, all on one level.
  - `set_in` (2026-10-21, the user's "hand exception in bake" for the Great Gates, HS.38): rooms [X...], `sides` [north, east,
    south, west...], `by_at_least` B (required). The rooms are set into the land, which rises round them on those sides by at
    least B as a face. The bake makes each room across a named side `above` X by B (`<id>/<room><side letter>/<across>` in
    heights.json `statements`; those rooms are then held as any statement's) and a hand cliff up B at 84 degrees on each named
    side (tools/side_facts.py `set_in_facts()`), which is the face's angle and lays the land where no room is across. It is the
    hand's exception to a rule (a miniature's flat terrace, surface_bake.miniature_terraces()), not a code case.
  - No absolute heights.
  - `reason`, `author` and `made` are required. The bake refuses a statement missing one, and lists it in
    heights.json `statements` as `{id, held: false, why: "no reason"}`.
- **Room ids** are MMapper ids, as in readings files. A statement naming an unknown id is listed `why: "no such room"`.
- **How the bake reads them:**
  - `above` is an inequality edge, as for exits.
  - `level` and `share` are equality edges at weight `1 / 0.05^2` in the same solve.
  - Every statement's result is listed in heights.json `statements` as `{id, held, why}`.
  - The exits always win: a contradiction is `held: false, why: "statement_vs_exit"`.
- **The room info panel (developer section):** room_dossier.gd:480's "Elevation" section is renamed "Height" and
  shows:
  - the floor;
  - the source: "grid", "storey" or "frame";
  - the four side kinds;
  - the storey, with its reason and origin;
  - every statement naming the room: id, kind, other rooms, by, reason, author, held or unheld and why;
  - any `unmet` row with the room in it.

  It sits behind the same Game > Developer switch (room_details_window.gd:148, 232). The editor's `elevation` field
  (map_overlay.gd:240) stays for non-world frames only. For a world-frame room it is shown read-only with "use a
  height statement".
- **Existing `elevation` entries** for world-frame rooms are no longer applied by the client: the hand ones, the
  readings_ways.json ones and Pandora's. Step 3 turns each into a step clue of the solve: "X above its up/down
  neighbour by that much" with origin kept. Any it cannot pair is listed in heights.json `elevation_unpaired`.

## 6. Checks

- **The geometry check, new:** `tools/geometry_check.py BEFORE.json AFTER.json`.
  - Its inputs are two census files from `tools/arrow_census.gd` (the shipped layers, the same map).
  - For every room key it compares `frame`, `space`, `rect`, `scale`, `realised`, `cell[0..1]`, `at[0]` and
    `at[2]`, within 0.001.
  - It fails on any difference, on a room missing from either file, or on a higher arrow count.
  - It prints the changes of `cell[2]` and `at[1]` (storeys and heights may change) as a summary by area, and writes
    the storey changes beside `storeys_dropped`.
- **The Unqalome guard,** in the same script: the 110 rooms of frame `patch:mume:7103648` (spaces
  `patch:mume:7103648` and `keep:mume:12182505`) must keep `at[1]` within 0.05. It fails otherwise.
- **Unstacked up and down pairs:** unstacked_ups.json (section 4), committed with the bake. Its count is reported.
- **The three existing checks,** run on the Misty block (box 430,470,-75,-40) and on Redhorn (MMapper area "the
  Redhorn Pass", 278 rooms) at every step:
  1. The height audit: `storage/noc-shift/height_audit.py CENSUS.json MAP.xml`. Step 0 copies it to
     `tools/height_audit.py` with `--block=` and `--area=` arguments.
  2. The eye check: `tests/rooms_eye_smoke.gd`, on branch test/eye-check (ff8e66721). Step 0 cherry-picks it. Its
     block run, and `--all` once per re-bake for the map-wide count.
  3. Ways on ground: `tests/ways_on_ground_smoke.gd --block=...`.
- **Done** (TASK.md 11):
  - In the Misty block and Redhorn, all three report zero faults, or each remaining one is listed in TASK.md with a
    reason.
  - The map-wide eye count is below 630, and the new number is recorded.
  - The geometry check and the Unqalome guard pass.
  - Then the user walks the two areas.
- **Against oscillating:**
  - After every fix round, append a row to TASK.md: round, SHA, the three checks' counts for the Misty block and
    Redhorn, the map-wide eye count, unmet, storeys_dropped and unstacked counts.
  - If two rounds in a row lower none of the three checks' block counts nor the map-wide eye count, stop. Hand the
    remaining faults to the user by kind, with no third try.
- **Also per step:**
  - `tools/quick_gate.sh` with `architecture_smoke`, `ground_audit_smoke` and the step's new smokes.
  - `python3 tools/world_bake.py --self-check` (the band cases are added to `self_check()`).
  - Godot runs at nice 19, headless, through `run.sh` and `tools/godot_slot.sh`.

## 7. Backup and the bake's time

- **Backup, before the first full re-bake** (step 4):
  - Tag the landed main commit as `backup/pre-height-field` and push the tag. data/world and data/overlays are in it.
  - Also copy `data/world/`, `data/overlays/` and the census baselines to `../storage/backups/pre-height-field/`,
    with a `SHA256SUMS` file.
  - Restore with `git checkout backup/pre-height-field -- data/world data/overlays`.
- **The bake's wall time:**
  - Run `/usr/bin/time -v nice -n 19 python3 tools/world_bake.py ...` for the whole map. Record Elapsed and Maximum
    resident set size.
  - The bake also writes `world.json "timings"`: seconds per stage (read, fit, solve, constraints, land,
    `fine_field`, checks, write), from `time.monotonic()`.
  - Time the found refresh (step 6, `r4-found-layer.md` "The refresh") and the census and checks separately.
  - Report all of these in TASK.md, with the host name, CPU model, `nproc` and `uptime` load at the start.
  - Nothing is cut for speed. The local re-bake comes back only if the user finds this too slow (TASK.md 6c).

## 8. Build steps

Each step lands on its own branch, through the coordinator. Costs are a rough share of a large budget.

| # | step | files | tests | cost | model |
|---|---|---|---|---|---|
| 0 | **Baselines.** Cherry-pick the eye check; copy height_audit.py to tools/ with `--block`/`--area`; write tools/geometry_check.py with the Unqalome guard; take the census, the three checks and `--all` eye on main; record them in TASK.md | tools/height_audit.py, tools/geometry_check.py, tests/rooms_eye_smoke.gd, TASK.md | the checks themselves; geometry_check of main against main passes | 3% | Sonnet |
| 1 | **The bake writes the grid.** `fine_field()` with floors, bands, cliff wander and baked detail; height_fine.bin (zstd or deflate); height.bin derived; heights.json (floors, sides, overlaps); the rect parity with the layout; delete `tilted_plates`; `LAND_FILES`. A trial bake goes to `--out` in storage only, not data/world | tools/world_bake.py, bake.json, src/shared/map/found_layer.gd, docs/world-surface.md | `--self-check` band cases (1 x 1, half, quarter, third, cliff, corner); size and round trip; floors flat to 0 on the trial; rect parity 0 | 10% | Sonnet |
| 2a | **The game reads one function.** GroundHeight, the near texture and the shader, `floor_of`, the callers switched, the ported `settle_surface` rules into the bake, with a parity run: on today's data the bake's ported floors equal the census `at[1]` within 0.05 for every room they touch | src/shared/map/height/ground_height.gd (+.uid), world_surface.gd, world_terrain.gd, the shader, land_height.gd, the 34 files, world_bake.py, architecture_allowlist.json | new tests/ground_height_smoke.gd (CPU `at()` = the shader formula on fixed points; floor mesh vertices = `at()` on 50 rooms; way ends within 0.3); architecture_smoke; ground_audit_smoke; the three checks on a trial bake | 12% | Sonnet |
| 2b | **The second solver goes.** The deletions table (section 2); `MapElevation.solve()` limited to non-world frames; open-world plinths and faces go; the allowlist is lowered | map_elevation.gd, layout_land.gd, layout_pipeline.gd, map_layout.gd, settled_land.gd, room_plinths.gd, map_room_view.gd, map_terrain.gd, the allowlist | architecture_smoke; Unqalome guard; geometry_check; the three checks; the existing smokes that name raised rooms or plinths are updated or retired with a reason | 6% | Sonnet |
| 3 | **The bake enforces the story.** Up/down inequalities, storey reasons (a, b, c), `storeys_dropped`, `apply_storeys()`, heights_hand.json, `statements`, `unmet`, unstacked_ups.json, `elevation` entries turned into clues, the panel's "Height" section | world_bake.py, data/overlays/heights_hand.json (empty), src/map/layout_land.gd, layout_pipeline.gd, src/runtime/features/room_dossier.gd, map_overlay.gd | `--self-check` cases (an up, a cycle, `level`/`share`, statement vs exit, each storey reason); a panel smoke on 3 rooms; geometry_check | 8% | Sonnet |
| 4 | **Re-bake and fix rounds.** The backup; the full-map re-bake, timed; the found refresh by its designated writer; the census; geometry_check, the Unqalome guard and the three checks; the TASK.md rows; fix rounds by rule changes, not per-room data, at most until the oscillation stop; the user walks the Misty block, Redhorn, then the map | data/world/*, found.json, TASK.md | everything in section 6 | 8-12% | Opus to diagnose each round, Sonnet to apply |

The total is about 47-51%, more than the brief's 30%. The difference is steps 2a and 2b: there are 34 consumer files.

## 9. Out of scope and the open risks

- **Out of scope:**
  - water with no room in it (the bake only keeps such cells below their banks and decks: invariant I10 is checked
    and listed);
  - overhangs;
  - drawing storeys above the body (they stay hidden, as now);
  - the local re-bake;
  - the up/down placement pass (unstacked_ups.json is its input);
  - the land mask's cut under detailed rooms (F5; it becomes safe to remove after this work);
  - the map doctor;
  - FEAT.51's join pass.
- **The open risks:**
  - **Git and release size.** Each landed bake adds about 30 MB to the git history, and the release grows by about
    30 MB. The user decides whether to use Git LFS (below).
  - **Memory.** 105 MB of CPU heights in the client. The web build may not afford it: there the near texture could be
    read from the file in tiles, a later task.
  - **The bake's memory and time.** numpy arrays of 52 M points (about 1 GB at peak). The solve is not finer, so the
    time should grow by minutes, not hours. It is measured.
  - **Python 3.14.** It is needed for zstd. With an older Python on the ThinkPad the codec is deflate (47 MB).
  - **The land mesh.** Its clipmap's finest step is 4 units (world_terrain.gd:36), coarser than the grid's 2. Bands
    are drawn by the room floor meshes at grid resolution, so only bare land loses detail. FINEST can drop to 2.0 if
    the eye check shows land faults.
  - **Dropped storeys.** Every unreasoned storey goes to 0, which can change how known places look. The count is not
    known until step 3. The list is reported before the re-bake lands.
  - **Lost hand work.** Hand `elevation` and relief_hand nudges made to dodge the cell rule may now fight the bands.
    They are listed, not silently kept.
  - **The ported `settle_surface` rules.** They may differ from the client's in corner cases. The step 2a parity run
    catches this before the switch.

## Decisions left to the user (before step 1)

1. Git LFS for height_fine.bin, or plain commits of about 30 MB per landed bake.
2. Confirm that open-world rooms off storey 0 without one of the three reasons go to storey 0, with their land raised
   instead (TASK.md 4b read strictly). The list is shown before the re-bake lands.
3. The budget: about 50% of a large budget, against the brief's 30%.

## Decisions after the spec (the user, 2026-10-16)

1. Storage: the fine grid does NOT go into main's history. A data branch `world-data` holds only the newest version (one
   commit, replaced by a force-push when a bake lands); main records each file's sha256 in data/world/bake.json; a small
   `tools/world_data.sh pull|push` fetches and checks it on either machine (the PC and the laptop). The same branch also
   holds the MMapper map (adra.xml, the repo is private) and the other release inputs not in git today (FEAT.47: the map
   by sha256, the bake inputs, the packs tools/make_release.sh expects): list the exact files before moving any. The
   backup before the first full bake goes to storage/, not git.
   *Superseded 2026-10-18 (FEAT.47):* the map, the bake inputs and the grids are in the private store repository
   mume3d-store, recorded in `data/store.json`; `tools/store.sh pull|push` ([setup.md](../../../setup.md), "The shared
   store"). The branch `world-data` is kept until both machines have pulled, then deleted.
2. Open-world rooms off storey 0 (docs/tasks/archive/height-field/offstorey.json, 94 from the census of 2026-10-16: 42 stacked,
   21 worded, 31 with no reason):
   - 8237, 8238, 8239 (+1), 8290 and 8348 (-1): the coordinator's round-4 mistakes (MAPEDIT.45 round 5): storey 0, the
     land raising or lowering them; 8348 its own instance (round 5 item 1).
   - Lower land in their words (Deep Canyon 115324/115325/115327, Glanduin Delta 99326/99327, The Marish 3068/3069, the
     Anduin 123124, the Log Dock 105885, the Quay 102492): storey 0, fixed by the bake (lower land).
   - Underground (the Burrows of Haudh-en-Ndengin 12930-12933, Mouth of a Culvert 99341, Within a Rocky Passage 100528,
     Cavity Enclosed by the Brush 101292): marked underground (sky), not lifted land.
   - Higher land (the passes 111425/111426, Small Shelf 113726, High, Flat Ledge 113727, Woody Slope 745, Dead Forest
     107315): storey 0, the land carrying them.
   - Kept as they are: Vertical Wall of Spider Web 108052 (a special room); Camouflaged Hideout 112362 (an up exit leads
     into it and a down exit out: stacked in effect).
   - Farm Courtyard 110450 (Grey Havens, -1): a map mistake; to a squeeze, miniature or instance next to its western room.
3. Budget: about 50%, in careful steps, each landed and reported (measured cost) before the next, so a 5-hour or
   account limit stops at a clean point; the next session resumes from this spec and the step's record.
4. After steps 2a and 3 (the user, 2026-10-17):
   - Bridges' ends on the fine path (step2a.md "Open" 1): option 1, the bank rooms' bands rise to the deck's full height (a ramp in
     the band), the deck stays flat. Try it in step 4 and show it.
   - The Burrows of Haudh-en-Morgwaith 12930-12933 stay below, on storey -1 with the stacked 12929 (one cave under the barrow), and
     need proper walls (drawn as underground rooms: rock round them, not open land). This replaces their row in decisions 2.
   - Emyn-nu-Fuin's pass 111421-111428 (MMapper +1, three of them sharing a cell with a storey-0 room): "very likely supposed to sit
     on the southern edge", like most of its up and down exits' rooms; it does not align perfectly. Step 4: lay the chain along the
     southern edge of those cells (squeezed or moved, storey 0, the land carrying it) so no room shares a cell, then show it.
   - General rule from this: rooms joined by compass exits change storey as a group; a group keeps its storey only where a member is
     really stacked.
