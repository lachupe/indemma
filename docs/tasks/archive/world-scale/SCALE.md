# Scale: one world, several readings (advice, 2026-10-23)

Read-only advice for the user's thought of 2026-10-23 ("Instances, indoors, smaller caves -> one scale. Outdoors,
mountains, rivers, plains -> second scale. Huge caves, immense chasms -> something in between"). Read on the
natural-separators worktree (main + study docs). Raw outputs beside this file: `words.out`, `words2.out`, `halls.out`,
`halls_top.out`, `km_per_cell.out`; captures in `cap/`.

## 1. Facts

### 1.1 The scale in use (one scale, everywhere)

| What | Units | Where |
|---|---|---|
| Cell (room) across | 16 | src/shared/core/grid.gd:12 `SIZE` |
| Storey (map level) | 4.6 | src/shared/core/grid.gd:14 `LEVEL_HEIGHT` |
| Figure | 1.7 (so **1 unit = 1 m at figure scale**) | src/runtime/bodies/entity_view.gd:22 `HEIGHT` |
| Door | 3.2 | src/runtime/rooms/portal_icon.gd:56; interior slab wall 3.2 (src/runtime/rooms/map_room_view.gd:1508); wall top "about 3.1 m" (data/world/readings/ceilings.json `edge`) |
| Street building (inside a town) | 4.4 to the ridge (pack native 7), at most 14 wide, 5.4 deep, at most two a room | src/runtime/rooms/room_town.gd:28-37, :15 |
| Town seen from outside (TownModel) | all of Bree in 16 units; house walls **1.25** high, 1.5-2.5 across; town wall 1.7; towers 2.7 | src/runtime/rooms/town_model.gd:15-34 ("a symbol at the scale of the map") |
| Entrance models (cave mouths, towers) | at most 8 | src/runtime/rooms/entrance_models.gd:84 |
| Trees | dressing at most 7.5; barrier trees 3.4-5.0 | src/runtime/rooms/terrain_dressing.gd:31; src/runtime/rooms/room_borders.gd:202 |
| Barrier pieces | rocks 1.0-2.3, lip 0.9-1.8, cairns 0.7-1.4, hedge 1.2-1.9, fence 1.0, reeds 0.6-1.0 | src/runtime/rooms/room_borders.gd:191-203 |
| Land heights | DEM step 240 -> 294 units (curve 0/0, 40/14, 90/54, 240/294); lifts HILLS +3, MOUNTAINS +6; step_max 2.4, climb_max 6.9; peaks about 310 | data/world/bake.json:715-750 |
| Land horizontally | **1 cell = 1.58 km** (median of 102 pairs of 15 named places; p10 1.38, p90 1.69; Bree-Weathertop 43 cells / 84 km) -> 1 unit = about 99 m | bake.json `named` vs map coords (km_per_cell.out) |
| Camera | perspective, fov 40 (camera_rig.gd:148); FAR 12,000 (camera_rig.gd:41); default frame 21 units tall (camera_controller.gd:141), combat at most 21 (combat_camera.gd:32), travel zoom at most 68.6, under rock 40 (travel_zoom.gd:51-54), overview 340 (camera_controller.gd:156); first person fov 72 |
| Walking | 0.33 s a cell (movement_timing.gd:15-17): 48 units/s, i.e. 170 km/h at figure scale, 17,000 km/h at land scale |

**Scale differences today: none upward.** Spaces (Instances) lay rooms on the same 16-unit cell
(local_space_root.gd:297, instance_surround.gd:54). The only factors shrink: `room_scale()` clamps to 0.01-1.0
(tools/found_gd/rooms/room_facts.gd:215), mild miniatures 0.70-1.0 (tools/found_gd/layout/relief_scale.gd:38-39); a room may be a rectangle of up
to 6 cells (src/shared/map/map_layout.gd:151). The one place a second scale already exists is the outside of a space:
TownModel and the entrance models are drawn "at the scale of the map".

### 1.2 What MUME implies

- **Outdoors a room is a stretch of land**: 1.4-1.7 km on average (above). A mountain of 3-5 km is 2-3 cells high at
  true proportion; we draw it 19 cells high (310/16): the land's vertical is already exaggerated about 6-10x over its
  horizontal, which is right for a game (mountains read). But measured against the figure (1 unit = 1 m) the land is
  100x too small horizontally and 10-17x too small vertically.
- **Indoors a room is a chamber**, whatever the distance: a hut, a cell, a corridor's stretch. Moria is 1,128 joined
  rooms (INDOORS 392, CAVERN 356, TUNNEL 316, WATER 28) over 55 x 96 cells, all at MMapper z 0; the real Moria is
  about 60 km across. So indoor cells are narrative units (a description), not distances.
- **Big spaces are spread over several rooms of one name** (halls.out, same name + terrain + joined): The Endless Stair
  22 rooms, Durin's Way 17, The Great Hall 16 (9242), Goblins' Pass 13, Chasm Trail 12, Great Hall 11 (96469),
  Vast Cavern 4 (8147-8150), A Large Hall 4 (800-803). Groups of 4+: INDOORS 255 rooms, CAVERN 182, TUNNEL 234.
- **Size words** (words2.out; adjective + space noun in name or description, e.g. "vast cavern", "narrow passage"):

| Terrain | Rooms | big only | small only | big in the name |
|---|---|---|---|---|
| INDOORS | 2,823 | 273 (10%) | 313 (11%) | 69 |
| CAVERN | 1,904 | 384 (20%) | 212 (11%) | 115 |
| TUNNEL | 2,012 | 178 (9%) | 347 (17%) | 73 (small names 139) |
| CITY | 1,042 | 78 | 47 | 3 |
| outdoor (FIELD..ROAD) | 20,000+ | under 1% | under 2% | 2-4 each |

  Outdoors size words are rare and meaningless for scale (the land is always large); underground they split the rooms
  into a clear small third, a big fifth (caverns) and an ordinary rest. Cues: "echo" about 70 caverns/tunnels,
  "crawl/squeeze/stoop" about 60.
- **An existing vertical reading**: data/world/readings/ceilings.json, cloud room heights, PROPOSALS loaded by nothing:
  709 rooms, verdicts high 252, low 181, very_high 105, out_of_sight 78, open 54, crawl 39; table high +4, very_high +8,
  out_of_sight +14 over the 3.1 wall; kinds rock 341, vault 236. The overlay field `ceiling_rise` is already read
  (room_ceiling.gd, instance_surround.gd, room_sides.gd). No code reads size words for horizontal scale.

### 1.3 Captures (cap/*.jpg, 1100 px)

| File | What it shows |
|---|---|
| bree-outside.jpg | Outside the West Gate of Bree (117095): Bree laid out in the world at street scale, houses 4-5 units, the town fills the view; the figure at the gate is a speck. Reads as "a village", not as Bree among the Bree-hills |
| fornost-gates.jpg | Before the Gates of Fornost (3373): Fornost as a TownModel symbol about 8 units on a plinth, **smaller than the shed** at the bottom left; hills as mounds 2-3 sheds high; a cave mouth beside. The two scales side by side, unexplained |
| moria-great-hall.jpg | A Great Hall (34276), Moria: the same 16-unit rooms and 3-unit walls as the alcove; "great" shows only as a few pillars |
| moria-alcove.jpg | Small Alcove (38018): the same box as the great hall |
| small-cave.jpg | Small Cave (966): the same box again, rock walls 3 high |
| hollin-road-eyes.jpg | Hollin Road (12639), eyes east: the Misty Mountains on the horizon read well (land scale works far off); a symbol mound with towers beside the road stands as tall in the frame as the range - a near symbol competing with the true landmark |
| hollin-road-orbit.jpg | same from the orbit camera: the range reads; near the river a walled grey plate (a space's footprint) and the mound symbol at two unrelated sizes |
| weathertop-trail.jpg | The Trail to Weathertop (4947), east: Weathertop (2 cells away) does not read as a hill at all - flat downs, a straight row of stones; the far range fine. Exactly where a landmark pointer (or a lifted landmark hill) is missing |

### 1.4 The mismatch, in short
- **Town vs land**: Fornost (a city) is drawn smaller than a farm shed; Bree outside is a full street-scale town whose
  houses stand as tall as the hills' first rise. The figure is taller than TownModel's houses (1.7 vs 1.25).
- **Mountains vs houses**: 310 / 4.4 = 70 houses high (truth about 400). Mountains read; the problem is the near land.
- **Barriers vs the figure**: rocks 1.0-2.3 and hedges 1.2-1.9 are hip to head high against a 1.7 figure: they read
  as walkable (the user's complaint is a scale fact: nothing closes a way that is lower than the one who walks).
- **Great vs small underground**: one box for an alcove, a cave and Moria's great hall; the size reading exists in the
  words and the ceiling proposals but nothing draws it.

## 2. Gameplay needs (why "indoors is the game")
- **The stage is one room**: combat, mobs, items, doors and exits happen in the room the figure stands in; the default
  frame is 21 units (1.3 cells). Everything a player reads (who is here, which ways are open, what lies on the floor)
  must be at figure scale and sized to that frame. This argues for keeping the 16-unit cell and the 1.7 figure.
- **Outdoors is travel**: a room passes in 0.33 s; the player reads "where am I, where can I go, what is ahead"
  (landmarks, ways, barriers), from the travel zoom (up to 68.6) or overview (340). Here the land scale wins: far
  things must be big and few, near clutter is noise.
- **Readability of ways**: an exit must look open, a closed side must look closed, at the zoom in use. A barrier
  must be taller than the figure (2.5x = about 4.5 units) or be land (a cut, a cliff, water) - never knee-high props.
- **The minimap** stays the MMapper grid: any scale idea that moves rooms off their cells breaks it and the walk.
- **Performance** (PERF-CONTEXT.md): the laptop is GPU-bound on land pixels; room.sides costs 9.1 s of a walk.
  Pointers and symbols are cheap; more full-size props are not.

## 3. Candidate designs

**A. One walk scale, honest props (status quo, tuned).** Keep everything; size barriers and props against the figure
(barriers >= 4.5 units or land), keep TownModel. Correctness: poor (Fornost < shed stays). Gameplay: fine in rooms.
Beauty: limited - the land keeps reading as a tabletop. Cost: S. Risk: low.

**B. Two layers: the walk at figure scale on a landscape at land scale ("the room is a node").** The cell, the figure,
the room's contents, its sides and the neighbours' near halves stay at walk scale. Everything beyond the near ring is
landscape: relief from the bake (already land scale), forests as canopy masses, settlements as symbols sized to the
land (a town about one cell, roofs 2-3 figures high so the figure never out-tops a town), landmarks (peaks, passes,
towers, towns, bridges) as **colourful pointers** at a distance: a banner, a smoke column, a lit beacon, a coloured
roof cluster, kept at a screen size within limits (semantic zoom) and fading into the model when near. Barriers on a
closed side become land where they can (cut, cliff, mass - FEAT.91 #9-#10) and walk-scale pieces only as the near
face, at least 4.5 units. Correctness: good where the eye looks far; the near ring is honest about play. Gameplay:
best of both. Beauty: the "natural" read comes from the land, not props. Cost: M-L (client). Risk: medium (the seam
between near ring and landscape; towns entered from the world must swap symbol -> Instance cleanly, which PortalIcon
already does).

**C. B plus scale classes underground (interior / hall / great underground).** A per-room `scale_class` reading drives
the vertical envelope and the dressing, never the cell: tight (crawl, narrow, small names: walls 2.4-3, ceiling low,
props 0.8x), chamber (the default), hall (big words, groups of 3+, ceilings high/very_high: walls hidden in dark,
ceiling +8 or lost, pillars 2-3 storeys, columns of light), great underground (vast/immense/chasm/out_of_sight, groups
of 6+: no ceiling drawn, fog and darkness beyond the group, a group drawn as one rectangle room of up to 6 cells or as
one space, the chasm deep as land, not as a box). Darkness and fog are the cheapest scale: a hall whose walls you
cannot see is vast. Correctness: very good for Moria and caves. Gameplay: rooms stay 16 units, the camera keeps
working (under rock at most 40); combat unchanged. Cost: M for the reading + M for the envelope. Risk: low-medium
(ceilings, lids and the window that hides other storeys must agree with a taller envelope).

| | Correct | Play | Beauty | Cost | Risk |
|---|---|---|---|---|---|
| A | low | good | low | S | low |
| B | good outdoors | good | high | M-L | medium |
| C (=B + classes) | good everywhere | good | highest | L in total, in steps | medium |

Rejected: different cell sizes per class (breaks the grid contract, minimap, Instances, exits, tests); scaling the
figure per class (combat, mounts, weapons all assume 1.7; a smaller figure in a hall is the same as a bigger hall at
far higher cost).

## 4. Recommendation
Do **C in steps, B's outdoor part first** where FEAT.91 is: the cell and the figure are the fixed ruler (1 unit = 1 m
for anything you touch); the land is a second, symbolic scale for anything you only look at; and the underground gets
its size from a reading, expressed as height, darkness and dressing - not as width. Concretely:
1. A rule for every separator: **"nothing that closes a way is lower than 2.5 figures, or else it is land"** (a cut
   >= 1 storey, water, a mass). This alone answers "barriers look low and walkable".
2. Settlements outside: one symbol scale - a town is about one cell, its roofs >= 3 units (never under the figure),
   a city about two cells; Fornost bigger than a shed. Inside: Instances at walk scale as today.
3. Landmarks as pointers at distance (cheap, readable, beautiful when coloured by region), full models only near.
4. The scale reading for underground and its envelope.

## 5. The scale reading (data needed)
One per-room field `scale_class` in {tight, chamber, hall, great, land}, from (in order): a hand value; Instances'
kind (house/hut -> chamber); outdoor terrain -> land; ceilings.json verdict (crawl/low -> tight, high/very_high ->
hall, out_of_sight -> great, open -> land); same-name joined groups (3-5 -> hall, 6+ -> great when underground); size
words in the name, then the description (words2's patterns, adjective attached to the room noun only); chasm/abyss
words with a fall below -> great. Output: data/world/readings/scale.json with evidence per room, and an overlay field
the client reads. Expected counts (est.): tight about 500, hall about 600, great about 150 (Moria, the big caverns),
the rest chamber or land.

## 6. Effect on the FEAT.91 packages
| # | Package | Change |
|---|---|---|
| 4 | Growth barriers | heights from the figure: the barrier mass >= 4.5 units (scrub 2-3 + trees 5-7 behind), not 1.2-1.9 |
| 5 | Chasms | depth by class: land chasms by the land (storeys); underground chasms in `great` rooms drawn without a bottom in view (fog) |
| 7 | Hills as earth cliffs | an earth scarp >= 1 storey (4.6) reads closed; under that the side must carry a barrier |
| 9-10 | Clefts, rock masses | a mass's height >= 2.5 figures by rule; they become the main way to close outdoor sides (land, not props) |
| 11 | One barrier record per edge | add `height` and `class` to the record; the height rule above is the record's check |
| 14 | Mountains by region | unchanged (land scale already) |
Order is unchanged; add the height rule to 4, 10 and 11 as their acceptance test.

## 7. Work packages
| WP | What | Size | Needs |
|---|---|---|---|
| WP-S1 | **Height rule for separators**: a contract test "a closed side is land or >= 4.5 units", folded into FEAT.91 #4/#10/#11 | S | - |
| WP-S2 | **Settlement symbol scale**: TownModel/entrance models sized to the land (town ~1 cell, roofs >= 3, Fornost a city); a ladder test figure < door < house < town symbol < hill | S-M | - |
| WP-S3 | **Scale reading** (tool + data): scale.json from ceilings, groups, words, Instances; counts checked by hand on 20 rooms | M | - |
| WP-S4 | **Underground envelope by class**: ceiling/wall height, darkness and fog reach, pillar and prop size per class; great groups as one rectangle room or one space | M | S3; ceilings work |
| WP-S5 | **Landmark pointers**: banners/smoke/beacons/roof clusters for towns, towers, passes, peaks at distance, screen-size limits, fade to model near; MultiMesh, one material | M | S2 |
| WP-S6 | **Semantic zoom outdoors**: at travel zoom and beyond, near clutter (scatter, small props) off, canopy masses and pointers on | M-L | S5; perf/land-shader |
| WP-S7 | **Captures and walk check** on the laptop: the eight scenes of 1.3 before/after | S | each |

Cost notes: S1, S2 are client-only, no bake. S3 is a tool and data file, no bake. S4 touches ceilings/lids (the
storey window). S5/S6 reduce GPU work at travel zoom. None changes the grid, the walk or the minimap.

## 8. Own ideas
- **Darkness as scale**: underground, the light radius is the room's size cue (tight: walls in the lamp; great: no wall
  in reach). Already cheap.
- **Sound of size** (later): echo for halls and great rooms from the same reading.
- **The horizon as the second scale's proof**: from a road, the Misty Mountains should fill the upper third of the
  frame at travel zoom; a single rule check on the captures.
- **Name a scale at the door**: entering a `great` group, glide the camera out to its limit once (the travel zoom
  under rock, 40), so the player feels the hall.
