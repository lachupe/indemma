# The cliff along wandering lines (the second route): design, 2026-10-02

The user, on the first advice: "Let it be a cliff, nice looking one, with natural sides and natural rock and no
straight lines. We should eliminate straight lines in the nature."

An adviser's design, accepted as the plan by the coordinator. Nothing in it was run in Godot and nothing was edited
while it was written. Read for it: `docs/current/map-knowledge.md`, "The relief reading" (the old 7b-7g and both "As built": `git show docs-archive-d6:docs/relief-reading.md`); `src/shared/map/world_surface.gd`,
`world_terrain.gd`, `shaders/world_terrain.gdshader` with the world_surface, slope_light and edge_wander includes;
`terrain.gdshader` fragment (the floor's cut); `GroundEdges.land_spans()`; `TerrainFacts` (outline and constants
only); `MapRoomView.steps_across()` / `face_facts()` / `face_grounds()` / `face_seam()` / `face_march()` /
`face_seam_end()` / `build_cliff()` / `build_rib()` / `face_look()` / `face_material()`; `GroundRaster` mask
constants; `MapWindow.radius`; `tools/world_bake.py` `relief_land()`; the round 6 and round 7 READMEs, panels
04/06/26/42/43/56/57 and the singles; `faces-round6-client.json`; `data/world/relief.json`.

## Background: the diagnosis (from the first advice)

**The walls in 06, 42, 56, 57 have no land beside them.** In the block, 85 faces are over 16 high: 78 are "face
between rooms" and 7 "against the land" (none over 30). `relief.json` gives the same 78 pairs. The big wall of 06/56
is the lake row (450..453,-53) at 72-75 under (450..452,-54) at 120-123. The river wall of 42/57 is "On a River"
(430..439,-51) at 82-108 under y=-50 at 118-142. The land shader discards inside every built room's rectangle except
the wandering band of at most 3.6 (`world_terrain.gdshader` fragment, `marked > 0.5 && built_in_detail`). So no bake
change can put rock behind those faces. Of their 156 ends, 38 have an empty cell beside them; 104 empty cells touch
rooms 16 or more apart.

**The resolution facts** (the claim "2 texels a room, so the land cannot stand as rock" is half right).

- Texel pitch is 8 units: `Grid.SIZE` 16, `texels_per_room` 2, height.bin 2644x1244. So the ramp is 8 wide, not 4,
  centred on the cell line.
- The land already draws ramps of any height over those 8 units. The tan drape at the left of 43 and in the
  foreground of 56 is exactly that.
- What keeps land low beside rooms is the bake's own rule in `relief_land()`: `face_first` 12 a cell, so plus or
  minus 6 at the first texel, and the membrane for texels "between two rooms a climb apart"
  (`if bottom > top: land = value[k]`).
- The finest clipmap ring has 4-unit vertices (`WorldTerrain.FINEST`), so more texels a room would buy little.
  `texels_per_room` is global; do not touch it.

**The causes, ranked for the far panels.**

1. **Material and light.** Sampled from the singles: cliff rock averages (89,86,76) in 06 and (95,92,81) in 43. Land
   rock runs (104..121) in shade, (116,110,95) on the drape right beside the cliff in 43, and (185,180,161) lit. The
   cliff is one flat dark grey, about 20% darker than land of the same facing. From 240 units it is a dark rectangle
   on lighter land. In 06/56 the outline is drawn by this contrast, not by the sky.
2. **Level top and plumb ends.** The reading stands a row's upper rooms within 3 units of each other; the floor on
   top is flat green. A crest of 1.5 is about 3 px at 240 units and 7 px at 150.
3. **No flank at the ends.** Where the end cell is empty, the land is the membrane (about mid-height), so the wall
   stops on a vertical line.
4. **A plane on the cell's line.** Relief depth is at most about 5.8 on 50 of height, and every wall is parallel to
   an axis.
5. **Surface resolution.** Minor here.

Unsure: 04's brown boxes are not in the face census by name. They look like slabs, plinths or a local space's sides.
They were not traced.

Also: the game's window is 8 cells (`MapWindow.radius`), and past it the land draws rooms as 8-unit ramps. The
captures at 150-240 with everything built are stricter than the game. The capture's own radius was not checked.

**The first advice's three steps**, being built on the branch when this was written: step 1, one rock (a `"cliff"`
tone in `NatureKit.ROCK_TONES` so a tall face comes within about 8% of the land's steep rock, with a broad shade
along the row); step 2, land scarps at the ends (`relief_land()`, option `scarp_least`, 0 by default and 16 for
misty-block: a free texel within one cell of rooms 16 or more apart takes the adjacent rooms' levels weighted by
inverse distance to the power `scarp_power` 4); step 3, the row's skyline (`CLIFF_CREST` to (0.10, 0.3, 4.0), the
crest's wave squared with a third wave about 90 long, a horn on a rib at an end or break). Section 8 says what each
becomes.

## 1. The model

**Correction to the first sketch ("let the land be the cliff"): the land's surface cannot be the body near the
player.**

- Two adjacent rooms have no free texel between them; each holds its own 2x2 at its height. The bake has nothing to
  write there.
- The land's ramp is bilinear: 8 wide, with contours parallel to the cell line. A floor cut 1 unit inside the upper
  cell would hang 0.375 x drop over it (19 for a drop of 50).
- The clipmap's finest vertices are 4 apart (`WorldTerrain.FINEST`), so the land cannot follow a wandering line down
  a 50 drop.
- So there is no mask change and no un-discard. The land stays the far picture and the ends (step 2's scarps).

**What carries the cliff:** round 6's rock mesh, moved off the cell line onto two wandering lines. This generalises
the seam machinery that faces against the land already use.

- **Which sides.** A "cliff side" is a side between two unit rooms of the world frame, both `lies_open()`, with
  `face_look()` non-empty (crag or cliff, over 2.56), not a climb or ledge side, not walled. All heights, not only
  over 16: one rule keeps a row continuous.
- **Upper floor: cut.** `land_spans()` gives the side a stretch, and `land_sides[side]` is set to 2.0 (1.0 stays
  land). The floor discards outside `cliff_reach(p)`, a new twin beside `edge_reach()`: `CLIFF_WANDER` 4.5 x
  smoothstep(0.15, 0.85, 0.55 n(p x 0.045) + 0.30 n(p x 0.19) + 0.15 n(p x 0.71)). Features are about 44, 10 and 3
  units long. `PLAY_RADIUS` is 3, so 5 units are free.
- **Lower floor: not cut.** The rock's foot lies on it and hides its straight edge. The toe stands at
  `foot_reach(p)` = 1.5 to 5.0 from the line (the same noise, offset), sunk 0.25 as the scree's toe is now. This
  avoids two cuts having to agree, and water under a cliff (the lake, "On a River") keeps its surface.
- **The body.** `build_cliff()` columns run from the toe up to the seam point (`face_seam()` on the upper room's
  spans). Run is 2 to 9.5, mean about 6. A 50 drop is 80-85 degrees, 30 is 72-80, 16 is 60-75, 5 is a rocky slope.
  It is a cliff to the eye, leaning, with benches and talus as now. Height does not scale the reach, so adjacent
  faces of different heights join without a step.
- **What stays of round 6.** The benches, the ledge, the scree, the breaks. The crest moves to the seam branch (the
  "lip whose floor is the higher ground" columns). The shelf goes under the floor's edge.
- **Reads as rock.** Step 1's tone, plus a rock band on the floor: the last 1.5 units before the cut turn to the
  face's rock colour with noise, and scree colour runs 2 units beyond the toe.
- **The land's own shading.** It gives rock from 46 degrees and fully from 63
  (`rocky = smoothstep(0.3, 0.55, 1 - n.y)`), and lower in the alpine band. Over land-drawn rooms the room's colour
  keeps 55%; see S5.

## 2. No straight lines

| Line | What bends it | Start values |
|---|---|---|
| Top in plan | The upper seam | 0 to 4.5 in; 44/10/3 long |
| Foot in plan | The toe | 1.5 to 5.0 out; same noise, offset (101, 37) |
| Skyline | Step 3's crest, plus floor shoulders (S4): the upper floor sags towards the rim, the lower rises to the foot, through the edge lattice (`EDGE_LATTICE` 5, outside `PLAY_RADIUS`) | Crest to 4. Sag min(0.12 gap, 4), rise min(0.15 gap, 5), by a hash of the lattice point's map position |
| Ends | The seam runs round the corner into the next side's line (`face_seam_end()`'s diagonal case); against an empty cell, step 2's scarp | No plumb end where the neighbour is land or a cliff |
| Convex corner of two cliff sides | One quarter-round mass on the diagonal: `build_corner_lips()` generalised, replacing the two overlapping ribs | Radius = the two reaches |
| Concave corner | The two feet overlap in the lower room | — |
| Floor edge | The cut | — |
| Floor/rock seam | The rock and scree bands | 1.5 and 2 wide, noise 3 long |
| Equal heights along a row | The sag and the crest: rim range max(3, 0.12 gap) | The reading is untouched |

Faces against the land (FACED): cut along the wandering line again. That means undoing commit 9c58b424; round 7
showed the straight edge is worse. Lips stay round 6. Slabs (walls, trees, built rooms) stay straight: they are not
nature.

## 3. Ways through

- A climb or ledge side is not a cliff side: R.3's ledge builds as today. `land_spans()` already keeps that side
  (`RoomFacts.climb_side()`).
- For the principle, the side gets two stretches either side of the path (the shader has two a side): from the ends
  to `ledge_head()` plus or minus (`FACE_NOTCH` + 0.8). `land_past()` rounds the cut into the path, so head, foot and
  markers stand on uncut floor.
- The rows beside it end on a rib as now (`face_runs_on()` excludes ledges).
- `SteepWays` treads are on walked steps, not faces: untouched.

## 4. Far and near

- Past radius 8 the land draws the pair as its 8-wide ramp centred on the line. The near rock occupies -4.5 to +5
  round the same line. Same place, same tone (step 1).
- Change in `world_terrain.gdshader`: where steep > 0.55 (exactly a drop of 16 or more over 8), the room's colour
  share falls from 0.55 to about 0.1, so far cliffs are rock, not green ramps. This is map-wide but only on such
  steps.
- Optional: bend the height sample by the colour's own `bend`, away from built rooms. It costs vertex-stage noise;
  leave it last.

## 5. Discovery

- If the other room is not `drawn()`, the side is a land side: the existing seam face against the land's heights,
  with no crest, shoulder or corner mass from the unseen room.
- The cut and the body are built only by a built room.
- Unsure: whether `MapElevation.across()` already hides an undrawn neighbour. Check before S1.
- The bake's flat square under an unentered room is an existing trace, not this design's.

## 6. Files

- **`src/map/terrain_facts.gd`** (R.2's; this branch already added `land_side()`): `CLIFFED` beside
  NONE/MERGED/FACED, the `cliff_reach()` twin, and S4's lattice in `land_edge()`.
- **`tools/found_gd/ground/ground_edges.gd`**: `land_spans()` and `land_sides()` return 2.0 on cliff sides, add the ledge
  stretches, undo the FACED exclusion.
- **`edge_wander.gdshaderinc`, `terrain.gdshader`** (R.2/ground): per-side reach; the rock band; audit every
  `land_sides[side] > 0.5` (banks, margin, easing near line 1268) so that 2.0 is not treated as land.
- **`world_terrain.gdshader`**: one line (S5). No mask change.
- **`map_room_view.gd`**: `face_facts()` (`seamed`), `face_grounds()` / `face_march()` taking the side's kind and the
  other room's cell (the lower room builds the same points from `step.spans`), `build_cliff()` (toe and seam columns;
  `CLIFF_FORWARD` goes), `build_corner_lips()`, `build_rib()` only at breaks against slabs and ledges.
- **`RoomSeeding`, `RoomTrees`**: nothing seeded in the cut band or under the foot (`face_cut()`).
- **`tools/face_measure.gd`, `face_report.gd`**: the measures in section 7.
- **`tools/world_bake.py`**: nothing beyond step 2.

Who owns `world_terrain.gdshader` is not known here: `tools/claim.sh --list`.

**Data:** none new; no layer switch. This is a client rule for the whole game.

**Cost:**

- Draws unchanged.
- Triangles about +5% (corner masses), less the ribs removed.
- Floor fragment: one more noise octave, only on rooms with a cliff side. No new sampler, so web and
  gl_compatibility are safe.
- Room build time rises: 17 points x 7 marches on about 1,000 more sides. Run the serial tier.

## 7. Build order

- **S1, top line** (cheapest, no shader change): cliff sides become stretches with the existing `edge_reach()`
  (3.6); the face stands on the seam; FACED sides are cut again.
  - Panels: 26, 43, 50.
  - Measure: the longest run of the top line within 0.3 of an axis-parallel line (today 16 x N; target under 6).
- **S2, foot and bands**: `cliff_reach()` and the toe, the rock and scree bands, props kept out.
  - Panels: 26, 42, 57, 46, 48.
  - Measure: the same for the foot; share of a tall face's area within 0.5 of the cell's plane (target under 25%);
    props in the band 0; over/under.
- **S3, corners and ends**.
  - Panels: 43, 55, 51, 06.
  - Measure: unmet ends (33 in the block; target 10 or fewer); free vertical edges over 8 high (0); ribs (1,189 to a
    few hundred).
- **S4, shoulders**.
  - Panels: 06, 56, 57, 55.
  - Measure: rim range per row; longest level stretch under 12.
- **S5, far rock**.
  - Panels: 06 and 56 taken at the game's radius 8 against all-built.
  - Measure: pixel difference in the cliff's box; also find out what 04's boxes are.

## 8. What steps 1-3 become

- Step 1 (tone): kept, essential.
- Step 2 (scarps): kept unchanged; it is what the ends run into.
- Step 3: the crest is kept, on the seam. Horns give way to corner masses in S3.
- Round 6's `CLIFF_FORWARD`: unnecessary.

## 9. Risks, limits, fallback

**Risks:**

- Both rooms' copies must agree: everything has to be a function of map position.
- The 2.0 flag can leak into river banks and easing.
- A water room as the upper side: do not cut it; keep round 6's forward rim over its straight edge.
- Crowds larger than `PLAY_RADIUS` near a 4.5 cut (unsure how crowds spread).
- A map-wide golden re-freeze: about 2,800 faces.
- S4 touches the lattice rule that two rooms sharing a side stand at one height (cliff sides share none, but corners
  do).

**Will not fix:**

- A 50 drop is still a cliff, over at most 10 units.
- 04's boxes.
- Slabs' and ledges' own straight lines.
- The far land's straight ramps without the bend.
- Rooms that are not one cell, or in miniatures.

**Fallback:** stop after S1 + S2 on tall faces only (over 16) with reach 3.6. That needs no new noise and nearly no
shader change, and already removes the ruled top and foot.

## 10. Agreed with Architecture (2026-10-02), binding for the build

The ground files are Architecture's (R.2). It agreed that this branch edits `terrain_facts.gd`, `ground_edges.gd`,
`edge_wander.gdshaderinc`, `terrain.gdshader` and `world_terrain.gdshader`, on these conditions, which replace what
sections 1 and 6 say where they differ:

- **No 2.0 in `land_sides`.** A cliff side is said by a separate per-side mask: a second `vec4` uniform
  `cliff_sides` and a parallel array in GDScript. `land_sides` keeps its meaning, so no `> 0.5` test, today's or a
  later one, reads a cliff as land. (Only if the uniform budget forbids it: named constants `LAND_SIDE`,
  `CLIFF_SIDE`, a helper `is_land(v)` used everywhere and a test that no raw `> 0.5` on `land_sides` remains.)
- **A per-room gate.** The rock band and the extra noise octave sit behind a per-room uniform, on only for rooms
  with a cliff side: one coherent branch a draw. Per-pixel branches that diverge cost 13 ms on Intel Xe (the iGPU
  rounds). A `terrain.gdshader` variant goes into an iGPU round before anything lands.
- **`land_blend` / `ground_warp`** in `terrain.gdshader` are in the iGPU rounds' step 2': tell Architecture before
  touching that area (the plan does not need to).
- **The land.** S-18 (held for the user) moves the land at five places; whoever lands second re-bakes, and every
  capture names the land it stands on.

The plan was accepted by the main session ("RC: Indemma code review"), not by the coordinator as the head says.
