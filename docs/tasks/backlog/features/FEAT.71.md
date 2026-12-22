---
id: "FEAT.71"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/terrain"
legacy_id: "FEAT.71"
owner: "unassigned"
closed: "2026-10-24"
---

# FEAT.71 — Real mountain cliffs: cut walls and table tops (Preikestolen, the Grey Mountains), first the Misty mountain top round 8237

Request: the user, 2026-10-20: "What I sort of still wish for are actual straight walls, prejkestollen like cliffs and grey mountains.
Can we do this somehow? How do we need to adjust the terrain baking to make it produce real mountain cliffs in some areas? Somewhere
there we manually tell it to do so?" Then, on the picture at 8237 Trail over a Mountain Top (the peak with a ring of boulders): "Like
this mountain top, for example. There is no need to add boulders, this mountain could easily be such a cut cliff and walls."

Today: the land is one height grid (8 points a cell); the side facts' walls and the catalogue's land features are soft strips (a face at
most a cell wide, SIDE_FACE_MOST 16, the membrane smoothing the rest): steep rounded banks. The only vertical rock is a cut (cuts.bin)
drawn by MapRoomView.build_cliff(), and only on a room's own side between two rooms' floors (the old cliff letter).

The design (the coordinator's answer, 2026-10-20):
1. A strong wall fact (sheer, cliff, a wall of rock, with a height) writes a CUT in the stage: the land jumps its height in one point
   along a wandering line, flat or gently tilted on top, and the client draws rock on it. The strips' rules stay: never on a walked
   side, never over water, a cone off other rooms' stand areas.
2. A hand list of massifs (a new overlay): an area or rooms and a style: `sheer` (table tops and vertical walls), `stepped` (ledge over
   ledge, grey terraces), `spires`. In it the bake rounds the land between the rooms into plateaus parted by cut faces; the rooms'
   floors stay as solved.
3. The faces' rock: a grey banded stone on the cut faces of a massif (colder for the Grey Mountains); overhangs and lips are the dressing
   drawer's meshes. The dressing's boulder fields are left out on a massif's cut tops and faces (the user: "no need to add boulders").
4. The measures count a massif's faces as meant (not blades, not walked cliffs).

First area: the Misty Mountains round 8237 (Trail over a Mountain Top, 449,-55): 8216 Mountain Peak (138.75, up from 8235), 8238,
8239, 8206, 8211 Source of the River, 8236 A Crude Camp (its square terrace), 8240, 8253-8259.
Order: after terrain/word-facts lands (full6), as its own branch; measured and captured on that area before any other.

## Groundwork (the coordinator, 2026-10-20)
- The machinery exists: surface_bake.make_cut(poly, nlow, f_hi, f_lo, top, foot) makes a cut line (lattice edges, the crossing
  fractions); cut_fractions() writes cuts.bin's bits (bit 0/1 a cut east/south of a point, bits 2-4 and 5-7 where along the edge),
  and the client splits the land's quads on it (GroundHeight.split_height(), cut_bits()): a face in one point. The old solver made
  cuts for a room's cliff sides (room_cuts()), the deathtraps' edges ("trap") and the gorges under decks ("gorge").
- The planes-and-faces stage CLEARS every cut in its windows (planes_faces.write_world(): `cuts[J0:J1, I0:I1] = 0`,
  report cut_bits_cleared) and makes the faces as steep land instead. Since the stage runs over the whole map, the release world has
  no cuts: no deathtrap edge is a sheer face either (MAPEDIT.76's canyon).
- So step 1 is the stage writing cuts again: from its own faces where a strong fact or a massif asks for a wall (the face's top and
  foot lines, f_hi and f_lo from the solved land), through make_cut()/cut_fractions(), not cleared.

## As built: the first area (branch claude/feat71-cliffs-e4a5f5, 2026-10-20)
- `data/overlays/massifs.json` (new overlay): entries `id`, `style`, `rooms`, optional `area`, `reason`, `author`, `made`; undo with
  `"off": true` (kept for provenance) or by removing the entry. MS.1 = the rooms above, style sheer.
- `tools/massifs.py`, run by `tools/planes_faces_stage.py` (PF_MASSIFS=off leaves it out): each tile stashes its stand areas, walks and
  water inside the massif's window; after the tiles, the massif's land is laid and cut, so later tiles' blending cannot smear the faces:
  - each room's rect is a plateau at its solved plane, clamped to the rect; the line between two rects wanders by WOBBLE 3.5 units with
    each room's own noise (a nested or small built room stays square); a stand area always keeps the solved land;
  - the empty land in the massif's box (within 24 units of its rooms, no other room's cell) takes the nearest massif room's plateau
    (sheer); `stepped` makes terraces of the solved land instead; `spires` is drawn as sheer for now (the report's `drawn_as`);
  - the cone: no plateau rises over (or falls under) a non-massif room's stand area faster than 1.5 a unit; where it would, the land
    steps down in 8-unit levels, each a cut;
  - kept as solved and eased over 2 points: walks, water, and 2 points either side of a walked side (a compass exit, or up/down between
    rooms that share a side; CLIMB is no walk);
  - a cut on every edge where the land jumps 1.5 or more between two points at full weight, crossing at the line's own place (the
    rooms' scores, a score's zero, or the levels' contour) -> cuts.bin bits 0/1 and 2-7. C on a cut side in heights.json (never on
    a walked side). The world gets `massifs.json` (rooms, style, windows) for the client and the measures.
- Client: no new geometry. Surfaced rooms leave the cliff to the land's cut (MapRoomView.build_face() returns early), ring 0 draws the
  cut as a vertical face, and steep land already paints as mountain_rock (grey, in strata bands). WorldSurface reads massifs.json;
  GroundHeight.massif_style(); TerrainDressing strews no crags or stones on a massif's rooms. FeatureDressing skips boulder,
  boulder_field and scree there: branch claude/feat71-drawer (terrain/dressing-drawer merged with this branch), to land with the drawer.
- Measures: tools/shape_checks.py counts a massif's blades, cones and pillars apart (`massifs`: blades_meant, cones_meant,
  pillars_meant). ~/mume/storage/height-field/m1/near_census.py leaves massif points out of its three counts and adds a 4th, "in
  massifs: meant" (unchanged output for a world without massifs).
- Release bake 968d9904 (storage/height-field/cliffs/full, from full7's script) against full7 82d38294: MS.1 299 cut edges, 750 points
  moved (most 28.4); verify 0; walked_cliffs 20 = 20, steps 73 = 73, dips 29 = 29, grid_walked_cliffs 166 = 166, plates 0, pillars 0;
  blades near rooms outside massifs 63 (72), cones 4 (5), fin points 807 (827); near_census w2 [920, 398, 0] + 94 meant
  (full7 [958, 436, 0]), w3 [46612, 2125, 0] + 269 meant ([46759, 2272, 0]).
- Not done: the strong wall facts' cuts outside massifs (step 1's other half). That is whole-map work, after the first area is judged;
  the side strips stay soft. The faces show only in ring 0 (near the camera); farther out they draw as steep land.

## As built: the strong word cliffs, whole map (branch terrain/word-cliffs, 2026-10-21)
- The side facts measured on the FINAL land: planes_faces.py keeps each measured fact's probe (the land 1-4 units past the face, as
  SIDE_MET) and the floor's strip just inside the side in world points; the stage writes them to the world's `side_probes.json` and
  measures them again after the massifs, the word cliffs, the joins and the contract pass (planes_faces.json `side_facts_final`,
  `by_pass`); tools/shape_checks.py prints `side_facts_final` as a whole-map number. On main 1e1ef118c's land: the tiles met 293, the
  final land 276 (17 lost: 15 to the later tiles' blending, 2 to the massifs).
- 8303 Road through the Lower Pass was never measured: its north is shared with 101449 Trail to the High Pass (no exit between, 101449's
  words: "the mountain range that separates the upper and lower branches"), so the stage leaves it to the floors' order, and the
  order did not hold (16.3 against 17.1; `faced` in planes_faces.json lists every fact, met or not).
- tools/word_cliffs.py (run by the stage after the massifs, PF_WORD_CLIFFS=off leaves it out): a side whose fact is a wall kind (cliff,
  wall, rock wall, precipice, escarpment) of 6 or more from the hand or the readings (not a `rises` row), no walked exit across, its room
  in no massif and the side no up/down pair's (FEAT.74's steps own those): the land beyond is the floor at the side plus (minus) the
  height, held 6 + the height (8-16 units), then falling back 0.75 a unit over 12, the ends easing over 1.6 the height; the foot line
  half a unit inside the cell edge, wandering 2.5 units with the room's own noise (scale 20); a cut (cuts.bin) on every edge the line
  crosses where the land steps 1.5 or more; C on a side cut over half its middle. Kept: walks, the world's water and the sea, the
  corridors (corridors.bin), every room's stand area and stamped core (heights.json), the cone (1.5 a unit) off them. Skipped: a room
  beyond within the held depth not over the top (under the foot), a walk or water over 2% of the held strip, a side whose land would
  make a new blade point in its window. A room across with no exit (the stage's order) is allowed where it stands over the top: the
  step between the two is the cut.
- The client: heights.json rooms carry `side_facts` (letter -> [way, height, got on the final land]); RoomBands.cliff_side() is false on
  a side whose fact the land holds less than half of (FACT_FACE_SHARE), so that room keeps its border pieces (8303 north: rock row).
- The release bake 0b83b2aa (desktop storage/height-field/wordcliffs/combined, script ../release_combined.sh; main d3a2caf52 +
  terrain/updown-steps bc1a5a627 (FEAT.74) + this branch, tip 9b7e5a138) against c84c1d5c (waterspikes/full): verify 0; word cliffs
  773 strong sides, 90 cut (1431 edges, 81 letters C), skipped: a room beyond 592, a walk or water 58, an up/down step's side 15, a
  blade 18; side facts met on the tiles 290, on the final land 278 (lost 15: 13 to the later tiles, 5 more to the massifs and the
  steps, 3 won back by the word cliffs); the strong sides the stage left to the order 616, the land holds 59 (all 5 cut ones held).
  Measures (c84c1d5c -> 0b83b2aa, the steps' own in FEAT.74): blades 57 -> 62, cones 3 -> 2, fins 807 -> 672 points,
  grid_walked_cliffs 166 -> 125 and walked_cliffs 20 -> 22, steps 73 -> 88, dips 29 -> 37 (the steps' up/down pairs are climbs
  now, steps_cut 452), plates 0, pillars 0; near_census w2 [920, 398, 0] + 94 meant -> [1008, 482, 209] + 85. Suite 51 red of 384:
  new against c84c1d5c instance_cache_smoke (green alone), reach_preload_smoke (red the same way in 968d9904 and full7; c84c1d5c's
  suite did not run it), side_kinds_smoke (green with FEAT.74's 292508815): no new reds.
  Against FEAT.74's own bake (updown/full, the steps alone): blades 62 = 62, cones 2 = 2, grid_walked_cliffs 125 = 125,
  walked_cliffs 22 = 22, fins 688 -> 672: the word cliffs add nothing to those.
- Word cliffs alone against main 1e1ef118c (wordcliffs/a off, g on): lost 17 -> 14, blades 63 = 63, cones 4 = 4, fins 807 -> 802,
  near rooms 398 -> 367, grid_walked_cliffs 166 -> 167 (20805-20806 beside 20817's west wall).
- Captures (off screen, desktop storage/height-field/wordcliffs/caps/{c84,combined}; also before/g for the word cliffs alone): 8303
  north and eyes (the rock row back on its north), 20907 north, 18461 west, 1145 east, 8111 south.
- Not done: the 600 strong sides with a room across whose floors do not fit the wall (8303/101449): the floors' order is
  tools/room_planes.py's; the faces still show only in ring 0.


## As built: the floors under agreed word walls (branch terrain/word-wall-floors, 2026-10-21)

Why the floors' order did not hold (8303 Road through the Lower Pass, north, 10 units, under 101449 Trail to the High Pass):
tools/room_planes.py ordered a side fact hard only to a face's drop (FACE_DROP + 0.1 = 2.5) and pulled the rest with the soft amount
(W_FACT_AMOUNT 0.25) against the room across's prior (W_PRIOR 1.0) and its walks (W_MEET 1.0), while the speaker kept its floor
(W_FACT_STAY 8): the room across rose about a fifth of the way. 8303/101449 solved to 2.54, the hard floor. (FACT_MOVE_MOST is the
tiles' cap, not the global solve's; contradictions with the exits' up/down were only 15 sides, the steps' own.) In the proxy
(room_planes alone on 0b83b2aa's inputs): 673 strong sides with a room across, 76 over the top; ~330 sat at the 2.5 order.

The change:
- room_planes: an agreed wall (a strong word wall, word_cliffs' kinds, 6 or more, hand or reading, no exit between the two) whose room
  across agrees, by its own words on the shared side (a drop toward us, any source) or by the names (HIGH_NAME: high, upper, top,
  crest, ridge, summit, plateau, ledge, overlooking ... over LOW_NAME: lower, bottom, valley, ravine, canyon, depression, below ...),
  and neither contradicts: the order hard to WALL_SHARE 0.75 of the height (WALL_MOST 16), the amount soft to all of it; the lower
  room keeps its floor (W_WALL_STAY 200: at 8, the speaker's stay, the order sank lower rooms under their walks, dips 38 -> 68 in the
  proxy); the upper room stands at most WALL_WALK 6 over the rooms it walks to (its neighbours follow it up: 27 of the 30 new steps
  of 7 were those walks). 250 agreed walls (140 by the words, 110 by the names). Knobs: PF_WALL_AGREE off|facts|names|both,
  PF_WALL_SHARE, PF_WALL_MOST, PF_WALL_STAY, PF_WALL_WALK.
- word_cliffs: a room across standing ACROSS_SHARE 0.5 of the height over the top (under the foot) takes the cut between the two:
  the rooms and walks behind it are its own (the "room beyond" and walk tests look only at the strip between the foot line and it),
  and the laid land reaches its floor and no higher.

The release bake 7fad433d (desktop storage/height-field/wallfloors/c, script ../release_wf.sh, branch 5744bccfd) against
0b83b2aa (wordcliffs/combined): verify 0; word cliffs 90 -> 277 cut (3 -> 190 with a room across, 1431 -> 3410 edges, 81 -> 244
letters C), skipped a room beyond 592 -> 349; side_facts_final word_sides 616, held 59 -> 190, cut 5 -> 192 (135 of them held);
the measured facts met_final 278 -> 276. 8303 north: cut (19 edges, the whole middle, letter C), floors 15.9 / 23.3, the land
holds 7.0 of 10. Measures: blades 62 -> 63, cones 2 = 2, pillars 0, plates 0, walked_cliffs 22 = 22, grid_walked_cliffs
125 -> 128 (120843-121461, 15586-15599, 117139-117140 by upper rooms; 8303-8433), steps 88 -> 96 (the walk limit moves them one
room out), dips 37 -> 51 (2 to 5 units: rooms whose walked neighbours followed an upper room up, or a lower room such as 112730
Bottom of a Canyon), grid_over_grade 82 -> 93, overshoot 8 -> 10, fins 672 -> 732 points; near_census w2 [1008, 482, 209] ->
[1015, 489, 215]. Suite 50 red of 384: none new against 0b83b2aa (instance_cache_smoke green).
Iterations: a (room_planes alone, no walk limit): held 185 but cut 6 (word_cliffs skipped them); b (+ word_cliffs): cut 275,
held 191, steps 116, dips 47, grid_walked_cliffs 132; c (+ the walk limit) as above.

Not done: the remaining ~420 sides: no agreement in the words or names (many speak of land further off: Damp Forest's cliff west
over 113164 Bottom of a Ravine), held rooms (81), against the story solve (41), contradicted; the walk limit's dips and steps.

- The user, 2026-10-24: built; "What I see in the game is what I wanted. Except for a few bugs I saw, but they are likely fixed." New bugs get records of their own.
