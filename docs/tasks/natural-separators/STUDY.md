# Natural separators: clear, natural, varied barriers on closed sides

Part 2 of the study (part 1: ROCKS.md, same folder). Read-only; no game code changed, no bake. Counts are from the map XML (`tools/store_paths.py map`, 29,991 rooms), `data/overlays/readings_sides.json` and `data/world/surface.json`; (est) marks an estimate. Date 2026-10-23.

The ask: on a closed side it must be clear that there is NO WAY in this direction (CLARITY), it must feel natural (NATURAL: no ruler lines, no repeated pieces) and not look the same everywhere (VARIETY). Doors, archways and secret exits must work with it (section 5).

## 1. Cases (besides rock) and where they fail

Closed side = no exit that way. With a room across (counts of sides, map XML): FIELD 4,010, FOREST 3,242, ROAD 791, BRUSH 695 (all "hedge" kind: 8,738), WATER 838, SHALLOW 280, RAPIDS 18 (rock/water kind: 1,136). Another 2,399 FIELD, 1,612 FOREST, 514 ROAD, 194 BRUSH, 599 WATER, 235 SHALLOW sides have nothing across (world edge, drawn as the same band). Kind picked by `MapPresentation.closed_kind` (tools/found_gd/rooms/map_presentation.gd:933): hedge for everything not rock or stone.

| # | Case | Code (file:line) | Trigger | Models, size, spacing | Count | Fails |
|---|------|------------------|---------|----------------------|-------|-------|
| H1 | Hedge accent on the baked land | room_borders.gd:199 ACCENTS["hedge"], accent_of :258-290 (field: fence 1 in 4 by hash, else hedge) | surfaced room (the box), FIELD/ROAD/BRUSH, no words | plant, bush_large, bush, bush_small (Kenney nature); height 1.2-1.9, pitch 0.9-1.5, 2 rows, 1.3-3 in from the cell line | about 5,500 sides (FIELD+ROAD+BRUSH with room across, 5,496) | CLARITY: 1.2-1.9 high, ends +-7 of 8, gap 5.6 each side of any exit; sees over. NATURAL: row at a fixed offset, 16-unit repeat. VARIETY: one 5-bush mix |
| H2 | Hedgerow run (old path) | room_hedges.gd:25 (HEDGE_SHRUBS 12, reach 2.6, wander 1.2, tallest 2.6), called room_borders.gd:68 | rooms not surfaced, closed hedge | up to 12 shrubs, tufts at foot | rest of the map (est ~3,000 sides outside the baked box) | wanders (good) but 12 separate shrubs, 2.6 reach, low |
| F1 | Fence | ACCENTS["fence"] :201; side_kind_bands.gd fence (post and rail 1.25 high, FIELD 1 in 4) | words "fence" 359 rooms; readings fence 123; hash for 1 in 4 field sides | fence.glb pitch 2.7, 1.0 high | 123 stated, ~1,400 by hash (est) | CLARITY: knee-to-waist rails, see-through, reads as "a fence you could cross"; straight run exactly on a line; built-run, same look everywhere |
| T1 | Forest edge / tree line | ACCENTS["trees"] :202 (3.4-5 high, pitch 2.4-4.2), side_kind_bands.gd:561 wood_edge | FOREST room (place forest) and word kind wood_edge (450) | forest trees, log now and then | 3,242 FOREST sides with a room across | CLARITY: trees every 2.4-4.2 are readable as a row you walk between; no undergrowth. NATURAL: row. VARIETY: same row for a whole forest (forest is 4,617 rooms) |
| T2 | Thorns / bramble | side_kind_bands.gd:37-41 THORN_PIECES, THORNS_LOW 0.9-1.6 | readings thorns (396; words: thorn 1,103 rooms, bramble 272, briar 99) | scrub_thorn, scrub_bramble, hedge_bramble | 396 | low (0.9-1.6), two deep with gaps; the wording says "impassable" |
| B1 | Brush | side_kind_bands.gd brush | readings brush 78 (undergrowth 625 rooms) | scattered low bushes, gaps | 78 | gaps by design: contradicts a closed side |
| R1 | Reeds / swamp | ACCENTS["reeds"] :203, pitch 1.6-2.6, 0.6-1.0 high; border_place :272 SHALLOW only | SHALLOW room (699; 280 sides across) | reed piece | 280 | knee-high clumps, dotted line; no wet ground cue; marsh words (451 rooms) not read: `readings_sides.py:121` makes them kind "water" (the water bounds itself) |
| W1 | Water edges | closed_kind: WATER/RAPIDS/SHALLOW/UNDERWATER = rock (:936); bake surface `water` 9,150 sides | water room beside land | rock bank pieces (see ROCKS.md) | 838 WATER + 18 RAPIDS across | a rock wall at a shore: wrong material for a river (3,361 rooms mention a river, 1,340 a stream) |
| G1 | Bank (earthen rise) | side_kind_bands.gd:58 BANK_HIGH 0.95, soft mound | readings bank 76 | mound strip | 76 + 4,750 bake `bank` sides | bake bank is 0.8-1.0: a swell, not a barrier |
| D1 | Growth door | growth_doorway.gd (flanks 3.3 high) | door "growth" | thick bushes either side of the gap | part of 1,057 outdoor doors | the only 3 m high growth we draw: the rest is shorter than its own gate |
| N1 | Nothing | hand `boundaries none` (map_presentation.gd hand_none, ~:947); `view.surfaced` skip | hand | none | few dozen | by design |
| L1 | Loose scatter | terrain_dressing.gd:556 (forest logs and stones 1-3), :1019, :281 | terrain | small | 4,617 forest | fine as dressing, but never a barrier |

Bake relief under all of it (surface.json `borders.sides`): ridge 2,142, step 2,091, bank 4,750, gully 656, bed 467, water 9,150, town 1,338, exit 29,025. Hedge sides get a 0.8 bank, forest 1.0: too little to stop an eye.

Common causes: separate pieces with ground between; heights 1.0-2.3 (a person is 1.8, the cell 16); one offset line 1.3-3.0 from the cell edge; pieces dropped at slopes and near exits so holes exist; one pool per terrain so each terrain looks the same; and the words are mostly thrown away (about 1,936 rooms have side entries; the other ~10,000 closed outdoor sides have no stated barrier).

## 2. What the descriptions say (rooms containing the word, prefix match, of 29,991)
tree/trees 7,108/6,005; river 3,361; dense 2,254; stream 1,340; bank 1,177; trunk 1,168; thorn 1,103; fallen 887; canopy 814; undergrowth 625; tangle 593; marsh 451; rubble 374; hedge 364; tall grass 360; fence 359; thicket 317; lake 289; bramble 272; ravine 260; impassable 259; log 253; reed 250; swamp 214; impenetrable 212; willow 156; brook 156; ditch 136; bog 104; briar 99; palisade 75; trench 46. ("wall" 6,421 is mostly indoors.)
Read by the code: hedge, fence, walls (ACCENT_WORDS room_borders.gd:208), and readings_sides.py kinds cliff, wood_edge (forest/trees/trunk/log/roots), thorns, brush (undergrowth, bushes), bank, scree, fence. Not read, or lost: impassable/impenetrable/dense/tangle (about 700 rooms, a strong "no way" signal), marsh/reed/bog (kind water, nothing drawn for it), ditch/trench/ravine-as-ditch, river as barrier on land sides, tall grass, canopy (a dense roof). Explicit "no way" words are the best place for the tallest, darkest barrier.

## 3. Captures of today (storage/tmp/natural-separators/cap; JPG in img/)
No captures could be taken. Two attempts: (1) the recipe (NVIDIA Vulkan) fails on this machine, the driver and kernel module versions differ (NVML "Driver/library version mismatch"; a reboot or driver reload fixes it); (2) a fallback on the Radeon with OpenGL compatibility built the first frames, then hung on a 15 s draw frame for over 30 minutes and was stopped. The study therefore rests on code and data, plus the illustrations below. Rooms chosen for a later run (all with at least two closed sides with a room across), view `name:room:orbit:90:0.45:60`: hedge 117386 (also 113972, 117935), forest 21176 (112459), marsh/reeds 15150 (105684), thorn brush 115279 (116936), water 60182 (6945), hills rock 117781 (1420), door in a hedge side 105526 (112803), hidden door in forest 2081 (14265). Re-run the recipe once the driver works.

## 4. Alternatives (illustrations in img/*.svg; models: assets/nature kenney naturekit/survival/forest, quaternius-megakit, assets/props/meshy-enchanted-forest, meshy-mossy-stone; licences data/asset-provenance.json)
| # | Approach | Looks | Have / need | Bake or runtime | Effort | Cases |
|---|----------|-------|-------------|-----------------|--------|-------|
| 1 | Land as barrier (img/approach-1-land.svg) | crest 2-3 m, steep flank, rock or earth shader | height field, rock textures (assets/mountain) | bake (surface_borders.py) | medium | hills/mountains default, forest bank, field bank; the base layer for all |
| 2 | Layered thicket (approach-2) | brush 1-1.5, shrubs 2-3, trees 6+, dark core, 6-8 deep | bushes, trees, hedge_bramble exist; a dark ground decal | runtime (accent/band) | medium | T1, T2, B1, D1 flanks, "impassable/dense/tangle" words |
| 3 | Continuous hedge strip, stone wall (approach-3) | one mesh strip 2.4 (hedge) or 1.3 + capstones (wall), wandering line | hedge/bush textures, mossy_wall_fragment_* | runtime | low-medium | H1, H2, F1 (field, village, hill farms) |
| 4 | Water barrier (approach-4) | channel cut 2 m, reed bed, meanders, ford at the exit | gully/bed in bake, reed, water shader | bake (depth) + runtime reeds | medium | R1, W1, streams and ditch words |
| 5 | Deadwood and root tangle (approach-5) | piled logs, root plates, 2-3 m, random angles | log, log_large, tree_log, Forest_Log_Fallen_Mossy, stumps | runtime | low | forests, "fallen", "impassable" |
| 6 | Continuous rock wall + scree (approach-6) | 4-6 m faceted face, cleft | build_cliff reuse (see ROCKS.md) | runtime | medium | rock cases only; listed for completeness |
| 7 | Variety by seed | pick approach and parameters per side from terrain + words + region + the edge hash, mixing 2-3 looks per forest | existing hash | runtime | low | all |
| 8 | Clarity aids | min height 2.4 (eye level 1.7 + margin), no gap wider than 0.8, dark core, thicker near corners, never a row of single items | rules | runtime tests | low | all |

## 5. Doors, archways, secret exits meeting a barrier
Data (map XML): exits with the DOOR flag 5,597; with a HIDDEN door flag 2,646 (secret). Outdoor: doors FIELD 802, FOREST 515, BRUSH 197, HILLS 190 (1,704); hidden FIELD 488, FOREST 331, BRUSH 103, HILLS 135 (1,057). Also CITY 493 / 197, INDOORS 1,700 / 622, caves 1,332 / 556. The XML has no door names; names come from the descriptions (door_name via MapPresentation).
Code today:
- `secret_door` = DOOR and HIDDEN (map_presentation.gd:1128). RoomDoors (room_doors.gd:154-211) builds the made-of look by name: fence doorway with timber gate (:188), burrow (:190), boulder leaf rolled aside (:194), fallen log swung aside (:204), growth doorway with flanks (:208, growth_doorway.gd FIX.247), else a box doorway. A secret door is the same leaf in stone grey or a piece of the wall (room_doors.gd:480, 499; `look_leaf` none for secret :110) and has no label (:214).
- Natural accents keep ACCENT_GAP 5.6 clear each side of an opening (room_borders.gd:174, :492) and RUN_DOOR_GAP 1.6 for doors (:574). Hand `boundaries: none` (room_sides.gd:446) opens a hidden door's side for a few rooms (Bruinen 7430, waterfall 7457).
Findings: (a) a door gets an opening with a tall frame, good; but for a no-door level exit the 5.6 gap is a visible hole in the row, which is how the user reads "a way". (b) With a continuous barrier the gap must be the only gap; today holes elsewhere make exits indistinguishable. (c) A secret door in a hedge or forest is not hidden: growth_doorway.gd has no secret case at all (grep: none), so a hidden door is drawn like an open growth door, or as a grey stone leaf elsewhere; about 1,057 outdoor hidden doors (est: those that are not a bare gap). (d) Hidden exits with no DOOR flag are plain exits: open.
Options (img/openings.svg): gate in a hedge: posts and leaf, hedge stays 2.4 each side (exists, taller flanks); stile or gap between two tall posts in a stone wall; cleft in a rock wall (dark, wall continues over it) and boulder rolled aside; ford with stepping stones in a stream; secret in a thicket: the barrier is complete from outside, a bush a little off the line hides a gap, an overgrown arch of trunks with hanging growth; revealed (leaf parted, gap shown) on discovery, as the existing Discovery mode does for doors. The exit's gap should be 2.6-3.2 wide, marked by taller flanks, never a hole in a low row.

## 6. Recommendation per case and order
1. Rules first (low): clarity aids (approach 8) and the exit gap rule; one test guarding "no gap wider than 0.8 except exits" (a rule, not map state).
2. H1/H2/F1 hedge and fence (5,500 sides): approach 3, a continuous strip 2.4 high on the wandering line, wall variant for hill farms and fence kept for stated words or village edges; 1 in 4 fence by hash dropped to 1 in 8 and raised to 1.3 with a second rail. Gate flanks stay.
3. T1/T2/B1 forest and thorns: approach 2 layers plus approach 5 deadwood; the "impassable/dense/tangle" words (about 700 rooms) get the darkest core.
4. R1/W1 water and marsh: approach 4; water sides stop being "rock"; read marsh/reed/bog words.
5. Land: approach 1 for hills/mountains and a 1.5-2 m forest bank in the bake (one gated release, bake only when it runs baseline check).
6. Secret exits: make the barrier whole, hide the gap behind a bush or arch; reveal on discovery.
7. Variety (approach 7) throughout: seeded per side, 3 looks per terrain.
Order: 1, 2 (cheapest big fix), 3, 4, 6, then 5. Approach 6 (rock wall) is in ROCKS.md.

## 7. Images
Illustrations (SVG, hand written; side view = along the closed side, 16 units wide, with a 1.8 person; top view = two cells, wandering line, exit):
- img/approach-1-land.svg - the land as barrier (crest 3 m, saddle at the exit).
- img/approach-2-layered-thicket.svg - brush, shrubs, trees, dark core, trail as the only gap.
- img/approach-3-continuous-hedge-wall.svg - one strip 2.4 m (hedge) with a gate; wall variant 1.3 m.
- img/approach-4-water.svg - cut channel, reed bed, ford at the exit.
- img/approach-5-deadwood.svg - piled logs and root plates.
- img/approach-6-rock-wall.svg - continuous faceted rock wall, scree, cleft at the exit.
- img/openings.svg - six openings: hedge gate, stile in a wall, rock cleft, ford, hidden gap behind brambles, overgrown arch (secret).
No photos (see section 3).
