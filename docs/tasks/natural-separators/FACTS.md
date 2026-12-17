# Natural separators: facts for the design (FEAT.91)

Read-only fact gathering, 2026-10-23, branch docs/natural-separators (main plus the study). No code or bake changed. Counts: map XML (29,991 rooms; storey 0 only unless noted), data/world/heights.json (floors, side letters n e s w: F flat, S slope, T steep, C cut face), surface.json `borders.rooms` (bake relief per side: R ridge, S step, B bank, G gully, V stream bed, W water, T town, P place, N tight, X exit, - none), planes_faces.json (main data) and the trial bake at storage/tmp/ledges-pits (planes_faces.json, side_probes.json, release.log). (est) = estimate. A "closed side" = no exit that way from either room. "Across" = the grid cell beyond holds a room on the same storey. North is y+1. Analysis scripts and raw outputs: storage/tmp/separators-facts/ (an2-an4.py, *.out).

## 1. Cases: detection, drawing, counts, space behind

Closed sides (room-sides, storey 0): 38,041, of which 19,608 have a room across and 18,433 have nothing across (open land the bake fills, or the world edge). "Free" = share with nothing across.

| Case | Detected today | Drawn today | Closed sides (room across / none across; free share) | Notes |
|---|---|---|---|---|
| Cliff up (mountain wall) | floor difference makes letter C in heights.json (CUT_LEAST about 1.5, STEEP_CUT 2.4 in bake/surface_recipe.py:31); words: tools/word_cliffs.py (781 sides >= 6 units), land_features walls (1,075); massifs (tools/massifs.py) | cut face in the land (cuts.bin, rock.bin), `RoomCliffs.build_cliff` room_cliffs.gd:454 where the land steps (RoomBorders.cliff_side room_borders.gd:382); shader rock_face() world_terrain.gdshader (grey, strata) | MOUNTAINS 1,443 / 878 (38%); letter C on 94% of MOUNTAINS sides over 4 units | the one case that already works |
| Chasm (next room below) | same C letters; cleft/drop features (land_features.py:213 cleft, :190 drop) | cut face plus trench shape (land_features.py:227); no "chasm" geometry as such | see section 2 | 2,151 closed pairs over 3 units, 1,980 are C |
| Sloppy hill | none: terrain default `closed_kind` map_presentation.gd:933 (rock for HILLS/MOUNTAINS) | bake ridge R 1.5 (hills) / 2.1 (mountains) or step S 0.8 x amp (surface_borders.py:28 BORDER_KIND, border_kind :50), boulder accent "rocks"/"cairns" (room_borders.gd:191-197) | HILLS 2,193 / 945 (30%) | see section 3 |
| Wall / ruined wall / building | CITY/INDOORS -> "stone" (closed_kind); words ACCENT_WORDS room_borders.gd:208; readings ruin_wall (8) | "stone" box walls and house fronts (room_sides.gd:255-274); accent "wall" = mossy wall fragments 0.85-1.1 high (room_borders.gd:197); bake T "town" 1,338 | CITY 879 / 1,003 (53%); INDOORS 2,688 / 4,131 (61%) | indoors/caves are out of the exterior question |
| Forest | terrain FOREST (+ words wood_edge, 450) | bake bank B 1.0 / gully G (surface_borders.py:28, :57), accent "trees" 3.4-5 high, pitch 2.4-4.2 (room_borders.gd:202); each tree a MeshInstance3D | FOREST 3,095 / 1,506 (33%) | codes: B 1,214, S 606, G 584 |
| Bushes / hedge | FIELD/ROAD/BRUSH default, words hedge (364 rooms), thorns (396 reading sides) | bake bank B 0.8; accent "hedge" 1.2-1.9 high, pitch 0.9-1.5, 2 rows (room_borders.gd:199); old path RoomHedges.build_hedge_run (room_hedges.gd) | BRUSH 663 / 188 (22%); ROAD 780 / 511 (40%); hedge share of FIELD below | |
| Fence in plains | words fence (359 rooms), readings fence 123; 1 in 4 FIELD sides by hash (accent_of :258) | accent "fence" 1.0 high, pitch 2.7, built straight run (room_borders.gd:201); fence.glb 330 tris | FIELD 3,946 / 2,367 (37%) | |
| Boulder out of nowhere | none: a boulder row is the hills/mountain default and cairns; loose boulders terrain_dressing.gd:1026 dress_high_country (about 3,850 rooms) | accents "rocks"/"lip"/"cairns" room_borders.gd:191-197, Kenney naturekit rocks 0.3-1.0 native, scaled to 1.0-2.3 | see HILLS/MOUNTAINS rows | |
| Water edge | WATER/RAPIDS/SHALLOW/UNDERWATER -> "rock" (closed_kind) | bake W "water" 9,150 sides, rock bank pieces | WATER* 1,186 / 1,077 (48%); 918 coded W, 255 none | wrong material at a river (STUDY W1) |
| Marsh / reeds | SHALLOW terrain only (border_place :241); marsh/bog words (451 rooms) read as kind water | accent "reeds" 0.6-1.0, pitch 1.6-2.6 (room_borders.gd:203) | SHALLOW 254 / 219 (46%) | |
| Thorns, roots, fallen trees, mist, webs, ice | readings thorns 396, brush 78; the rest only in BARRIER-WORDS.md (fallen 89, roots 210, mist 151 rooms) | thorns: side_kind_bands.gd:37; the others nothing | inside FOREST/FIELD rows | |
| Closed, no word (default) | the terrain default | as the rows above | about 10,000 outdoor (STUDY) | |

Free space behind (nothing across) by terrain, storey 0: HILLS 945 of 3,138 (30%), MOUNTAINS 878 of 2,321 (38%), FIELD 2,367 of 6,313 (37%), FOREST 1,506 of 4,601 (33%), ROAD 511 of 1,291 (40%), BRUSH 188 of 851 (22%), WATER* 1,077 of 2,263 (48%), CITY 1,001 of 1,882 (53%). So about a third of closed outdoor sides open onto land no room owns: a barrier can reach 8 units past the line there; for the other two thirds the room across owns the cell, and its own side is closed too (so the barrier can extend inside the neighbour's cell edge, but must keep to its floor and walks).

Bake border codes of closed sides with a room across (surface.json borders.rooms): HILLS S 1,246, R 601, W 121; MOUNTAINS S 892, R 225; FIELD B 1,824, S 963, V 155; FOREST B 1,214, S 606, G 584; BRUSH B 425; ROAD B 296, S 131. With nothing across: HILLS R 695; MOUNTAINS R 582; FIELD B 1,679; FOREST B 593, none 478, G 294.

## 2. Chasms

### 2.1 The canyon near the Warrens
The Troll Warrens fill x 345..364, y -51..-27 (149 rooms, storey 0). Two canyon candidates nearby, both in the Trollshaws:

**A. The ravine just south of the Warrens** (Narrow Ravine 6051 at 356,-55; Rocky Ravine 6057; Crook in the Ravine 6058, 6059; Forested Edge 6060; Dreary Forest 6061, 6063). Floors: ravine 12.3 / 9.0 / 13.6 / 11.8; forest rim 19.7 (6063, east of 6051), 11.5, 16.1. The ravine rooms are walkable FIELD rooms; its walls are the rooms beside. Facts: 6051 east side (to 6063, +7.4) is a C face, cut (side_probes: word_cliffs/reading, 10 units, cut true; planes faced e up, w up); 6051 west (to 6050 Warped Woods, floor -2.6 lower, so the "wall" of the text is the wrong way round) is C in the letters but the word cliff there was not cut (cut false, floor_at_side none: a room stands beyond). Sides read "cleft here d 6.0-9.6, w 3-4.8" for 6051, 6057, 6058, 6059, 6061: shape `trench` or rims need an unwalked side; the 709 "cleft rim: beside a walk" entries go in as orders and are drawn only as a strip. Result: faces exist on 3 of the ravine's sides, the ravine reads as a shallow notch (floors 9-13 against 10-20 rim), not as a deep canyon.

**B. The Canyon Trail, "the edge of a vast and deep canyon" to the north** (rooms 6572-6577 at 373..377, -64/-65; the canyon is 6584, 6587, 119702, 119703 "Canyon" and below it Canyon Floor 6790, 6791 at floor 1.4, Rocky Valley 6792-6794). This is the case the user means ("it was possible to add a cliffy chasm there"). Trace:
- The canyon cells are four INDOORS "fall" rooms with no exits out ("En route to the ground far below ... impact"); they are map rooms with floors 11.3-12.0, level with the trail (13.0-15.5). They are the only 7 sink-fall rooms of this kind on the map (also 14534 Some VERY Sharp Rocks, 38168, 119698).
- The trail rooms have an exit north into the fall room (6572 north, 6573 north, 6575 north, 6576 north all lead to 6587). So their north side is a WALKED side.
- Readings give them `cleft north, d 9.6, w 4.8, trust sure` (6572, 6573-via-drop doubted, 6575, 6576) and `drop north doubted`. In land_features.py:222-226 (`cleft` on a letter side) a walked side is skipped: the count "cleft on a walked side (skipped)" (327 map-wide, below). The cliff/drop kinds on walked sides are skipped the same (`cliff up on a walked side` 139, `drop down on a walked side` 31).
- The trail's north side is also an exit, so the bake draws "X exit" (the gap) there, and the fall room stands beyond (a room, INDOORS, terrain default stone box). The 3 rooms below (Canyon Floor 6790/6791) do get cut faces (6587 north to 6790: dz 10.3, C; 6791 to 6792: 7.3, C), which is why the floor shows but the canyon above it is a level.
- So: no chasm because (1) the chasm cells are rooms drawn as ordinary rooms at trail height (floor 11-12, not lowered), (2) the sides facing them are walked exits (the death step), so every rule that cuts a cleft skips a walked side, (3) the floor beneath is a different room two cells away with its own cut.

### 2.2 Skip reasons map-wide (planes_faces.json; main data and the trial bake in ledges-pits agree within 2)
word_cliffs (781 sides read, 273 cut; trial 275): a room stands beyond 351 (trial 350); a walk or water beyond 105 (103); it would make a blade 33 (34); an up/down step's side 17; no step of 1.5 across the foot line 2.
land_features (walls 1,075: cliff 333, cleft 698, drop 44; shapes: ledge 363, wall 1,003, corner 65, trench 167). Counts: cleft on a walked side (skipped) 327; cleft here: no rims named and no walked axis (not used) 595; cleft here: a rim a walk crosses (skipped) 10; cleft rim beside a walk (order, strip here) 709; cleft on side up/down (not used) 23/32; cleft doubted (never) 51; cliff "here" (not used: the exits make it) 544; cliff with no way said (not used) 712; cliff up on a walked side (skipped) 139; cliff doubted (never) 1,727; drop doubted (never) 1,150; drop on a walked side (skipped) 31; ledge on a walked side (skipped) 49. In the land (measure()): wall: skipped a room stands beyond 18, a room shares the side 493, met 60, unmet 7; ledge: skipped another room's higher side 98, no unwalked higher side 91, a room stands beyond 2, met 7; corner: beside a walked side 45, a room stands beyond 8, met 7; trench met 31, unmet 47, no probe 42. fit_to_bake dropped 29+29 walls and 30+36 shapes (bridge decks, others' walks).
Side facts: met 284, unmet 27, skipped 1,948, contradicted 102. planes: updown_neighbours 727 pairs; agreed_walls 250.
The trial release.log has stage timings only (no stats lines).

### 2.3 Map-wide: neighbouring rooms with no exit between them, by floor difference
Pairs counted once (storey 0, both floors known: 6,431 pairs). Letter = the first room's side letter (C cut face, T steep, S slope, F flat):

| floor diff | pairs | C | S | T | F |
|---|---|---|---|---|---|
| 0-1.5 | 3,134 | 68 | 1,866 | 29 | 1,168 |
| 1.5-3 | 1,146 | 486 | 506 | 119 | 34 |
| 3-4 | 482 | 415 | 29 | 32 | 4 |
| 4-8 | 1,143 | 1,072 | 28 | 35 | 7 |
| over 8 | 526 | 493 | 29 | 1 | 2 |

Over 3 units: 2,151 pairs, 1,980 (92%) already a cut face; 167 not (smooth S/T/F); over 8: 526, 493 cut, 33 smooth. 1.5-3: 659 smooth (S, T, F), 486 cut. Because the pair has no exit it is never a walked side, so all of these could take a chasm or cliff face; the limit is the neighbouring room's own plate, not the walk. Whether the space between is walked by a corridor (a way beside) is not measured here. By terrain (pairs over 3): MOUNTAINS 469, HILLS 504, FIELD 527, FOREST 323, WATER 119, ROAD 95, BRUSH 54.

## 3. Hills and mountains

HILLS closed sides with a room across (2,193), by floor difference:
| diff | sides | letters | bake code |
|---|---|---|---|
| 0-1.5 | 595 | S 401, F 133, C 48, T 13 | R 337 (ridge 1.5), S 192 |
| 1.5-4 | 609 | C 382, S 170, T 47, F 10 | S 441, R 85 |
| 4-8 | 596 | C 573 | S 463, R 61 |
| over 8 | 196 | C 184, S 11 | S 148 |
So drawn: below 1.5 a ridge (1.5 high, crest wandering) with a boulder/cairn row; 1.5-4 a mixed step, 227 of 609 sides smooth (S/T/F) = the "sloppy" ones (about 37 of them in the x 300-400 area); above 4 a cut face (98%). HILLS with nothing across (945): letter S with code R 661. MOUNTAINS (1,443): 0-1.5 164; 1.5-4 229 (C 166); 4-8 365 (C 354); over 8 455 (C 432); nothing across 878: S letter with R 554.

Mountain variation: knobs.
- Colour: global only. WorldTerrain.PALETTE (src/runtime/world/world_terrain.gd:351) rock_color 62625e, high_rock_color 83837d, scree_color 85806e, snow_color d8d9d4; uniforms world_terrain.gdshader:95-99. mountain_rock() :212-219 mixes rock and high rock by a 97-unit patch noise (x0.5), strata (53-unit noise on height x7, brightness 0.78-1.1), grain 0.84-1.06; face_rock() :728-736 strata 61 units / height x9 (0.74-1.08), cracks (0.66-1.0). No per-region, per-area or per-word colour exists; the only per-room tint is the room's ground tint (:244-247, "in the room's own tint"). All rock is grey; no ochre/red variant.
- Pictures: mountain_surface.gdshaderinc: MS_ROCK_TILE 13, MS_ROCK_TILE_BROAD 29, MS_SCREE_TILE 4.5, MS_SNOW_TILE 6, bumps 0.85/0.5/0.35, rock slope thresholds land 0.7-1.1 and mountain 0.30-0.52 (tangents), snow range knobs (MS_RANGE_PROMINENCE 55-100, MS_RANGE_DROP 45, MS_SNOW_LIE_MOST 16); textures assets/mountain (rock_albedo_height, scree, snow_normal; one rock picture).
- Form (bake/mountain.py): RIDGE_WAVES (110, 55, 28, 14, 7), RIDGE_GAIN 0.62, RIDGE_AMP (10, 0.3 per unit, 42), KNOLL_AMP 7 / KNOLL_UNDER (20, 50) / KNOLL_LIFT 0.25 (tors), CRAG_WAVES (21, 10.5, 5.2), CRAG_AMP 7, ROCK_FALL 2.0, ROCK_KNOLL (0.15, 12), ROCK_EDGE 4, ROCK_CRAGS, ROCK_MASS, PROFILE_POWER 0.4, GULLY_K 0.75 (GULLY_MOST 9), TALUS 1.5, FALL_DEPTH (9, 20) and FALL_REACH/FALL_UNDER/FALL_OF (the cliffs beside a mountain room), FINEST (6.5, 1.6), AREA_OF (MOUNTAINS 1.0, HILLS 0.45). One global parameter set; variety is noise only. Hand massifs (steps.json, 452 pairs) are the only authored shapes.
- Perf branch origin/perf/land-shader (not landed): see section 6.

## 4. Rock and growth pieces: models, counts, instancing
Sizes are native (before scale); scale_for() sets the final height from the accent's `tall`.

| Piece (accent) | File (assets/nature/...) | KB | tris | native w x h |
|---|---|---|---|---|
| boulder / rock / rock_c (rocks) | naturekit/rock_largeD/B/C | 6-8 | 80 / 85 / 72 | 1.02-1.07 x 0.32-0.57 |
| rock_tall (rocks) | naturekit/rock_tallB | 13 | 172 | 0.77 x 0.88 |
| outcrop, outcrop_b..f (rocks, lip) | naturekit/rock_tallA,H,I,C,G | 5-11 | 37-136 | 0.46-0.98 x 0.71-1.0 |
| grey_boulder, grey_crag (rocks, lip) | naturekit/stone_largeA, stone_tallB | 6, 13 | 80, 172 | 1.02 x 0.26; 0.77 x 0.88 |
| rocks_large (rocks) | castle/rocks-large | 15 | 150 | 1.35 x 0.50 |
| cobble_b, rock_flat (cairns) | survival/rock-b; naturekit/rock_largeE | 14, 6 | 156, 64 | 0.83 x 0.42; 1.10 x 0.29 |
| boulder_round_a/b, rock_slice, rock_ledge | megakit-rocks Rock_Medium_1/2; emaceart EA03 (not in this worktree: store) | n/a | n/a | 3.2 x 2.3; 3.0 x 1.9; 3.7 x 6.0; 19.6 x 6.2 |
| plant, bush_large, bush, bush_small (hedge) | naturekit/plant_bush* | 3-9 | 104 / 60 / 32 / 16 | 0.37-0.60 x 0.21-0.36 |
| fence | forest/fence | 29 | 330 | 1.10 x 0.40 |
| reed | naturekit/plant_flatTall | 3 | 32 | 0.27 x 0.28 |
| log | naturekit/log_large | 7 | 96 | 1.00 x 0.42 |
Trees (accent "trees"): NatureKit.TREES / FOREST_TREES pools (not counted here).
All rocks are 37-172 triangles: low-poly flat colour (the "pasted on" look). Final heights: rocks 1.0-2.3, lip 0.9-1.8, cairns 0.7-1.4, hedge 1.2-1.9, fence 1.0, trees 3.4-5.0, reeds 0.6-1.0.

Instances (est): boundary accents are drawn on the surfaced box (x 19..605, y -256..-1) which holds 29,180 of 29,713 storey-0 rooms. Room-sides by accent family (storey 0, kind by terrain): rock family 7,133 inside (4,531 with a room across, 2,602 free) + 116 outside; hedge/fence 7,582 (4,724 / 2,858) + 22 outside; BRUSH hedge 851; trees 4,545 (3,083 / 1,462); reeds 451. Pieces per side: run +-7 of 8 (about 14 units), two rows: rocks pitch 1.6-3.0 about 12; hedge pitch 0.9-1.5 about 23 (or fence pitch 2.7 about 5, 1 in 4); trees pitch 2.4-4.2 about 8; minus the exit gaps (5.6 each side of any exit) and steep/hole drops. Upper bound if every side is drawn: about 85,000 rocks, 190,000 hedge pieces, 36,000 trees; real number lower (a side with bake ridge >= 1.5 or a cut face has no accent; only the rooms near the camera are built, since a room view is built on demand).
How instanced: build_land_border places every piece as its own MeshInstance3D (room_borders.gd:639-664 `MeshInstance3D.new()` ... `holder.add_child(node)`; trees :524-559; hedge/rock band :110-156), each with its own ShaderMaterial (`view.shaded_material` :661) and meta tags (mark_border :669). No MultiMesh, no visibility_range, no LOD in room_borders.gd (grep: none). Contrast: terrain_dressing.gd batches scatter into MultiMeshInstance3D (:156-170, :362-381, :743-751, :829-835, :932-951) and sets visibility_range_end 60 (:956) or NatureKit.trial_range() (:405); the map_filler layer uses a reach (map_filler.gd:452). Trees get the shadow twin (nature_kit.gd:880-910, TREE_SHADOW_NEAR).

## 5. Captures
Eye level pitch 0.12 / distance 12; others pitch 0.3-1.0. Black frames for the ravine rooms (6051, tried twice) were skipped. All taken with the current main data (NVIDIA Vulkan recipe worked).
- img/facts-canyon-above.jpg - Canyon Trail 6573 from above: the trail bends at the canyon cells; the "canyon" north of it is level ground with a forest and a grey slope, no chasm.
- img/facts-canyon-eye.jpg - the same at eye level: horizon and a flat plain; nothing says "vast and deep canyon".
- img/facts-canyon-floor-cut.jpg - Canyon Floor 6791 (floor 1.4): the cut face the bake did make (grey cliff wall and a ladder) for comparison: the chasm exists below, the level above has none.
- img/facts-hill-sloppy.jpg - Hills of Eregion 13060, west side +1.9 (S): a grassy swell with scattered stones and a lake edge (judged from the contact sheet), easy to read as passable.
- img/facts-boulders.jpg - Green Hills 13124 (ridge R, floor diff 0.7): single stones and flat slabs set apart on grass beside a built gate; no mass (judged from the contact sheet, not zoomed).
- img/facts-fence.jpg - Grazing Fields 567: post-and-rail fence and field edges; low, see-through.
- img/facts-water-edge.jpg - Bend in the North Fork of the Bruinen 6760: a lake/river shore of squared water, with rock bank pieces.
- img/facts-marsh.jpg - Midgewater Marshes 4299: flat marsh water with mist, no reed edge visible.
- img/facts-mountains.jpg - Mountain Peak 8260 from 60 units: one grey rock palette with snow caps; faces and tors vary in form, not in colour.

## 6. Perf branch origin/perf/land-shader (not landed; read with git diff of the merge-base)
Changes src/runtime/world/shaders/world_terrain.gdshader (+236), mountain_surface.gdshaderinc (+107), ground_surface.gdshaderinc, adds src/runtime/world/land_bake.gd. Per point of section 3:
- Rock/cliff colour (face_rock, mountain_rock): same palette and same knobs; the mountain surface is worked out first and gated (MS_ROCK_GATE: gentle ground off mountain land reads no rock, scree or stone picture), and the ground's pictures fade under its rock. New colour/strata variants must go where `face_hint` takes the rock colour and in mountain_point(), not in the old order.
- Rock picture: sampled biplanar (two axes, 4 reads near, 2 where the bumps fade) instead of triplanar (6); bumps fade out past 0.5-1.5 units of land a pixel. A new rock texture or stratum map costs per read.
- Cut faces: ring 0 is drawn from baked colour and normal (LAND_BAKE, LAND_SAMPLED; levels of 64 and 192 units at 2048 texels, 32 texels a unit nearest); a cut's face has no texels from above so its rock, bump and snow stay live ("live cut faces", ms_facing()). So any face-specific look (strata, undercut colour, earth vs rock) must be live shader work on faces, while slope-driven looks on land would be baked once.
- Slopes: ring 0's own heights, cuts' steps included, feed the bake; the sloppy hill's look is thus baked colour+normal near the camera (prototype: no toroidal strips, dirty rects, warm-up yet).
- Accent pieces (props) are not touched by that branch.
