# Natural separators: geometry and bake advice (FEAT.91)

Advisor: geometry and bake, 2026-10-23. Read-only study of branch docs/natural-separators (worktree natural-separators). No code,
bake or test run. Built on FACTS.md, STUDY.md, ROCKS.md, BANKS.md, PERF-CONTEXT.md and FEAT.91 "Decisions and evidence".
Units: 1 unit is about 1 m; a cell is 16 units; a fine point is every 2 units (bake/grid.py:36 FINE 8, surface_recipe.py:7 UNIT 2).

## 0. Five findings that shape everything below

1. **The chasm mechanism already exists, for deathtraps only.** `trap_features()` (bake/surface_features.py:53-91) cuts
   the lip of the room that walks into a deathtrap and lays a bed 9-14 units below (`DROP_DEPTH`, surface_recipe.py:43) in the
   trap's cell. A trap has no plate and no corridor, so no walk holds its land (surface_plates.py:62-77, surface_corridors.py:30-44).
   The Canyon Trail's fall rooms (6584, 6587, 119702, 119703) are not flagged DEATHTRAP, so they get a plate at trail height and
   the trail's exits into them count as walks. **Making "fall cells" traps for the bake fixes the canyon with existing code.**
2. **"Walked" includes the death step.** `side_facts.walked_sides()` (tools/side_facts.py:145-155) counts any compass exit with a
   target. land_features (land_features.py:133, 222-226, 266) and word_cliffs then skip the side. An exit into a fall cell or a
   deathtrap is not a walk. That one rule change frees part of the 327 / 139 / 31 / 49 skipped sides.
3. **The sloppy hill is one branch of one function.** `side_kinds_step()` (bake/planes_region.py:562-614) makes every
   unwalked pair with drop <= `FACE_DROP` 2.4 a slope (planes_faces.py:106). Above that, it is a face at `ANGLE_SLOPE` 40 degrees
   (planes_faces.py:112) unless the higher room is stony, or is hills with a drop >= 8 (:599-604). Hills of 1.5-8 units without
   stony words therefore come out as 40-degree grass.
4. **No face kind reaches the client.** cuts.bin has all 8 bits in use (bits 0/1 a cut east/south, bits 2-4 and 5-7 the
   crossings; ground_height.gd:54-57, massifs.py:562). rock.bin is read only by tools and checks (planes_faces.py:1883). The
   shader paints rock wherever the slope is over about 45 degrees (world_terrain.gdshader:1008-1012, BANKS.md section 1 row 7).
   Earth vs rock needs a new channel.
5. **A face is one vertical quad strip.** Ring 0 stands grid vertices on either side of a cut line (world_terrain.gd:459-500,
   RING0_SUB 4). A face therefore has no vertical rows, and undercuts, overhangs and hollows cannot be made in the height field.
   They need a separate mesh (section 2.8). Strata and lip are material work on the live face (perf/land-shader keeps faces live).

## 1. One rule owner per decision (the "refactor, not per case" principle)

The cases below must not grow seven new skip lists. Three new single owners are proposed. Each is the only place its decision
is made, and each has a contract test:
- **`fall_cell(room)`**: one predicate for the client and the bake, in space_rules_map.gd next to `deathtrap()` (:304). It is
  passed to the bake through settle_input.gd (:90-97, the `deathtraps` list, or a sibling `falls` list).
- **`walk_kind(exit)`**: walk / climb / death step. It replaces the ad-hoc test in side_facts.walked_sides() and the
  `rects_touch`+flags tests in surface_cuts.py:207-213. All bake callers import it.
- **`face_kind(edge)`**: rock / earth / soft rock (sandstone) / ice. It lives in a new bake/face_kinds.py and runs once
  after the land is final. It is the only writer of the tag (section 2.7).

## 2. Cases

### 2.1 Chasm beside a walked side (the canyon near the Warrens, and the general case)
**Mechanism.**
- (a) **Fall cells.** `fall_cell` is true when a room has no exit out (all exits none or NO_EXIT), its words match a fall
  pattern ("en route to the ground", "far below", "impact", "plummet", "falling"), and at least one compass neighbour exits
  into it.
  - FACTS counts 7 such rooms: 6584, 6587, 119702, 119703, 14534, 38168, 119698.
  - The bake treats them as traps. `trap_features` then cuts the trail's lip and the corridor into them goes away.
  - The client draws them like deathtraps: not drawn, entrance marked. The capture already shows "A DEATH" at 6573.
- (b) **Bed level.** Today the bed is `r.f - DROP_DEPTH` (surface_features.py:70). Better:
  - Take the lowest room within 2 cells whose name shares a word with the fall room ("Canyon": 6790/6791 at 1.4). If its floor
    is 6 or more units under the lip, use that floor.
  - Lay one area over the union of the contiguous fall cells and the gaps between them (`make_area("rect")` per cell, joined
    by a strip), sloping to that floor.
  - Every side of a fall cell that faces a non-fall room gets a cut. These are the canyon's far walls, so the trail looks
    across a real chasm to a rim.
- (c) **Safe edge strip.** The lip cut stands `PLATE_CLEAR` 1.0 unit off the trail's plate (surface_cuts `clearance`), which
  leaves a strip about 1-2 units wide. Make that `LIP_LEDGE` 1.5-2.5 units, wandering by the room's noise. This is the ground
  the props (a few stones, no fence) and the camera stand on.
- (d) **Death steps.** `walk_kind` returns "death" for an exit into a fall cell or a deathtrap. side_facts.walked_sides()
  leaves those out, so a stated `cleft north` on the trail is no longer "on a walked side". trap_features already owns that
  lip, so land_features must not also cut it: it gives way when a trap lip exists (one cut per side).

**Generalisation to the other walked-side skips.** None of the 327 + 139 + 31 + 49 sides is a death step except a handful. For a
true walk through a cleft or past a drop:
- **Cleft on a walked side (327): split rim, "natural bridge".**
  - The walk keeps its corridor tube (`CORRIDOR_HALF` 0.15 cell, about 2.4 units, mountain.py:46) plus a 1-unit shoulder.
  - The two stretches of the side on either side of the tube take the trench (`shape: trench`, land_features.py:227).
  - The path then crosses the cleft on a land bridge about 6-7 units wide, with cut faces down either side.
  - Guard: the blade rule (word_cliffs.py:63 BLADE_DROP 4 / BLADE_WIDTH 2 points) is met if the bridge is 3 points or wider.
- **Cliff up on a walked side (139): skip stays right** (side_facts.py:163-165: the peak a trail bends round). Instead, put the
  wall on the side's two flanks beside the tube, as in the cleft split, at full height. This makes the "gate" look: the trail
  passes between rock shoulders.
- **Drop on a walked side (31) and ledge on a walked side (49)**: the walk goes down. Keep `walked_order` (side_facts.py:162),
  which caps the drop at 4.6. Cut the flanks only.
- **Cleft rims beside a walk (709, drawn only as a strip).** Promote them from `order_only` (land_features.py:178-185) to real
  cut walls along the rims, stopping at the walked corner (`tile_targets` already ends them).
- **"Cleft here: no rims named and no walked axis" (595).** Rule for picking rims:
  - Rims are the room's unwalked sides that are closed, and either have no room across or a room across that is not lower.
  - With 2 or more rims, the room lies in a cleft: walls at those rims, height `d`.
  - With 1 rim, it is a wall.
  - With 0 rims, nothing is drawn, and the count stays as a report line.
- **Word cliffs skipped because "a room stands beyond" (351, word_cliffs.py:290).** When the gap between the foot line and the
  stand area beyond is 6 units or more, lay the wall as a **fin**:
  - Rise at the side's angle, hold for min(depth, gap - 4), fall back with `ROCK_FALL` 2.0 a unit (mountain.py:63) to the
    neighbour's floor. Add `rock_crags()` on top.
  - Under 6 units the land cannot hold it. Flag the side `mesh_wall` in the barrier record (section 2.9) for the client's
    continuous faceted wall (ROCKS option 2, room_cliffs.gd:454 `build_cliff`).
- **Smooth pairs of 1.5-3 units (659, no exit between)**: see 2.3. These become earth faces by class.

**Edge cases.**
- Doors: `doors.clearance()` and `doors.hold()` (bake/doors.py:73, :194) keep thresholds, and a lip cut never crosses a
  door's threshold. A portal on the far wall of a chasm is moved by hand, never by the rule.
- Secret exits: a hidden exit into a fall cell is still a death step.
- CLIMB exits: walk_kind "climb", a face at 60 degrees (planes_region.py:597).
- Ladders and ways down into the chasm (6790's ladder): the fall area must not cover the room below's plate. The plate wins
  (rooms are plated, traps are not).
- Water: a fall cell over water (the waterfall 7457) is excluded by the existing water clause (surface_features.py:61).
- Pits: the bed is a closed hollow. Add trap and fall beds to the pits outlets (pits.py:56-61 `outlets`), otherwise `fill()`
  raises it back.

**Validation.**
- New selfcheck `check_falls`: every death step has a lip cut 6 or more units deep over 60% of the side, and no fall cell has a
  plate.
- Existing checks: `verify_pits` / `check_pits` (selfcheck.py:832) with fall beds as outlets, doors `faults()` = 0,
  `blade_points` (shape_checks.py:688) unchanged.
- Contract test on a synthetic 3x3 map (trail, fall cell, floor room); no map state.
- Captures: 6573 from above and at eye level (compare with facts-canyon-*.jpg), 6051, 6791.

**Risk**: low for (a) to (d), which reuse trap code. Medium for the split rim (blades, corridor ends).
**Effort**: fall cells and death steps S; split rims, cleft rims and fins M.

### 2.2 Cliff up (mountain wall)
This case works (94% cut). Keep it as it is. Two additions:
- **Talus apron at the foot.** Below a cut 6 or more units high, add a fillet: a scree ramp 0.25 of the height wide at about 35
  degrees, its edge wandering.
  - Use the `TALUS` logic (mountain.py:73) only on points off plates and walks.
  - It gives the foot a natural line and it is where the scree texture goes.
- **Rock tag** from face_kinds (2.7).
**Effort** S. **Risk** low; keep the apron out of `PLATE_CLEAR`.

### 2.3 Sloppy hill becomes an earth cliff (the user: "more of a cliff")
**Mechanism (planes_region.py:562-614, side_kinds_step).**
- A per-class face threshold: `FACE_DROP_OF = {hills: 1.5, forest: 1.8, brush: 1.8, mountains: 1.5, field: 2.4, city: 2.4}`.
  Pairs over it are faces, not slopes. This takes in the 659 smooth pairs and the 227 sloppy hill sides.
- A new angle `ANGLE_EARTH = 78`: near vertical (cut) for unwalked hills, forest and brush pairs that are not stony, in place
  of ANGLE_SLOPE 40. Keep 40 only for field and city, which are soft and walked-looking.
  - The letter becomes C at 75 or more (planes_faces.py:1751), so surface_cuts cuts it (surface_cuts.py:206).
- Height: the floor difference, no change to floors. Barrier clarity comes from steepness, not from raising floors (heights
  serve play).
- **Level pairs (0-1.5, 595 hills sides): cuesta, not a dome.** Today border_relief makes a symmetric ridge 1.5 high
  (surface_borders.py:28, :62-77). Make hills and rock classes an asymmetric scarp:
  - 2.5-3.5 high (`BORDER_KIND` hills 3.0).
  - A cut face toward one side (a cut where the flank exceeds `CUT_LEAST` 1.5) and a dip slope back toward the other.
  - The side is chosen by the region's strata dip (2.6), else by hash.
  - The half width rises to `BORDER_HW_MAX` 6 where the gap allows (now 4.0, :35).
  - Result: no gentle swell, one steep earth face, natural and asymmetric.
- **Strata-ready geometry.**
  - Earth faces under 8 units: one cut, strata in the material (horizontal bands, by world y plus region dip).
  - Faces of 8 units or more: one **bench**, a second parallel cut 0.4-0.6 of the way up, set back 1.5-2.5 units, as massifs'
    "stepped" style already does (massifs.py). The bench carries grass and bushes (client dressing, BANKS option d).
  - Undercuts and hollows are mesh only (2.8). The height field cannot hold them.

**Edge cases.**
- Walked pairs stay slopes or walks (`G_WALK`).
- A door in an earth face: `doors.hold` keeps the threshold. The face splits round it, as word_cliffs does ("Doors beat side
  facts", word_cliffs.py:295).
- Water rooms: see 2.4.
- Bridges: fit_to_bake keeps faces off decks.

**Validation.**
- The C/T/S letter census in planes_faces.json `faces_by_why` (planes_region.py:1702) is a report, not an assertion.
- Rule test: no unwalked hills pair at 1.5 or more is a slope. It runs on a synthetic pair set (contract) and warns on the map
  load.
- `blade_census` and `pillar_plates` (shape_checks.py:722, :786) stay green. pits unchanged.
- Captures: 13060 (facts-hill-sloppy), 118776, 13124.

**Risk**: medium to high. Heights change across about 1,000 sides and walkability through corridors must hold. Needs the full
trial bake and the map tier at hand-over (memory: full suite before bake hand-over).
**Effort** M.

### 2.4 Steep bank by water
- Keep the shapes: the user dropped BANKS option (c). Tag them earth (2.7) unless hard words apply.
- New idea, **cut bank and point bar**. surface_rivers.py knows each river's course.
  - On the outer side of a bend (curvature sign against the bank), a closed side of a land room against a water room gets an
    earth cut 1.5-3 units from water level to the bank floor, undercut by the client skin (2.8) where near.
  - On the inner side, a gentle gravel bar: `water_areas` 0.4 a unit (surface_features.py:22-38) stays, with a gravel paint.
  - This gives variety from the river itself, not from a hash.
- Water closed sides stop being "rock" (closed_kind map_presentation.gd:933 is the client's part).
- Validation: the river and water checks in check_surface (selfcheck.py:513), and no water level change.
**Effort** S-M. **Risk** low (bank only, off plates).

### 2.5 Rock barriers as land (bulky, reaching into the space behind)
**Nothing across (18,433 sides; HILLS 945, MOUNTAINS 878, rock words).**
- Add a **synthetic barrier fact** per closed side with nothing across: `{kind: "barrier", way: "up", source: "terrain",
  trust rank below every word}`.
- Height by class: mountains 6-10, hills 3-5, rock words 4-8, all noise-varied. Feed it to the existing side strips
  (planes_region.py:998-1100, `side_strips_step`).
- The rocky branch already gives a mass with knolls, crags and a broken back (`ROCK_KNOLL`, `ROCK_EDGE`, `ROCK_FALL`;
  mountain.py:63-69). It builds only on free land (`owner < 0`) and reaches at most `SIDE_REACH_MOST` 32 units
  (planes_faces.py:167).
- The barrier reaches 8-24 units into the free cell, bulky and wandering, and never touches another room's stand area
  (`CONE`).
- Fields and forest get no rock: their barrier is growth (client). Optionally a 1.5-2 unit earth bank, already `bank`.

**A room across (19,608).** The gap between the two plates is narrow, 2 x (8 - plate radius).
- Rock and hills classes: `border_relief` becomes a **fin**. Raise the amplitude to 2.5-4, steepen the flanks (a cut where the
  step is 1.5 or more), and add `ROCK_MASS` crags (mountain.py:68) on its top.
- The fin's half width stays 1.6-4 (`BORDER_HW_MIN/MAX`, surface_borders.py:34-35).
- Narrower than 3.2 units, or where `ROCK_MASS` would cut a walk: flag `mesh_wall` (2.9).

**Mesh, not height field, when:**
- the words name an arch, overhang, natural bridge, balanced or leaning rock, or a cave mouth (none of these can be
  single-valued);
- the gap is under 3.2 units;
- the side is outside the baked box (old bands, room_bands.gd:88);
- a hand massif drops boulders (FEAT.71).

Big boulders as accents go **on** the land mass, never on the cell line: Rock_Medium 3.2 x 2.3 and rock_ledge 19.6 x 6.2 (FACTS
section 4), scaled 3-6 and set as 1-3 clusters at the mass's crest.

**Edge cases.**
- Exits: a closed side has none, but the barrier's ends must stop clear of the adjacent walked side's corridor tube
  (`walked_clearance`, mountain.py:328).
- World edge: clip to the box.
- Water: `side_wet` already blocks strips over ponds (planes_region.py:1010).

**Validation.** A new clarity rule over every closed hills, mountains or rock side: within 8 units past the side's middle 60%, the
land rises or falls 2.4 or more, or the side is mesh-flagged. It is a rule (synthetic test plus a warning count on the bake), not
a golden map. pits, blades and doors stay green.
**Risk**: medium (runtime of the planes stage; masses near corridors). **Effort** M, plus S for the fin.

### 2.6 Mountains: form and colour per region
**Region data.**
- data/overlays/regions.json already maps all 43 areas to 21 regions (misty_mountains, angmar, dunland, ...). Each map room has
  `area` (bake/mapxml.py:25).
- Add a `land` block per region, for example `{"rock": "granite|slate|sandstone|limestone", "tint": "6a5f55",
  "strata_dip": [deg, azimuth], "ridge_sharp": 0.62, "crag_amp": 7, "erosion": 0.75, "terrace": 0.0}`.
- Hand table: misty_mountains grey granite, sharp; angmar dark slate, broken; dunland and rohan edges ochre sandstone with
  terraces; trollshaws brown-grey sandstone and earth.

**Bake.**
- Mountain.py makes a region weight field on the mid grid, from the rooms' areas, blurred over `VALLEY_RADIUS` and warped by
  noise so no border follows a cell line.
- It blends the knob sets: `RIDGE_GAIN` and ridged sharpness, `CRAG_AMP`, `GULLY_K`, `PROFILE_POWER`, and a new `TERRACE`:
  h += k * (smooth staircase of h with period p), which gives mesas and benches where `terrace` > 0.
- The knobs are read at the mountain() call sites, so there is one field and no per-region code paths.

**Client.**
- New `regions.bin`, R8, 2 texels a cell over the same cells as paint_classes.bin (land_paint.gd:15-16, read the same way).
  The value is a palette index, dithered at borders by the bake.
- The shader reads one nearest texel and indexes a small palette uniform array (arrays are fine; PERF-CONTEXT: no dynamic
  vector index) for rock and high-rock colour, strata contrast and period, and dip vector.
- `mountain_rock()` (:213) and `face_rock()` (:729) use them. The strata coordinate becomes `h + dot(xz, dip)`.
- In perf/land-shader this is baked into ring 0's colour, so it costs nothing near. On live faces and far rings it is one
  texel fetch.

**Validation.** check_mountain (selfcheck.py:371) stays. A rule that every area maps to a region with a land block is a schema
test. Captures: 8260, a Dunland and an Angmar peak.
**Risk** medium: TERRACE changes heights, so it needs a full bake. Colour-only first. **Effort** M (colour), plus M (form).

### 2.7 Earth vs rock tag per face (BANKS option a)
**Format.**
- Widen cuts.bin to two bytes a point (RG8): R stays as today, G is the faces byte.
  - Bits 0-1: kind of the east cut. Bits 2-3: kind of the south cut. Values: 0 rock, 1 earth, 2 soft rock (sandstone), 3 ice.
  - Bits 4-5: the point's steep-ground material, used where the land is steep but not cut (T letters, gully walls, the 40-degree
    slopes that remain).
  - Bits 6-7: reserved (lip vegetation, undercut hint).
- world.json `surface.cuts` gains `"channels": 2`. The client reads RG8 where present and R8 for old bakes
  (world_surface.gd:392-402). GroundHeight's near window copies both channels, so `world_near_cuts` becomes RG and the shader
  reads `.g` in the same `texelFetch` (world_terrain.gdshader:423-427): no extra read.

**Writer.**
- New bake/face_kinds.py, run once in planes_faces_stage after pits fill. For every cut edge it takes the owners of its
  two points (owner and labels, or the nearest room), then applies the rule:
  - **rock**: MOUNTAINS, TUNNEL or CAVERN terrain on the high side; hard words (BANKS: cliff, sheer, precipice, crag, rock
    face, gorge, escarpment, chasm); a massif; a word_cliffs or land_features cliff; a trap lip of kind cliff; region rock
    granite or slate in mountain country.
  - **soft rock**: region sandstone, or "sandstone", "bluff", "red", "ochre" words.
  - **ice**: "ice", "glacier", "frozen" words.
  - **earth**: everything else.
- One function, one table. massifs.py, word_cliffs.py and surface_cuts.py keep writing only geometry.

**Shader.** On a live face, `.g` chooses between `face_rock()` and a new face_earth (warm strata, grass lip over the crest, which
rock_face() already hangs, and debris at the foot). The land bake (LAND_BAKE) reads the same byte for steep uncut ground. Without
a tag (an old bake), today's slope rule applies.

**Validation.**
- selfcheck `check_faces`: every cut edge has a kind byte.
- Rule test: the rule recomputed from inputs on a synthetic set (rock iff a rock reason).
- A report of counts per kind, as a warning rather than an assertion (expect about 880 soft-word plus about 590 no-word faces
  to turn earth, BANKS section 2).
- verify.py `verify_fine` checks that the cuts file size matches its channels.

**Risk** low: no geometry change and no refreeze of heights. Only one release is needed, because cuts.bin changes.
**Effort** S (bake) plus S-M (shader, shared with the shader track).

### 2.8 Face skins near the camera (undercuts, hollows, roots: the sandstone photo)
The height field cannot make these.
- The bake writes `cut_chains.json`: the cut polylines with top and foot heights and kind, from the same edges face_kinds walks.
- The client builds, off the main thread, a skin mesh for chains within about 60 units of the camera (ring 0):
  - vertical rows every 0.5-1 unit;
  - inward displacement by noise: undercut 0.3-0.8 at the foot of earth and soft rock, hollows, ledges every stratum period;
  - drawn with the face material in front of the land's own face, which stays as the fallback and the collision.
- room_cliffs.gd `build_cliff` (:454) is the existing faceted-mesh code to start from.
- MultiMesh is not useful here; one mesh per chunk of chains.
- Perf: geometry is cheap (a few thousand triangles near) compared with per-pixel parallax. Build off the main thread, never
  in room.sides (PERF-CONTEXT CPU section).

**Risk** medium (z-fight with the land face, seams at chunk ends). **Effort** L. Optional: after 2.3 and 2.7 are judged.

### 2.9 The barrier record: one contract between the bake and the client's accents
surface.json `borders.rooms` already gives a code per side (R, S, B, G, V, W, T, P, N, X, -). Extend it per side to
`{code, height, material (face_kinds), reach (units into free land), mesh_wall: bool, death_step: bool}`.
- room_borders.gd `build_land_border` (:310) reads this instead of inferring from terrain and bake codes:
  - it skips accents where `height` is 2.4 or more;
  - it builds the continuous mesh wall where `mesh_wall` is set;
  - it places the big boulder clusters at the crest the bake reports.
- This removes the disagreement between bake relief and client accents (the "rocks pasted on a swell" look) at its source.
- Test: a contract test that every closed side has a record and the client reads every field. No map numbers.

## 3. Performance and releases
- **Bake.**
  - Fall cells and death steps: negligible.
  - Synthetic barrier facts on about 18k sides add side-strip windows. Estimate +10-25% of the planes stage, to be measured on
    the trial bake.
  - The face_kinds pass is one sweep over the cut edges (seconds).
  - Region knobs are a field multiply, about free.
  - Benches and terraces add cuts, which feed the blade passes.
- **Client GPU.**
  - The face tag rides in the existing cut fetch.
  - The region palette is one nearest fetch on live faces and far rings, and baked near (perf/land-shader).
  - The face_earth branch must be compile-time gated (#define), not a uniform bool (PERF-CONTEXT rules).
  - Skins add triangles only near.
- **Client CPU.** Barrier records let room.sides do less: fewer accents where the land is the barrier. Mesh walls and skins
  are built off the main thread.
- **Releases** (memory: one release per batch; bake only when used):
  - Batch 1 = WP-G1 + WP-G2 (tag plus fall cells, little height change), one trial bake, the map tier once.
  - Batch 2 = WP-G3 + WP-G4 + WP-G5 (height changes), one trial bake, then the full suite before hand-over.
  - Region form (TERRACE) comes in batch 3.
  - Run `baseline.sh check` only in the release step.

## 4. Work packages (in order)

| WP | Goal | Size | Depends |
|---|---|---|---|
| WP-G1 | face_kinds.py plus the faces byte (RG cuts.bin) and the client read; rock / earth / soft rock / ice rule in one place; check_faces | S-M | none (the shader look is shared with the shader track) |
| WP-G2 | `fall_cell` and `walk_kind` (death step); fall cells become bake traps; bed from the room below; chasm area over contiguous fall cells; pits outlets; check_falls. Fixes the Canyon Trail | S | none |
| WP-G3 | Walked-side clefts and cliffs: split rim (natural bridge) and flank walls; cleft rims (709) as real cuts; rims rule for "cleft here" (595); fins for the 351 "room beyond" word cliffs | M | G2 (walk_kind) |
| WP-G4 | Hills earth cliffs: per-class FACE_DROP, ANGLE_EARTH 78, cuesta scarps for level hills pairs, benches on earth faces 8 or more units, talus aprons | M | G1 (so they draw as earth, not grey) |
| WP-G5 | Rock barrier masses: synthetic barrier facts into free land (side_strips rocky branch); fins with crags between rooms; clarity rule test | M | G4 (shared thresholds) |
| WP-G6 | Barrier record in surface.json borders (height, material, reach, mesh_wall, death_step); client accents read it; mesh walls in narrow gaps and for arch / overhang words | M | G1, G5; with the growth-barrier track |
| WP-G7 | Regions: `land` block in regions.json; regions.bin plus a palette in the shader (colour, strata dip); then mountain.py knob field and TERRACE (form) | M + M | G1 for the face palette |
| WP-G8 | River cut banks and point bars from the river course | S-M | G1 |
| WP-G9 | Face skins near the camera (undercuts, hollows, root lip) from cut_chains.json, built off the main thread | L | G1, G4; after the user judges G4 |

Recommended first track: G2 (smallest, visible, the user's named example), then G1, then G4.
