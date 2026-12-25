---
id: "FEAT.322"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.322 — Battlements and tower tops: wall-walk and tower-top pieces from the room's words
## Goal and scope

The user, 2026-11-19: "Dig that mapedit ticket about battlements, refine and design models we can generate and use for
battlement-rooms in general. Also for 'top of the tower' rooms." Earlier, at Crumbling Battlement 116945 (MAPEDIT.619): "we need
battlement models or room handlers. There should be smallish walls and embrasures or this teeth"; at Tower at the Gate 17856/17860
(MAPEDIT.714, 715): "this room should be this battlement when we finish battlements"; at Castle Yard 5047 (MAPEDIT.683): "a castle,
ruined castle, with rubble and castle walls ... This room and up of it too".

Goal: every room that stands ON a wall (a wall walk) or ON a tower's top, open to the sky, is drawn as that: a floor with a
crenellated parapet (merlons and embrasures, the "teeth") on its closed sides, low enough to see over, standing on the wall or the
tower below it, in the stone (or timber) of the people who built it and in its state (kept, worn, ruined). Never a room-high walled
box, never a bare ledge, never a floor floating over a street.

Owned paths (the implementing worker confirms them): a new bake rule `bake/battlements.py` (the room kind and the side pieces it asks
for), `bake/side_kits.py` (`parapet()` lays the module row instead of the plain course), `tools/found_gd/edges/kit_face.gd` and
`tools/found_gd/rooms/map_presentation.gd` (`wall_top()`, `parapet_make()`: retired into the bake rule), `src/runtime/rooms/low_wall_run.gd`
(the game's parapet fallback, deleted once the bake lays it), `src/runtime/rooms/room_plinths.gd` (the wall's mass under a walk).
Models: [model requests](../../../model-requests.md) rows `module:battlement-crown-numenorean`, `module:battlement-corner-numenorean`,
`module:battlement-mannish-ruined`, `module:breastwork-timber-stakes`; prompts in
[batch battlements](https://github.com/lachupe/indemma-knowledge/blob/ba1e0ec84869100e40752a91cf72d4dbe1108336/generations/image-batches/2026-11-19-battlements.md).

Linked: MAPEDIT.619 (116945), MAPEDIT.683 (5047/5046, the old castle of the Lone-lands), MAPEDIT.714 and 715 (Tower at the Gate);
FIX.71 and FIX.441 (the wall-top rule and its low plain course, done), FIX.446 (client leftovers: the wall top is still decided by
the game), FIX.535 and FIX.545 (the city ring and its crenellated town-wall module: the wall seen from the street, not this ticket),
FEAT.272 (ways up and down: the yard-to-wall stair), MAPEDIT.616 (the tower balcony 4026), MAPEDIT.496 (roof rooms), MAPEDIT.766,
FEAT.318 (desolation states), FEAT.304 (the city gate model). Model rows `module:numenorean-battlement-ruined` (installed, unused) and
`module:battlement-ruined-crenellated` (served by it).

## Census (2026-11-19, adra-2026-09-20 map, every room's name and description)

Words searched: battlement(s), crenellation(s), merlon, embrasure, rampart(s), parapet(s), wall walk, walkway on the wall, on/atop/top of
the wall, top of the tower, tower top, atop the tower, roof of the tower, tower roof; plus the MMapper `TOWER` load flag (a far-view
room, 142 rooms) with a tower, watchtower or lookout name and only a way down. 444 rooms have one of the words; most are views from
below ("the battlements above you") or torches "on the walls". Read by hand, the rooms that stand on a wall or a tower top:

| Kind | Rooms | Builders (the readings' culture, else the place's) | State (desolation words) | Terrain |
|---|---|---|---|---|
| Stone wall walk | 16: 1710, 1750 (Grey Havens), 3779 (Minas Brethil), 102606, 102615 (Fornost castle), 5046 (old castle, Lone-lands), 5633, 5634, 5635, 5636 (Last Bridge fort), 11466 (castle on the Road to Tharbad), 13238, 13239, 13240 (Ost-in-Edhil ramparts), 116130 (Elven Stronghold), 6563 (Trollshaws fortress) | Dunedain 6, elven 6, Mannish 4 | ruined 8, overgrown 3, kept or worn 5 | CITY 4, INDOORS 5, ROAD 3, FIELD 3, FOREST 1 |
| Timber or earth wall walk | 3: 18807, 18813 (the Rohan fort: earth walls, plank walkway, a parapet of wooden spikes), 115521 (orc camp, platform over the gate, a fence with gaps) | Men 2, orcs 1 | kept | INDOORS |
| Open stone tower top | 27: 759, 1703, 1705, 4033, 5632, 11450, 11586, 12591, 13322, 13663, 14035, 14351, 15697, 17759, 17770, 17856, 17860, 66711, 75960, 113030, 114537, 116945, 117251, 117452, 117647, 117951, 119779 | Dunedain 13, Mannish/Dunlending 7, elven 4, dwarven 1, dark (black stone, twisted battlements, a spiked iron fence) 2 | ruined 12, overgrown or worn 7, kept 8 | INDOORS 21, CITY 5, FIELD 1 |
| Timber tower top or lookout | 14: 18806, 18817 (Rohan), 20784, 114115, 115506, 115518, 116615 (orc camps), 120688, 14411, 98356, 9196, 9550, 115999, 119468 | Men 7, orcs 5, unknown 2 | kept 7, worn or overgrown 7 | INDOORS 13, CITY 1 |
| Roofed top room (windows, a roof; stays a room) | 16: 3778, 3782, 113514, 120749, 101424, 18548, 110544, 115534, 1709, 7875, 12969, 96169, 109583, 15333, 5625, 22046 | mixed | mostly kept | INDOORS, TUNNEL |
| Lorien's green wall | 12 or more (22024-22027, 22036-22047, 22522-22525) | silvan | kept | CITY: drawn already (the turf crest, FIX.71) |

Typical ways: a tower top has only a way down (22 of 27), by a stair, a ladder, a hatch or a trapdoor ("a hatch leads down", "a
fairly large trapdoor in one corner", "a long spiral staircase leads inside"); a few also lead along to a walk (5632, 13322, 17770,
759). A wall walk runs along: east-west or north-south to the next walk room (8 of 16), and up into its tower or down to its yard
(5046: up the tower 5045, down the yard 5047; 18807/18813: up the lookout, down the mustering ground). A walk room's words name a
floor of boards on stone (3779, 5634, 5635: "the boards which form the floor") as often as flagstones.

So about 43 stone rooms and 17 timber rooms need the pieces; the Dunedain grey ashlar is the main look (19 rooms), then Mannish
fieldstone (11, nearly all ruined), elven (10), timber (17, Men's and orcs').

## Today (main, 2026-11-19)

- `MapPresentation.wall_top()` (tools/found_gd/rooms/map_presentation.gd, FIX.71) takes only an open CITY room over a room of its frame whose
  words name the wall: 1703, 1710, 1750, 3779, 17856, 17860 (and perhaps 11466). Their closed sides are `low` (KitFace PARAPET_LOW 1.6),
  and the bake lays ONE PLAIN COURSE of the kit's wall stone there (bake/side_kits.py `parapet()`, FIX.441): a straight waist-to-chest
  box, no merlons, no embrasures. This is the "plain stone parapet" MAPEDIT.714 saw.
- `MapPresentation.watch_platform()`: an INDOORS timber lookout under the open sky whose words name no battlement (98356, 9196,
  120688): a timber rail and a roof on posts, built by the game (LowWallRun, WatchPlatform). 18806/18817 miss it (their words say
  battlements), 20784 too ("wood", not "wooden").
- Everything else, 116945 included (an INDOORS room inside space:dark-entryway), is drawn as an indoor room: room-high kit walls on
  every closed side, a box on top of the tower. The INDOORS rooms the sky readings call open lose the lid but keep the walls.
- Installed and drawn nowhere in a room: `low_walls/parapet-mannish.glb` and `low_walls/parapet-elven.glb` (FIX.71, 2026-10-15: 4 m
  merloned runs 1.7 high, 0.6 deep; only the game's fallback LowWallRun would draw them, where the bake has no record),
  `mapedit_models_numenorean_battlement_ruined` (2026-11-15, a 4 m ruined run with its walk behind, waiting for this rule),
  `single_wall_crenellated_mossy` (1.9 m stub). Crenellated whole models stand only as icons and miniatures (the castle kit's
  tower-top ring in PortalIcon, p1_tower_intact, ks2_tower_small_numenorean, mapedit_roofless_watchtower).

## Design

### The room kinds (bake, from the words; no room ids)

One bake rule (`bake/battlements.py`) gives a room one of four kinds, read in this order; the side pieces follow from it. The game
draws what the bake says (the user: the bake decides the look, the game the state).

1. **tower top**: the room's own name or words put it on a tower's top or roof ("top of the tower", "tower top", "atop the tower",
   "roof of the tower", "tower-roof"), or its name is a tower, watchtower, turret or lookout with MMapper's `TOWER` far-view flag and a
   way down and none up; and it is open to the sky (the sky reading says open, or its words say no roof, no ceiling, open sky, "the
   roof has been sheared off"). A room whose words name windows in its walls, a roof or a ceiling over it stays a room (the 16 roofed
   top rooms).
2. **wall walk**: the name or a sentence the room stands in ("you are on", "atop", "along", "lean on", "walk") names battlements,
   ramparts, a parapet, crenellations, embrasures, a wall walk or the top of the city, town or castle wall. A word in a sentence that
   looks up at it ("above you", "can be seen", "rise above", "high above") does not count. Any terrain: a castle's walk is INDOORS,
   ROAD or FIELD as often as CITY. The CITY-only `wall_top()` and its frame test go into this rule.
3. **timber walk / timber top**: kind 1 or 2 where the words name timber, planks, logs, stakes, spikes, palisade or earth walls with
   wooden platforms, or the builders are orcs of a camp: the timber breastwork instead of stone. `watch_platform()` joins this rule
   (its roof on posts stays for a lookout whose words name a roof).
4. none.

The look of the pieces: the builders (the room's readings' `materials.culture`, else the place's culture, else the area's: Arnor,
Rhudaur and Cardolan ruins default to Dunedain) and the room's desolation state (bake/desolation.py: kept and worn take the kept
piece, overgrown the kept piece with ivy cover, ruined and razed the ruined piece).

### The sides

- A wall walk: each closed side that faces OUT (the side whose room across is not of its own place, or lower land, or nothing) takes
  the battlement run, 4 m modules corner to corner (four to a 16 m side, fitted to the drawn side length). A closed side that faces IN
  (its own yard, courtyard or street below) takes the low plain course (today's parapet box, lowered to knee height, about 0.9 m), or
  nothing: open question 1. A side with a way along the walk to the next walk room is open. Where two battlement sides meet, the
  corner pier.
- A tower top: every closed side the battlement run (the corbelled crown where the room under it is a storey of the same tower, so the
  crown overhangs the tower's face; the plain run where it is not), the corner pier at each corner. The way down is the ways' own
  hatch, trapdoor, ladder or stair head (RoomWays; no new model). A ruined top (12 rooms) takes the ruined run, and where its words say
  the walls are gone on some sides ("two of this upper chamber's walls are completely gone", 13322), those sides take the ruined run's
  lowest piece or rubble (FEAT.318's heap), never nothing over a drop.
- Timber: the stake breastwork on every closed side; it meets at its own end posts (no corner piece).
- Heights: every battlement piece is 1.8 m to the merlon tops at most, 1.1 m at the embrasures (a figure of 1.8 sees out through them,
  a dwarf of 1.25 over the low ruined parts); never room-high. The test (step 5) holds that.

### Standing on the wall and the tower (no floating)

- A wall walk stands a storey over its yard or street. Its floor is carried down by the wall's own masonry to the floor of the room
  under it (FIX.71's terrace slab in RoomPlinths, widened from CITY rooms over a street to every wall walk), and the slab's outer face is
  the kit's wall modules of the same builders, so the battlement sits on one continuous wall face from the ground up. The yard room's
  side under it keeps its own room-high wall (the curtain wall), the walk's parapet on top.
- A tower top stands on its tower: the storeys under it in its cell are the tower's rooms (room-high kit walls), the top room over them,
  the crown's outer face flush with the tower's face (the corbels 0.35 m proud). Where nothing is under the top in its cell (the
  tower's rooms are drawn beside it), its floor stands on a shaft of the tower's masonry down to the ground, as the walk does.
- The view: no lid over either, the land and the camera see out over the parapet. Where a whole tower is a model (a miniature or an
  instance icon), its crown is in the model; nothing is added.

### The models (four new, the rest reused)

Kit fit: the wall modules are 4 m long (CaveKit.SEGMENT), the Mannish and Numenorean kit walls 4 x 4.15 x 1 m; a battlement module
is 4 m long, at most 1.8 m high over the walk floor (the crown 2.3 m with its corbel course), 0.6 m deep (the crown 0.95 m with the
overhang), its ends cut square with HALF a merlon at each end, so two runs butt into a whole merlon.

| # | Model | For | Why new |
|---|---|---|---|
| 1 | `module:battlement-crown-numenorean`: the corbelled crown of a kept or worn Dunedain tower, grey ashlar, merlons and embrasures on a course of corbels | tower tops of the Dunedain (13 rooms: Tower at the Gate 17856/17860, Atop the Tower 11450, the Watchtower 1703 tinted elven) and their walks over a tower | nothing installed has the corbel course that makes a tower top read as a tower, and the old parapet run has half crenels at its ends |
| 2 | `module:battlement-corner-numenorean`: a square corner pier with a whole merlon and corbels on its two outer faces | the corners of every stone tower top and walk corner (27 tops, 4 corners each), kept; ruined corners use the ruined run's broken ends | the runs alone leave a hole or a doubled merlon at every corner (FIX.71: "no corner piece"); tower tops are all corners |
| 3 | `module:battlement-mannish-ruined`: a ruined run of rough Mannish fieldstone, merlons mostly fallen | Mannish and Dunlending tops and walks (11 rooms, 9 ruined: the Last Bridge fort 5632-5636, Dunland 13663, 14035, 14351, the Trollshaws 17770, 6563) | the installed ruined run is pale Dunedain ashlar; the user wants a strong origin's own kit (Mannish not Dunedain) |
| 4 | `module:breastwork-timber-stakes`: a plank breastwork on posts with sharpened stakes over it and gaps to shoot through | timber walks and tops (17 rooms: the Rohan fort, the orc camps, Dunland's and the woodmen's lookouts) | today a code-built board rail; the fort's "wooden spikes forming the parapets" and the camps' fences have no model |

Reused (pack-covered, no model): kept Dunedain and Mannish walk run `low_walls/parapet-mannish` (grey ashlar, 4 m, 1.7 m); kept
elven run `low_walls/parapet-elven`; ruined Dunedain run `mapedit_models_numenorean_battlement_ruined` (also the ruined elven walks of
Ost-in-Edhil, tinted pale, 4 rooms); the dwarven kit's `wall-course` as 759's low wall; the stairs from the yard to the walk
`single_ruin_stairs_arched` (a ruined flight along a wall), `stair_flight_weathered`, `stair_spiral_stone` (FEAT.272's ways, not
this ticket's pieces); the ways' hatch and trapdoor lids (code); whole towers for icons and miniatures (p1_tower_intact,
ks2_tower_small_numenorean, mapedit_roofless_watchtower, mapedit_models_numenorean_tower_ruined_shell); the city ring's
Town_Wall_Stone_Module (the wall seen from the street, FIX.535). Not made now: a dark twisted battlement (117251, 117452, the
Angmarian castle 102799/102800: 3 rooms, kept run tinted dark until a later list), a round crown (open question 2).

Cost: 4 models, Meshy image-to-3D about 30 credits each, 120 credits (the desolation batch was charged 15 each: 60). Pictures by the
user in ChatGPT. Triangles: runs and the crown ask 6,000 (wall modules cap 8,000, the user 2026-11-19), the corner pier 4,000
(cap 6,000, small structure).

## Steps

1. Pictures (the user, batch battlements), then the model maker: Meshy, off-screen review, install, fitted to the boxes above
   (tools/blender/fit_box.py; never cut). Before that, look at parapet-mannish, parapet-elven and the ruined Dunedain run on one
   off-screen sheet: a reuse that looks poor goes on the next list.
2. The bake rule `bake/battlements.py`: the four kinds from the words, the builders and the state; a census line in the bake log
   (rooms per kind and look). Retire `wall_top()`, `parapet_make()` and `watch_platform()`'s side part from the game into it.
3. The side pieces: `side_kits.parapet()` lays the module row (run, crown, ruined or timber) and the corner piers instead of the
   plain course; the inner side's low course. Delete LowWallRun's parapet path (the game's fallback) in the same change.
4. The floor under a walk and a top: RoomPlinths' slab for every walk and top with nothing under it, its outer face the kit wall.
5. A contract test (rules, no room list): every room of kinds 1-3 has no room-high wall on a closed side, no closed side without a
   piece over a drop, its floor on something; a ratchet of 0 for a battlement room drawn as a box.
6. One preview bake of the places (Fornost, the Last Bridge fort, the old castle of the Lone-lands, Dunland's towers, the Grey Havens'
   wall, the Rohan fort), pictures until they look right, then the tests once, then hand over. Close MAPEDIT.619, 683 (its battlement
   part), 714, 715 on their own pictures.

## Acceptance

- Crumbling Battlement 116945: a platform with low, eroded battlements with embrasures on its sides, on top of its tower, open to the
  sky (MAPEDIT.619).
- Tower at the Gate 17856 and 17860: a worn Dunedain tower top with a crenellated crown, the figure leaning on it with Fornost in view
  (MAPEDIT.714, 715).
- On the Castle Walls 5046: a ruined crenellated walk on the curtain wall over the Castle Yard, the tower up from it (MAPEDIT.683).
- The Last Bridge fort's battlements (5633-5636) and its ruined tower top 5632: ruined Mannish battlements on a walk of boards, one
  wall face down to the ground.
- The Rohan fort (18806, 18807, 18813, 18817): timber breastworks of stakes on its walks and its lookouts.
- The Grey Havens' wall top (1710, 1750, 1703): the elven parapet with its embrasures, not a plain box.
- No room of the four kinds drawn as a room-high box or floating over a drop; nothing changes for the 16 roofed top rooms.
- Judged on the whole room: floor, every side, the way down, the look against the words.

## Validation

The bake's census line, the contract test of step 5, a preview bake with captures of the places in Acceptance; quick gate once
before hand-over. Visual acceptance by the user.

## Open questions for the user

1. The inner side of a wall walk (towards the castle yard or the town): a knee-high stone kerb, or open to the drop as most real
   walks were?
2. Round tower tops ("a round floor with a stone railing" 117647, "around the circle" 15697): rooms are square cells, so the crown is
   square. Is a square crown fine, or should round-worded tops get a round crown model (one more model and code to draw the top round)?
3. The kept walks reuse the October parapet pieces (made 2026-10-15, before the raised caps). Keep them, or make a fresh kept run in
   this batch too (one more model)?

## Decisions and evidence

- Census script and lists: storage scratch of the 2026-11-19 design session (not kept); the counts above are by hand from the word
  hits and the TOWER flag, re-countable by step 2's census line.
- The reuse check (the user's rule: keep/meshy and installed models first): keep/meshy has wall-city-parapet, wall-elven-parapet,
  mapedit-models-1115/004-numenorean-battlement-ruined, the palisade and outpost watchtower kits, remesh-stone-watchtower; no corbelled
  crown, no corner pier, no Mannish ruined battlement, no stake breastwork.

## Decisions 2026-11-19

- The user, 2026-11-19, on the three questions: (1) the inner side of a wall walk gets a knee-high stone kerb; (2) towers
  described as round get a round crown ("Let it be round"), but only after the special objects topic (FEAT.287) is
  covered; (3) reuse the October parapets if possible (look at a sheet of them first).
- PARKED on the user's word, 2026-11-19: "lets wait till special objects session solves some of the questions. We may be
  able to use generated models just as rooms. For example rockspire model generated today has a flat opening top. We can
  just place room playable space there and call it a day." So: before building wall-walk/tower-top pieces, check whether
  a whole generated model (a tower, the rockspire, a fort) can carry the room's playable space on its own flat top, the
  way special objects (FEAT.287) seats rooms on models. The 4-model picture batch (indemma-knowledge generations/image-batches/2026-11-19-battlements.md)
  is not rendered until then.

## Decisions 2026-12-01

- UNPARKED on the user's word, 2026-12-01, to the coordinator's question "May FEAT.322's bake step (outer side a waist-high crenellated
  run, inner side a knee-high kerb) be built now with the Last Bridge fort 5633/5634 as the trial, or does it still wait for special
  objects?": "ok". Trial rooms: Last Bridge 5633, 5634 (MAPEDIT.1172) and Crumbling Battlement 116945 (MAPEDIT.619).
- First slice built (worker, branch feat/battlements-322): bake/battlements.py is the one rule, read through side_kits.decide() and
  record() (with_facts()). A battlement room: a frame room whose NAME names battlements, a rampart, a parapet, crenellations or a wall
  walk, a storey or more up, open to the sky (the name, not its sentences: "the battlements above you" is a view up). Its closed side over
  a lower open room named as the place's inside (courtyard, yard, bailey, ward, square, inside the walls) is a knee-high kerb (0.5 m plain
  course); every other closed side a waist-high merlon run of installed models (ruined Mannish m1123_battlement_mannish_ruined at 1.38 m
  and 0.6 of its depth, decided here per its request row; ruined Dunedain Numenorean_Battlement_Ruined raised to 1.3 m; kept
  parapet-elven / parapet-mannish at 1.7 m). A face the edge bake gave no kit facts (116945's open sides) gets Dunedain stone, ruined
  where the name says so. The old crest on a room-high ruined Numenorean wall (side_kits battlement_of(), FEAT.318) is deleted: this rule
  replaces it. Contract test tests/test_battlements.py.
- Offline probe on main's edge table (side_frames.lay of four frames, no bake): 5633 south and 5634 south/east the Mannish run, 5633 and
  5634 north (over the Old Courtyard) the kerb; 5635 west a ruined Dunedain run, east the kerb; 116945 the ruined run on all four sides;
  3779 (Minas Brethil) north the kerb over the Courtyard, south the run; 102606 south the kerb; no side rule failures.

## Handoff / resume

Updated: 2026-12-01 (first slice: the bake rule for battlement rooms' sides)
Commit: branch feat/battlements-322
Implemented: bake/battlements.py, side_kits.run(), the frame's rows in a storey world (side_frames.storey_world()).
Validation: tests/test_battlements.py; the side tests; quick gate.
Next action: the coordinator's bake, then the look at 5633/5634/116945. Next slices: the tower-top kind (words "top of the tower" etc., the
crown and corner piers m1123_battlement_crown/corner_numenorean), the timber breastwork, the rooms outside frames (6563), the floor under
a walk (step 4), retiring the game's wall_top()/parapet_make()/LowWallRun parapet path.
Blockers / unverified: nothing seen drawn; the runs' facing (merlons' front) and their butt joints (no corner piers yet).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/battlements-322
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Map-edit package 2026-12-21

Rooms waiting for the tower tops:
- 17856 (MAPEDIT.714) and 17860 (MAPEDIT.715), both 2026-11-14: "this room should be this battlement when we finish battlements"
- 4026 On the Balcony (MAPEDIT.616): the map-edit package of 2026-12-21 stands a low parapet by exact hand lines, because a stated parapet gets no low height from the kit (read: `bake/edges/kit_face.py:200-207`). A face whose stated side kind is parapet should carry `low`.
- 12690 (MAPEDIT.533): openings on its other sides need window or battlement pieces.

Capture lines: `tower-a:17856:orbit:0:0.6:18`, `tower-b:17860:orbit:0:0.6:18`

## Refresh 2026-12-22

The first slice is on main (bake/side_pieces/battlements.py), with many release bakes since: "next: the coordinator's bake" is over. Left: the tower-top kind and the later slices above.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
