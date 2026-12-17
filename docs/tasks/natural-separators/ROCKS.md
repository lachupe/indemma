> Part 1 of the natural-separators study (rocks). Part 2 is STUDY.md. Copied unchanged from the first study.

# Rock separators and boulders: where they are placed, why they look bad, what to use

Read-only study, Indemma main checkout, 2026-10-23. No captures taken (code and data reading was enough). Counts marked (est) are estimates; the rest come from data files.

## 0. How a side gets rock at all
- Trigger: any side with no exit between two rooms. `MapPresentation._boundary_body` (tools/found_gd/rooms/map_presentation.gd:301) gives it a kind: `closed_kind` (:933) is rock for HILLS, MOUNTAINS, TUNNEL, CAVERN and water, stone for CITY/INDOORS, hedge for everything else. A step between raised and lowered floors turns a hedge into rock (:386-395). Hand data (`boundaries`) and reading data (`side_kinds`) override this.
- The map has 29,991 rooms. From map XML, closed sides (no exit that way, my count): about 5,550 on HILLS/MOUNTAINS rooms (3,194 with a room across, 2,360 with nothing across), about 2,900 on water rooms, about 8,700 hedge sides with a room across.
- Readings (data/overlays/readings_sides.json, from the room descriptions, tools/readings_sides.py): 1,936 rooms have entries. Boundaries: hedge 1,279, rock 1,049, stone 111, none 74. Finer `side_kinds`: cliff 689, wood_edge 450, thorns 396, fence 123, crag 107, brush 78, bank 76, sea_edge 74, scree 67, ruin_wall 8.
- Two drawing paths exist, switched by `view.surfaced` (src/runtime/rooms/map_room_view.gd:213, true when the baked land holds the room):
  - **Surfaced rooms (the baked land, box x 19..605, y -256..-1): `RoomBorders.build_land_border`** (src/runtime/rooms/room_borders.gd:310). The bake's land relief is the border and props "accent" it. `build_natural_boundary` (:44-53) returns straight into it.
  - **Not surfaced: the old bands** (`RoomBands.build_band`, src/runtime/rooms/room_bands.gd:88; `BandGrowth`, `SideKindBands`).
- The bake already raises the land at closed sides. data/world/surface.json `borders.sides`: ridge 2,142, step 2,091, bank 4,750, gully 656, stream bed 467 (bake/surface_borders.py, BORDER_KIND: rock ridge 2.4 high, mountains 2.1, hills 1.5, forest bank 1.0, field bank 0.8). The props are put on top of this.

## 1. Cases

| # | Case | Code site | Trigger | Models | Spacing, size | Count |
|---|------|-----------|---------|--------|---------------|-------|
| A | Accent "rocks" on a land border | room_borders.gd:191 ACCENTS["rocks"], accent_of :258, run :478 | mountains place, or hill in mountains (50%); no stated word | boulder, rock, rock_c, rock_tall, outcrop, grey_boulder, boulder_round_a, rocks_large (Kenney nature + Quaternius MegaKit) | pitch 1.6-3.0, height 1.0-2.3, in 1.3-3.0 from the cell line, run only +-7 of 8, two rows, gap 5.6 each side of any exit | ridge+step sides 4,233 room-sides (est ~2,100 edges), of which rock share perhaps 1,500 edges (est) |
| B | Accent "lip" (crag, cliff words, drop top) | same, ACCENTS["lip"] | mountains with a drop; styles crag/cliff/scree map to lip (:207) | outcrop*, grey_crag, rock_slice, rock_ledge | pitch 1.3-2.2, height 0.9-1.8 | cliff 689 + crag 107 + scree 67 room-side entries; word_cliffs 781 sides, only 273 cut into the land (planes_faces.json), 351 skipped because "a room stands beyond" |
| C | Accent "cairns" and "wall" (hills) | same | hills: cairns or mossy low wall by hash | boulder, rock_flat, cobble; mossy_wall_fragment_low/stepped | cairn pitch 2.2-3.6 height 0.7-1.4; wall 0.85-1.1 high | hills ridge sides (est ~700 edges) |
| D | Old band, rock side (`band_rocks`) | band_growth.gd:323-422 | not surfaced rooms, kind rock | ROCK_POOLS boulders (nature_kit.gd:348) | `band_places(key,1.5,2.4)` pitch, width 1.7-3.0, height 0.7-2.3 (60% at 1.1-1.8), 1-3 big ones 2.4-3.4; rubble | rest of the map outside the baked box, plus any non-surfaced room |
| E | Old band, cliff / crag / scree / ruin_wall | side_kind_bands.gd:68 / 214 / 172 / 405 | readings side_kinds | outcrop*, rock_tall, grey_crag | cliff only where the land steps by 1.0 or more; crag 0.7-1.4 high, width 1.1-1.9; scree 0.25-1.3 | as B |
| F | Cliff face as a border | room_cliffs.gd (build_cliff), RoomBorders.cliff_side :382 | land really steps across the side; accents skipped there | one faceted rock mesh | continuous | the 273 cut sides plus stepped sides (est a few hundred) |
| G | Free door in open hill country | room_sides.gd:244, open_door_kind :946 | door on open ground, name says nothing | short bank of boulders either side of the frame | DOOR_PIECE 3.4 | a few dozen (est) |
| H | Loose boulders, hills and mountains | terrain_dressing.gd:1026 dress_high_country | every HILLS (2,541) / MOUNTAINS (1,308) room not in a hand massif | crags, tors, boulders, strewn stones | mountain 4-6 crag groups of 3 pieces up to 7.5 high; hills 2-3 tors or boulders; 5-16 stones | about 3,850 rooms |
| I | Loose rocks, forest, field, water | terrain_dressing.gd:556 (1-3 per forest room), :1019 (4-7 stones in variant-2 fields), :281-291 (water stones) | terrain | rock_small, rock, pebbles | 0.5-1 spacing, small | 4,617 forest rooms, part of 8,881 fields, 2,300 water rooms |
| J | Caves and tunnels | CaveKit (not rock pieces) | TUNNEL/CAVERN | cave kit walls | out of scope | 3,900 rooms |
| K | Sea cliff, shaft liner | sea_cliffs.gd, shaft_liner.gd | sea edge with cliff; chasm | one rock mesh | continuous | ~19 sea_cliff sides |

## 2. Why they look bad, in code terms
1. **Separate pieces, never a mass.** A: pitch 1.6-3.0 against pieces about 1.7-3 wide; random pitch, random yaw, a 12% tilt, and a width taken from the pitch (`gap + 0.6`). Neighbours do not overlap, so the eye sees individual stones with ground between them.
2. **Holes are built in.** Pieces are dropped on the following conditions (band_growth.gd:360-395, run in room_borders.gd:478+): the slope is too steep (`band_steep_at`, "a stretch too steep is left out, broken"); `fit < 0.7`; the opening gap (5.6 wide, band thins to 0.35 over 3.5); `in_kept_clear`; the mesh is missing. Each of those removes one piece out of eight per side.
3. **Low.** Cell is 16 units (Grid.SIZE). Rocks are 1.0-2.3 high (cairns 0.7-1.4, crags 0.7-1.4). The band comment says "make the path look not passable" but 60% sit at 1.1-1.8, about a person, and lowered further near openings (x0.6). A 3.4-metre ridge in the bake (hills 1.5, mountains 2.1) reads as a grassy swell with small stones on it.
4. **A line.** A and C follow the side at 1.3-3.0 from the cell edge (ACCENT_IN), two rows, ending at +-7. The side is a straight 16-unit run of the grid; the land ridge below it wanders, but the rocks are placed on a ruler offset. Results: a dotted line per cell, repeating every 16 units, and every closed neighbour row reads as a fence of stones.
5. **Style.** Kenney nature-kit and Quaternius MegaKit rocks are smooth low-poly, one flat material, scaled non-uniformly (`crag()` stretches a wide rock up to stand like an obelisk). Next to the baked land, which has a real rock texture (assets/mountain, Rock030/Gravel040, CC0), they look pasted on.
6. **Words go unused for rock.** The side words are read (readings_sides.py), but almost all become the same lip or rocks accent. A "sheer wall" and a "pile of rubble" end up as the same boulder row.
7. H (loose boulders): scatter positions are random, so boulders sit at random in open ground. Fine as stones in a field, silly as a "crag group" of three stretched pieces. A hand massif already drops them (FEAT.71, "There is no need to add boulders").

## 3. Options

Models checked: assets/nature (kenney survival/forest/castle/graveyard/naturekit/dungeon, quaternius-megakit, megakit-rocks: Pebble_*, Rock_Medium_1-3), assets/props/meshy-mossy-stone (CC0: wall fragments, pillars), assets/wallkits/low_walls (Meshy, "licence: user checks"), assets/mountain textures (CC0 ambientCG). No cliff-wall or scree-slope model exists. Licences in data/asset-provenance.json.

| Option | Looks like | Needs | Effort | Fits |
|--------|-----------|-------|--------|------|
| 1. Land only (the user's rule: the land is the cliff) | Steeper, taller ridge or step in the height field, rock shader on its slope, no props | bake change in surface_borders.py (raise amp, make crest wander, steeper flank on rock/mountain sides; a rock-shader mask on slope); runtime: skip accents on sides where the bake gave ridge/step >= 1.5 | medium (bake, then a gated release) | A, C, B on level land, mountains and hills generally |
| 2. Continuous rock wall mesh along a wandering line | A cliff/rock wall 3-6 high, one mesh per run (faceted like build_cliff, whose code already makes "ONE mesh of faceted rock"), top broken, no gaps except exits | reuse room_cliffs.gd build_cliff on a run along `band_line` / the border crest; runtime only, no new asset | medium | cliff/crag words on level land (B, E), the user's own example; fills the 351 "a room stands beyond" cliff-word sides the land cannot cut |
| 3. Scree slope | Rock texture plus a spread of small stones over a banked ridge, climbing to a crest; low contrast with the land | bake mask (scree_albedo_height already in assets/mountain) plus the scatter in `band_rubble` | low | "rubble", "scree", "boulders" words (67 sides) and hills ridges without cliff words |
| 4. Dry-stone wall | Low continuous wall, 0.9-1.3 high | mossy_wall_fragment_* (CC0) already used in accent "wall" (pitch 2.3-2.6, `stretch`); needs sharing a line with the land and no gaps | low | hills with farms, field/town edges where words say wall; 13 "wall (stated)" fence entries |
| 5. Hedge or fence | Continuous hedge row or post-and-rail | accents "hedge"/"fence" exist (pitch 0.9-1.5 bush_large; fence.glb); make it one mesh strip | low | FIELD/ROAD/BRUSH hedge sides (8,700 est); 123 fence entries; 363 thorns |
| 6. Dense thicket or tree line | Trees close together with undergrowth between | `wood_edge` band exists (450 entries); tighten pitch (2.4-4.2 now) and add scrub strip | low | forest sides |
| 7. Reeds, stream or ditch | Water channel or reed bed along the line | bake already has `gully` 656 and `bed` 467 sides; accent "reeds" (pitch 1.6-2.6) for swamp | low | SHALLOW/marsh, wet names |
| 8. Nothing | Open ground, the exit is the only gap | skip the accent where the land already shows ridge/step and no word says barrier | trivial | tight cells, boulders in H, stray flat-land sides without words |
| 9. Fewer, bigger rocks | Keep boulders but one huge piece (4-6 m) every 12-16 units | needs new rock models (photo-scanned or Meshy; licence check) | high (assets) | only as accent on option 1 or 2, not alone |

## 4. Words in room descriptions
- Read already: readings_sides.py maps nouns to coarse+fine kinds (cliff/chasm/gorge/ravine/precipice/crag/rockface to cliff, rubble/talus/stone to scree, wall to stone, ruin to ruin_wall, slope/bank/escarpment/dike/levee to bank, hedge, brush, thorn/bramble/thicket, forest/tree/trunk/root to wood_edge, fence/palisade/stake/corral to fence). Evidence counts: cliff 605 stated + 19 implied, thorns 363 + 16, wood_edge 380, fence 50 + 13 wall, rubble 38, bank 24 + 15 + 10 earthen wall.
- Height words (low/high/tall) scale the band (`style_tall`) and `along` limits the stretch.
- Not told by the words: the bulk of the 5,550 hill/mountain closed sides have no stated barrier at all; the default is the terrain kind. Those are where option 8/1/3 apply, not a wall.
- The runtime maps cliff/crag/scree all to the same accent family (room_borders.gd:207: scree -> rocks, crag -> lip, cliff -> lip). The word information is thrown away for surfaced rooms.

## 5. Recommendation and order
1. **Default hills/mountain sides without words (A, C, the bulk): option 1 + 8.** Lift the bake ridge/step on rock sides and let the rock shader show on it; stop drawing the accent row where the land already has ridge/step >= 1.5. Rocks stay only as a few big clusters on the crest. Fixes holes, line and height at once; also ends the "line of stones on the grid".
2. **cliff/crag words on level land (B, E, and the 351 uncut sides): option 2**, a continuous faceted rock wall mesh along a wandering line (reuse build_cliff), 3-6 high, broken top, gaps only at exits. Where the land does step (the 273), keep the existing face (F).
3. **Scree / rubble words (67): option 3**, a banked ridge with scree texture and stones.
4. **Hill farmland and "wall" words: option 4**, continuous dry-stone wall (existing mossy fragments, no gaps).
5. **Hedge/forest/marsh sides: options 5, 6, 7** as continuous runs (tighter pitch, one strip mesh); small change, same idea.
6. **Loose boulders (H, I):** keep, fewer in hills, no stretched crag trios; models are fine as boulders (user: "as boulders they would probably do"). New rock models (option 9) only if the user still dislikes them after steps 1-2.
Old bands (D, E) only matter outside the baked box; do the surfaced path first, then reuse the same pieces in `build_band` or let the bake cover the rest.
