---
id: "FEAT.248"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FEAT.248 — Road surface kinds on country ways from the readings' ground.path
## Goal and scope

The user, 2026-11-12 (decision 10): wire the readings' `ground.path` first, free, no paid reading. 10,605 rooms name a way; the readings hold 2,832 rows on what the way underfoot is (2,167 distinct values) and none is used (paths are drawn as a trail's wear only). Sort the free words into a closed list of kinds (as `ground_families.json` does for ground cover) and wire a bake step to it:

grassy (overgrown, weed-grown; about 1,644 words, Road to Tharbad 166, Anduin vale 156, Old East Road 144), stony, dirt, rutted, gravel, paved slabs, white stone (Lórien, Rohan, Valinor; about 160), broken old paving (Númenórean roads; about 698). About 6,000 rooms in every road area are touched. Paint and data only; no model.

Owned: the closed word list data file, the bake step reading `ground.path`, the road paint in the ground layer. Related: FEAT.196 (land cover study, needs-decision) covers moss and tall grass by words; this job takes only road kinds and does not wait for it.

Example rooms: Road to Tharbad 120975, Old East Road 4470, a Númenórean road with broken paving, Lórien white-stone ways. Order of the whole decision: roads (this), then named plants and field kinds (FEAT.249).

## Acceptance

- Country ways show their kind where the reading names one: a grassy way reads grassy, a rutted way rutted, old paving broken, white stone white; ways with no reading look as today.
- The closed list and its mapping are a data file; unmapped words are logged, not guessed.
- No paid reading is run.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule tests: path word to kind, with the examples above; a bake-input check that all 2,832 rows map or are listed unmapped.

## Decisions and evidence

Source: kits study 2 (mume3d-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 22, decision 10 (roads first).

### User report, 2026-11-12: four road looks at one crossing (117089 Old East Road, Bree)

Screenshot: `storage-notes/user-shots/117089-old-east-road-2026-11-12.jpg`. Three rooms meet here (exits east, south and west),
but the ground shows four styles:

- a dirt road (tan, the way to the north-west);
- large pale flagstones;
- a band of small dark cobbles running east-west through the middle;
- lighter, larger flags again below it.

Each look should belong to one room or one way. Find which layer draws each style: the room's ground, the city ground,
the road ribbon of the way segments, and the neighbour room's ground. Then make one crossing read as one road, with
one paving per way and a soft change where a dirt road meets a paved one. Acceptance: at 117089 and two other Bree
crossings, no more paving styles than there are ways, and no band that no exit explains.

### Cause and fix of the crossing patchwork, 2026-11-13 (ThinkPad worker, branch feat/248-one-road-one-look)

Cause: a town street's floor is read room by room (tools/readings_materials.py floor_of()), so one road came out in
several looks. At 117089 the three Old East Road rooms all say "Paved with large stones": 117089 was read flagstones
(drawn as the paving's large flags), 117088 and 117090 cobbles (MaterialRule.street_floor() "cobbles", small cobbles);
the paved road ribbon (cobbles) runs east-west over the flags; a room whose words name no floor fell to Bree's area
`streets: earth` in the middle of a paved road. Same class in 17 road borders over the map (Guild Street, Dark Road,
Bear's Way, Mason Road ...).

Fix (data rule, at the reading): road_floors() in tools/readings_materials.py. A road = rooms of terrain CITY joined by
exits under one name. Its paved rooms (flagstones, cobbles) take the road's paving: the kind most are read as (more
stated wins a tie, then flagstones); a silent room takes its road's nearest named floor (basis `road`, new in
OverlaySchema.MATERIAL_BASES). Earth, sand and broken paving stay where the words say so: there the look changes at the
room whose words change it (the road ribbon already blends across that side). MaterialRule.street_floor(): a hand's
`streets: "paved"` keeps the words' cobbles (Mason Road 117624). Design call made by the worker, not Fable: majority
within the paving family only, words of another kind kept (no override of a stated change of surface).

Census: `python3 tools/road_looks_census.py [--list=N]` (map + overlays, seconds). Before -> after:
road borders with two pavings 17 -> 0; road borders with two looks 34 -> 9; roads with more than one look 18 -> 7;
crossings where one road changes 40 -> 13; crossings with more than one look (any road meeting) 119 -> 116.
The 9 left are words' own changes (Snake Alley broken/earth, Westhill Way cobbles/earth, Hummock Lane sand/earth ...).
Ratchet: tests/road_looks_ratchet.json (two pavings 0, crossings where one road changes 13; lower only).

Not done here (still this ticket's original scope): country ways' kinds from the readings' `ground.path`, and the
paved road ribbon drawing cobbles over a flagstone street (a ribbon style per floor kind would need the shader).

## Handoff / resume

Updated: 2026-11-13 (ThinkPad worker)
Commit: 597d26fe0 on feat/248-one-road-one-look
Implemented: one town road, one paving (above); ground.path country ways not yet
Validation: census before/after above; quick gate + handover check on arch; captures (play, wide) of 117089, 117090,
117624 Mason Road, 3896 Guild Street in arch storage-notes/feat248-2026-11-13/{before,after}. ThinkPad preview: edges step
baked, sides step stopped on the worktree's missing store heights.json (setup, not this change); the landing bake decides
Next action: verify the town-road part at landing; the ground.path part stays open (split it if wanted)
Blockers / unverified: none

### Country ways' surfaces drawn, 2026-11-17 (branch feat/road-surfaces, land cover track "roads and trails" step 1)

bake/road_surfaces.py decides each road room's surface and condition (lc-3 `road.surface`, else data/vocab/road_words.json over the
`ground.path` rows and the lc-3 quote, a street's floor, the nearest along the road, the area's sure vote, the terrain's) into cover.bin's
region texel (A bits 4-7, R bits 5-6); road_surface.gdshaderinc `road_paint()` draws them on the paint's routes and the road_line roads.
Census on the 11-17 map (4,789 road rooms): dirt 1,894, stony 764, grassy 701, rutted 295, gravel 286, paved 243, broken 235, mud 195,
cobbles 116, white stone 33, sand 27; by reading 1,179, words 585, street 57, road 2,020, area 224, terrain 724; conditions worn 2,963,
overgrown 935, kept 538, ruined 353; 1,622 ways' words name no surface ("worn trail", "small path": counted in cover.json, not guessed).
Step 2 (not built): kerb and loose stones as pieces, puddles, culture-specific trail looks. Town streets inside miniatures (Bree's
117089) are not land cells and keep their floors' look; this step does not reach them.


### Step 2, 2026-11-17 (branch feat/roads-step2): stones with depth, pools, kerbs

Shader only, from the bits step 1 bakes (no bake change). Captures before/after in sibling storage `roads2/side/` (rooms 12610,
1866, 117098, 11214, 111288, 112715, 101759 paved; 104560, 14395 mud; 100047, 112668 rutted; 21820 white stone).

- Paving and setts as a height field (road_surface.gdshaderinc road_stone_at()): per-stone height and tilt, worn domed tops, rounded
  arrises, chipped corners, ragged outlines, split flags, deep dirt joints with moss by condition, cracked and missing stones on worn and
  ruined ways, per-stone tone, grain and lichen; the normal from the height, joint AO and cast shadows under the relief's light in the
  colour (so the laptop preset has them); parallax near the camera behind Fine ground (road_stones_parallax(), 10 steps within 14 units,
  5 within 30). Courses now show to about a course and a half per pixel (mid view).
- Pools (road_wear.gdshaderinc): mud ways stand in puddles, rutted and ruined ones in a few, in the ruts and low spots; wet darker earth;
  the sky's sheen laid live by view angle (the land bake carries the pools as flat water in its pass 1). The paint's old wet-path
  puddle is replaced by these.
- Kerbs (road_wear.gdshaderinc): a raised row of edge stones along paved, cobbled and white-stone ways (broken: kept/worn only, half the
  stones), stones missing and grass by condition; none on footpath-wide ways; joints dropped where a junction turns the field.

Left (the user's later scope, 11-17): the same height material for gravel and stony ways (gravel in packed earth, embedded rocks) and height
for earth and rutted tracks (ruts sink, raised middle, puddle dips) keeping their look; town streets in the rooms' floors
(terrain_body.gdshaderinc paving(), cobbles(), broken_paving(): a separate path, the "carpet" look) to use road_stone_at(); loose stones
as PiecePlacer pieces; trails by people (the readings' builder words are not in road_words.json; nothing wired).

### Step 2b, 2026-11-18 (branch feat/street-stones): street floors, fieldstones, gravel and rocks

Shader only (road_stones.gdshaderinc, one height field included by the land's road_surface.gdshaderinc and the rooms'
terrain_body.gdshaderinc). Needs the landing's bake: the land bake draws the ways with the same code, and its far texels carry the
new kinds and light (without it the near detail is right, the far land keeps main's). Captures in sibling storage `streets/side/`.

- Town streets: the rooms' floors (flags, cobbles, tiles, marble, broken paving) are road_stone_at()'s stones with the parallax behind
  Fine ground, joint shading and AO in the colour (Laptop keeps them), the crowns' gloss. The look factor goes on the floors' sRGB colour
  as its sRGB equal (the land lays it on linear colour): laid straight, the floors came out twice as bright with black joints.
- Volume: the stones' own light in the colour by their slope (lit towards the relief's light, dark away), so the play camera and the
  bake see the domes, not only the near normal; the factor's divisor is the faces' and joints' mean, so near and far keep one light.
- Fieldstones (ROAD_STONES_FIELD): round irregular domes on a gently bent Voronoi lattice (the bend's slope well under 1: steeper, it
  folded into crumpled foil), earth and moss between. Worn, overgrown and ruined cobbled ways and a paved road over country ground draw
  them; kept ways keep cut setts and flags. A trial with every paved way and flag floor as fieldstones is in `side/flags-vs-field.png`
  for the user to choose.
- Gravel (bedded in the way's own earth) and stony ways (rocks set in the track, greyer than the earth, lit on one side, occlusion at
  their feet): the bed is the factor 1, the colour the bake laid, so the near detail no longer darkens the way round the figure.

Left: ruts and the raised middle with parallax (road_paint_one() is in the bake and has no eye vector; the ruts' normal and shade are
there); the street's edge against walls and verges (a darker foot, a ragged last row of stones); paving courses less like a grid from
above (road_course_y() bends them a little); the user's choice of flags or fieldstones for the paved country roads.

### Roads step 3, 2026-11-19 (branch topic/roads-4): loose stones, trails by people

- Street edges (darker foot, ragged last row; roads-3), kerbs and puddles (step 2) were already built in road_surface.gdshaderinc and road_wear.gdshaderinc; nothing new there. (FEAT.272 is the ways up/down ticket and FEAT.184 the water depth: neither holds a kerb or puddle spec.)
- Loose stones: CoverPlan.plan_road_stones() lays pebble pieces through PiecePlacer over a way's cells by the bake's surface and condition (ROAD_STONE_DENSITY: none on kept ways except stony/gravel/broken, most on ruined); CoverClutter keeps those within the paint's path distance 0.5 (thinned past 0.3).
- Trails by people: road_words.json `builders` / `builder_looks`; bake/road_surfaces.py builder_of() reads provenance.built_by (a way's {who, what} or a stated/implied builder) and turns a country way's stone: Elves white stone, dwarves tiles, Dunedain flags, orcs/trolls rough stones, hobbits fieldstones. 144 rooms change on the 11-19 map.
- Left: width and edge style by people (the region texel has no bit free for a people), the rooms' street floors' edge against walls (terrain_body paving), tests for the above.
