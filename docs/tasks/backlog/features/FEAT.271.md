---
id: "FEAT.271"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Special Objects session"
stage: "user"
branch: "fix/houses-a3@ca1566492"
stage_note: "verified by shots 2026-11-27: 707: no stone kit enclosure; the hut model is its own inside (faded over the player), the floor the land's. 709: the cabin on levelled land, no whole-cell green"
---

# FEAT.271 — Houses: a model outside on a prepared flat socket, the inside as an instance or miniature; no outside kit walls
## Goal and scope

The user, 2026-11-13: "We got to do something about the houses and their walls. It seems like placing kits outside does
not really work, we need flat terrain; after all, who builds a house on non-flat terrain. So some things also need to go
the same path as what the discussion session is pondering: a model from the outside (maybe built using kits) and an
instance or miniature inside. The model is placed on a prepared 'socket' like a crowning jewel. The house sits in a
proper place in the room."

Example: 709 On a Dock / 707 A Hunting Cabin. Today the kit walls stand as a big stone enclosure across sloping land and
the pond floods the room; the words say a ramshackle hut of stone and sod leaning on a tree.

What a player sees after this:
- Every free-standing building in the open world (house, hut, cabin, farm, mill, tower, temple) is a MODEL outside,
  standing where the words put it in its room (by the tree, on the shore), on a level SOCKET.
- The socket is a flat pad the size of the house's footprint; its edge eases into the slope with low banks or a few
  retaining stones. The room's walkable floor stays as the height solve put it.
- Inside is its own place: an instance, or a miniature where two or three rooms must share a cell (the 10-21 rule).
- No per-side kit walls outside for these buildings. Kits build the model and the walls inside.
- Cities keep drawing their own buildings, walls and gates (the user's 11-05 rule).

## Acceptance

- 707/709: a small stone-and-sod hut model leaning on its tree, on a level pad, the pond outside the pad; no stone
  enclosure round the room.
- No free-standing building in the open world has outside kit walls on its room's sides; its sides are the land's.
- Every such building's pad is level under the model's footprint and has no step or gap at its edge over the walk limit.
- The way in is the model's door; entering leads into the instance or miniature.

## Validation

Bake checks: pad flatness under each seated model, edge ease, no outside kit pieces on these rooms' sides (side census).
Captures before/after: 707/709, a farm (FIX.475's), a mill or tower, a temple; the user's eye.

## Decisions and evidence

- The user's answers, 2026-11-13 (Discussions session): every free-standing building (not only small ones, not a
  hand list); flat pad with eased edges (not a hard terrace, not the whole room levelled); outside kit walls gone.
- Reuse: Entrances' building_fronts and portal fronts already seat a model on levelled land; the model seat FEAT.230
  (pad mode); the miniature seat design of 2026-11-09 (storage-notes/discussions/TICKET-DRAFT-miniature-seat-2026-11-09.md,
  rim mode: ~90% of the space to the place, a ~10% connecting rim); the special-places record of FEAT.268 (hand row ->
  bake fills -> runtime reads). The bake decides the seat once; the runtime may lift a roof or fade walls (the 11-09 principle).
- A yard wall or fence round the plot is not part of this decision: where the words name one, it follows the side and
  entrance rules (D5 table 2026-11-08: a gate gets its hedge or fence run on to meet it).
- The user, 2026-11-28, after the laptop's trial pictures of the three held pads (storage/tmp/shots-pads-held3: 10969 A Steep Hill
  for 10966 A Prison Cell, a tower; 21270 Before a Wooden Gate for 21418 A Shabby Stone Well, Small_Shed; 1855 Greenholm Junction
  for Green Street 116579, Hobbit_Great; side and eye views, the two insides): "The house pads look great." The three leave
  house_exceptions.json and are placed as the 48776c97e trial proposed (branch mapedit/house-pads-held3-ok).
- Related: FIX.475 (farm gate drawn as a stone wall), TW12 (709 cabin), TW10 (553 inside a tree), FEAT.272 (a cellar
  hatch beside a house sits on the socket's edge), FEAT.67 S3.4 (sides of local spaces).
- The user's answers, 2026-11-28, on s1128g's house pads (ADR 0163): "Outside, may overlap neighbour" (a house stands outside its
  doorway, its box may lie on the next room's edge strip, never its core or walk); "One house, both doors" (one model for the fronts of
  one building); "Same rule as the rest" (the hand-placed inside fronts follow the rule, the hand `inside` goes); "Full size, level to
  1855" (Green Street 1855 S with 1856 N 0.8 lower: full size at the doorway, levelled to the front room's floor, the other door takes the
  step up to the bake's step_max 2.4; a rule, not a room exception); "Inside, against the wall" (only where no spot outside holds: the
  bake's last resort stands it inside along that wall, shrunk clear of the room's walkable core). Evidence: the dry land stage on the
  s1128g world, core 40 -> 0, double 2 -> 0, no_model 2 -> 2 (7816 E, 972 W: no house 4 deep fits between wall and core, or no pad
  without a cut face); held pads 10969 N 8 x 8 unchanged, 21270 W 4.99 x 5.41 (its full hand size), 1855 S 12.8 x 6.1 at the doorway.


## Plan 2026-11-25: houses and the outer walls, to the end

Ordered by the user, 2026-11-25 (through the Coordinator): houses and the open-world kit walls are the first topic, one builder (Special Objects).
Method: I code a step and check it with tests that need no bake, then hand it over as "needs bake"; the Coordinator bakes it (preview, then the
package) and sends back pictures and results. One bake per step. No Meshy spend without the user's yes on a price.

**Census, main bc2bf60f0** (`tools/side_drawer_census.gd --out`, block `kit_walls`; per side: storage/houses-1125/kit_sides.tsv). These are the
closed sides of rooms drawn on the open land whose walls are still kit modules:

| Cause | Sides | Rooms | What they are |
|---|---:|---:|---|
| building, full cell | 385 | 137 | 117 rooms are buildings the walls wave left **in place** (cb401632f, b030b2ebe): the model stands over the room and the kit walls are its inside, seen only from inside. 16 have no house row, 4 are refused or excepted. |
| building, drawn small | 471 | 170 | 153 rooms of buildings in place inside the room they are entered from, 11 with no house row, 6 refused or excepted |
| stone | 288 | 260 | open-land sides (fields, ruins, gardens, roads): 254 rooms have no building at all |
| cave | 153 | 79 | natural rock a cave kit builds on the land (CAVERN 60, TUNNEL 35, others) |

Why the 270 buildings stayed in place: the 2026-11-24 trial that made them instances (c37aeddbf) moved 2,046 floors (342 over 0.5, worst
+9.21 at 116754) although bake/house_solve.py keeps a house's rooms in the land solve until the join. The cause was never found; a model over
the room moves none, so the wave stepped back. That leak is the blocker of steps 3 and 4.

**What the bake actually lays** (side_pieces.bin `kit_wall` pieces per face, its header's `inside_only`; script in the session's notes, numbers
from main bc2bf60f0). The census's causes come from the client's reading (FrameGeometry.cause_of(), boundary() of both rooms), so a field's side
beside a building counts as "stone" though it is the building's wall:

| | Kit laid, seen only from inside a building model | Kit laid, seen from outside | No kit (the land's course) |
|---|---:|---:|---:|
| building, full cell | 330 | 41 | 14 |
| building, small | 411 | 30 | 30 |
| stone, full cell | 135 (the faces of a building in place) | 35 | 118 |
| stone, small | 31 | 5 | 10 |
| cave, full cell / small | 11 / 9 | 138 / 29 (Cave) | 4 / 14 |

So the walls a player sees outside are **111 sides** (building 71, stone 40) besides the caves; the 907 inside-only sides are the insides of the
270 buildings in place (steps 3 and 4). The 111: (i) rooms that are buildings with no model and no house row, 27 rooms (hollow trees 107263,
109988, 110034, 11308, 17330, 97154; The Floating Log 2664; Troll's Hideout 7360; the camp Between the Gates 14419-14432; temples 5704, 12344,
12345; A Burial Crypt 5280; The Golden Perch 17708; The Toad and Whistle Inn 14431 ...) and the field sides facing them; (ii) a village's own
unstated side (FIX.530's town wall, "its houses' backs", cause `building` in the bake): Witfurrows 2744/2746, Tookbank 2339, 11603, 13453, 1122,
110560, 2463, 2478; (iii) a stone side a hand or the words state: Herb Garden 110722, 11826 by the ruined temple 11814.

### Steps

1. **The 111 kit walls seen from outside.** (i) Each building room with no model gets a house row by the house_waves rule (a hollow tree's
   outside is its tree, a raft its raft, a tent camp its tents; installed pieces first, stand-ins, model gaps to docs/model-requests.md), drawn
   in place (model over the room, kit walls inside only) like the 270, so no floor moves. (ii) The village's own side: Fable's rule below
   (step 1b). (iii) A stated stone side of the open land draws as the bake's wall course on the line, never kit
   modules (blockers-beat-hills: it draws as itself). Tests: Python rule tests; a census rule that no kit wall is seen from outside on the land
   but the listed exceptions (house_exceptions.json), a ratchet at 0. Bake: one.
1b. **A settlement's own side is a row of houses (decided by Fable, 2026-11-25, option (c)).** Unparked by the user 2026-11-25 for open-world settlements only (instance cities, miniatures and Hobbiton not now); coded 2026-11-25 (ADR 0135, see the handoff). On the open land a settlement's own side with no
   way out (boundary() `town_side`, today FIX.530's room-high town wall through kit_face.gd `town_wall` -> cause `building`) is a row of house
   models: the bake stands installed house pieces of the people and kind the room's words and area give (hobbit smials and houses at Witfurrows,
   Tookbank, Bywater; elven at 110560; Mannish stone at Tharbad's streets) along that side on the room's pad, fronts toward the room or the road it
   lines, their backs the side's closure. Where the words name no houses the side is drawn by its words alone (E1): a ruin course at 13453
   "rundown ruins", nothing at 11603 (a causeway road), the gate's own pieces at 1122 Harlond East Gate. Room-high masonry only where the words
   name a wall (the town_wall chain). Until a people's house model exists the accepted stand-in house stands there, never kit modules. FIX.530's
   intent stays (no street side stands empty), its mechanism changes; Tharbad is a `city`-drawer town but its open streets' sides are the bake's
   (side_city.own_keys() keeps only the stated wall chain, gates and entrances), so they change the same way. Open places (balcony, terrace, garden)
   keep FIX.530's low parapet, a wall top, not a kit wall. Fable's reasons: the villages' words say houses ("formed by little houses of hobbits");
   a low field wall (b) would fence Witfurrows off its own East Road; keeping the kit wall (a) keeps a drawer the user decided to delete. Bake: one.
2. **Cave sides on the land (153).** Not mine: the list by cave goes to the Cave session for the shell waves (storage/houses-1125/cave_sides.tsv).
   Done when cause `cave` on the land is 0.
3. **Full-cell buildings in place (117, 385 sides) become instances.** First, without a bake: find why held rooms still moved 2,046 floors
   (house_solve.held() against spaces.vacated_cells() and the story shifts; the trial's numbers are in storage/COORDINATOR-TODO.md 11-24) and
   fix it at its source. Then the in-place rows go the Shire wave's way (tools/house_waves.py, house_spaces.py): one space per building, its
   model on the front way's pad, its kit walls inside the instance frame. The 16 rooms with no house row get rows by the same rule or lose the
   building cause. Gate: the package's floors check, no floor outside the houses moves over 0.01. Bake: one.
4. **Small buildings in place (153, 471 sides) become instances**, the same way (wave 2: 104 of them already are spaces). Bake: one.
5. **Delete the open-world kit-wall drawer** (the land pass's kit laying and the client's kit sides on land and small rooms) and its tests; a
   contract test forbids a kit wall on any room drawn on the land. Exceptions stay only in house_exceptions.json (temples, the user's choice).
   Bake: one, no change of look expected.
6. **FEAT.324, door leaves on building models.** The castle of the Broken Road and the Blackened Outpost are cut (feat/gem-door-leaves): their
   pictures, shut and open, first. Then the house models: cut each installed house piece's door once (tools/gem_leaves.py by piece, not by row),
   the bake ties it to the front way, the game swings it with the way's state (ADR 0042: the bake decides the look, the game the state). Bake: one.
7. **FEAT.297, buildings at 0.8.** Sizes by kind are in (house_spaces.SHARE: hut 0.45 ... hall 0.8, decided 2026-11-23). What is left is the far
   shrink: a dial class `structure` read by BuildingFront (runtime, no bake), checked at Emyn and Combe 118097.
8. **FEAT.116, town houses at room scale.** No cottage pieces in cities (town_kit lists); house models at room scale from installed pieces; gaps
   become rows in docs/model-requests.md with a price for the user. Bake: one (props).

Order: 1, 1b, 2 (handed over), 3, 4, 5, then 6, 7, 8. Checked against: house-model-on-socket (2026-11-13), the houses decisions (2026-11-23),
ADR 0042 (the bake decides the door look), city walls are the town's (2026-11-05: towns draw their own walls, untouched here).

## Handoff / resume

Updated: 2026-11-13 CET
Commit: docs only
Implemented: nothing; decisions recorded. Not to be started before the coordinator schedules it (the user: tickets only).
Next action: a design pass: which rooms count as a free-standing building (rule from terrain/words/spaces), the model
source per kind (Meshy or kit-built), the pad in the bake (where, size, edge), the outside kit walls' removal.
Blockers / unverified: the building rule; the count of affected rooms

2026-11-25 (special-places session, fix/roof-piece-labels): smial_roofs_smoke was red on main after cb401632f and 7a6c36bde, for two
causes. (1) A house model of several meshes added each mesh as a lid piece named TurfModel; the engine renamed the repeats
"@MeshInstance3D@N", and every check by node name failed (31 checks; the smial front kept by name in take_off() could break the
same way). Each piece keeps its part beside it (MapRoof.labels, label_of()). (2) The rooms drawn over several cells
under a standing model kept their long sides (MapWindow.update_owners() showed long sides without the under-model rule): walls stood
round The Mayor's Office 2217, 17700, 2219 and 110143 from outside. Both fixed at the source.

2026-11-25 (Special Objects, step 1 (i), feat/houses-271): the census reads dwellings by their words (a tree home, a hive, a tent, a crypt; a FOREST
or CITY room whose name ends in a building word, or whose description puts you inside a building, while kit walls stand round it). 21 buildings,
22 rooms take an installed model where they stand (in place, no floor moves): hollow trees (Tree_Trunk_Giant_Chamber, Single_Tree_Hollow_Old,
Fallen_Trunk_C), the Hive (Trunk_Bee_Hollow), the Dunland tent camp (Large_Tent; its shops and stables by the house rule), The Floating Log and
The Golden Perch (hobbit inns), Troll's Hideout, Forest Shelter, Ruined Farmhouse 118419. Exception: 5280 A Burial Crypt (no piece fits: the user's
choice, like the temples). Judged no dwelling, kit walls wrong for another reason, still open: 21368 Utterly Dark Forest and 22317 On High
Branches (open forest and tree tops that MUME calls INDOORS), 123181 A Very Dark Misty Place (INDOORS, no description, no exits): for step 5.
Tests: test_house_walls, test_house_waves (32, 6 new rule tests). Needs a bake; after it: the 111 visible sides recounted (kitlaid.py in
storage/houses-1125), pictures of 107263, 107232, 14422, 2664, 7360.

2026-11-25 (Special Objects, step 3 diagnosis, feat/houses-271-step3 9fff1dd29, no bake): why the 11-24 trial c37aeddbf moved 2,046 floors.
house_solve.held() kept every room of a `house_model` space in the land solve, on the design's assumption that they were land rooms. Of the trial's
154 rooms (checked against main's found.json, storage/houses-1125/step3/trial_census.py): 80 were land rooms (safe; every landed Shire and pilot
house is this kind); 64 belonged to 49 miniatures the rules had already made, never solve nodes, so holding them added nodes and ways the world never
had (16 on map storey -1/+1 with only a compass way: story_storeys(), bake/story.py:258-259, dropped them to storey 0 onto cells field rooms hold,
9174 onto 9059, 118007 onto 117062; the worst mover 116754 is one cell from the miniature 116655/116656); 10 were cellars and attics stacked by
the layout on a land room outside the house (found `positions`), which as held rooms fell back to their map cell on storey 0. The five Shire rooms
held back for moving floors (SHIRE_HOLD) are all rule miniatures. About 85% sure this is all of it (no trial output left to re-measure).
Fix at the writer: a building whose space already exists in found.json gets `house_apart` (held() already leaves those out of the solve, where
they always were); a building with a room stacked on a room outside it stays in place (stacked_on_land()). Rule tests: tests/test_house_waves.py
`LandRooms` (5). Measure on the preview bake: python3 storage/houses-1125/step3/floors_check.py MAIN/data/world/heights.json OUT (exit 1 on any
room outside the houses moved over 0.01; 101674/101675 reported apart). Next: after the new map lands, remove the in-place fallback for whole-cell
buildings in tools/house_waves.py, regenerate the rows and the hand lines, hand over for the preview bake and this check.

2026-11-25 (the user, through the Coordinator): the temples and the crypt get their own models, not exceptions. Rows, installed pieces first,
coded with step 3 after the new map (house_exceptions.json loses them; tests/test_house_walls.py keeps any left honest):
- 12344 Alkarambar + 12345 Sanctuary of the High Daedeltir (an elven temple of white marble on the Eregion cliff): stand-in Temple_Ancient_Stone
  (mapedits_temple_ancient_stone) until `building:temple-elven` exists (docs/model-requests.md: prompt written 2026-11-19; needs the user's
  picture and a price, about 15 credits; no spend now).
- 5704 The Entrance Hall of the Temple and 11814 Inside the Ruined Building (ruined temples): Temple_Ancient_Stone.
- 5280 A Burial Crypt (a small, hastily built Dunedain crypt with a sarcophagus): Dark_Chapel (houses_dark_chapel) at a hut's share.
- 103342 Temple Ruins (a legend home of 13 rooms): its words read at coding; kit-forgotten-temple in keep/meshy is a candidate to install (no spend).
- 116627 Elven Village stays an exception until the elven temple exists.
After-pictures of step 1 (s1125p, storage/houses-1125/after-s1125p and -outside): the oak, the hive and The Floating Log read well from outside; the
kit walls in the in-room pictures are the in-place insides (header inside_only), which step 3 moves into instances. Not houses: the walled box east
of the Troll's Hideout is 20680 Cave (the cave under Pine Forest 7361) drawn on the land in cave kit, seen from outside: Cave's list; the square
rings of dark trees at 107231 and 7366 are forest closures drawn as a course of trees (no kit); the stone wall with a tower round the Training
Ground 14421 is the camp's outer edge course (no kit).

2026-11-25 (Special Objects, step 3 coded, feat/houses-271-step3, no bake; ADR 0134): the in-place fallback is gone. 141 buildings of waves 1 and 2
(198 rooms) become instances with their model on the front way's pad, 63 of them `house_apart` (places the rules made); their rooms' in-place
`house_model` lines are dropped. By rule, not exceptions: temples Temple_Ancient_Stone (12344+12345 smaller seat, 11814 via house_next_models.json,
Temple Ruins 2147's legend home on its door), A Burial Crypt 5280 Dark_Chapel at a hut's share (inside its doorstep room, cut bank), towers the
bake's tower front (5, model by TOWER_PICKS), hollow trees and the hive their pieces, Dugout Room 103125 Hobbit_Overgrown, Huge, Rotten Trunk
107236 Single_Tree_Hollow_Old (census: HOLLOW_DESC). A building takes its cellar or loft of any terrain (cellars()): 12892 under the Chief's Tent,
96195, 113044, 6562 (Fortress 6561-6563, tower, apart), 79965 (Kitchen 78443, apart), 110628 (Inside a Farmhouse, apart). A building whose every way
leads into one place joins it (joins(): hand `add`): 123189 and 123190 into space:large-farmhouse, Folko's house 123206-123208 into
space:michel-delving-tunnels. A room of a place the hand rejected stays as it is (123205 in space:north-farthing-lane, 5049, 38004). 101675 is in the
Damp Chamber's tower instance. Wellinghall 20478: model gap `building:ent-hall-rock-bay` (docs/model-requests.md), left as the land draws it.
Kept in place (79), each with its reason: rooms of miniatures 44, hand-placed rooms 14, by a town 5, doorstep in a place apart 5, a hand line 4,
no dry compass way 4, no seat 2 (7298, 18534), stacked on land 1 (110034). The in-place path has NO pad (MapRoof stands the model over the
room's land as the solve left it): 11 kept rooms lie over the walk limit off their door's floor and say so ("waits for a pad"), worst 110034
10.7, 7298 7.6, 7730 4.3. Tests: test_house_waves (Socket, Joining), test_house_walls, test_building_fronts, test_hand_layers,
test_place_by_hand, test_file_sizes. Needs the bake: floors_check.py (no floor outside the houses moves over 0.01), the census recount.
2026-11-25 (builder, step 1b, feat/houses-271-1b, no bake): KitFace.of() marks a town's own side with no roofed room at it `town`; on the world's land
bake/side_houses.py decides its look by one rule (ADR 0135): a wall the side's sentences name -> the town wall's stone modules on the line; the side's
own course words -> that course; ruins -> the ruin course; houses or a village -> a row of installed whole house models (hobbit only in the Shire, ADR
0126; Dunland round houses; Mannish; a dwarven place the Mannish stand-in; an elven place none, so open), backs 0.25 short of the line, doors to the
room, two to a side of a cell (7.2 wide), an east or west row leaving a corner to a north or south row (a yard fence there); else open (held, so the
old builders stand down). City_ring keeps a row's pieces and stands the ring behind them (ADR 0127). Simulated on main's edges (the `town` flag
inferred): of the 11 land town sides, 5 become houses (1918 S, 2744 S, 2746 S and E, 2339 N), 1 the town wall (1122 S: 1365's "High walls rise up in
the north"), 1 a fence (1919 S: 2799's "beyond a fence"), 1 the ruin course (13453 N), 0 open; unchanged: 2463 N and 2478 E (Hobbiton's patch,
space:north-farthing-lane), 110560 S (drawn at a quarter of its cell: a small room, not now). Tharbad's sides are all in its frame (space:tharbad):
untouched. Tests: tests/test_side_houses.py (13, the rule, the contract and the laid rows on synthetic land). Needs a bake (the edge bake for `town`,
then the sides). Pictures after it: 2744/2746 from the East Road (hobbit backs, the Shire fence ring behind), 2339, 1918, 1122 S, 13453 N, 1919 S.
2026-11-25 (Special Objects, step 3 fix after the failed package s1125t, feat/houses-271-step3, no bake): the land outside the houses moved (250 rooms
over 0.01, 10 over 0.5, 2 over 2) and the verify's open-water check failed by 878. Diagnosed offline on the failed bake's files (storage/houses-1125/fix:
solve_diff.py, solve_diff2.py, pad_878.py). Causes and fixes, each a rule:
- 16852 Inside the Barn (26 rooms, -4.82; also 11814's corridor, 113706's cellars): the found layer put the rules' miniature reached from the house
  (space:on-top-of-the-barn, 17206-17210) into the house's space, and held() held every room of it: five rooms that were never the land's became solve
  nodes. held() now holds only the rooms the hand line names (bake/house_solve.py named()); the rest stay a place for the story.
- 63 buildings that were the rules' miniatures drawn on the land (found `realised`: 110488 Wooden Shelter -1.09, 116125 Goatherd's Hut -0.74, 17292 the
  Anduin Lighthouse +0.34, 104543, 6561, 110456, 101638, 118028, 13982, 96168 ...): their 94 rooms were nodes of the plane solve, the land round them
  levelled to their terrace (room_planes level pins); as instances they left it. They stay where they stand (house_waves.drawn_on_land()), the reason
  in their rows: as instances they wait for a layout that keeps their rooms in the solve until the join. Wave 2 has no instance left.
- 103125 Dugout Room in the Brambles (18 rooms, -0.66) and 112802 Home of a Pony Breeder: found.json's layer already held the building and its doorstep
  as one rule place (space:bramble-tunnel, space:home-of-a-pony-breeder, not drawn); the hand line bound to it and the doorstep left the land (the pony
  breeder's line was lost). They stay where they stand (house_waves.doorstep_taken()).
- Joins (123189/123190, Folko's 123206-123208): land rooms that left the solve; the join line now says `house_join` and held() keeps them until the join.
- cellars() takes no room of another place.
- Re-running tools/house_waves.py on its own output dropped `house_apart` (houses.json now holds the waves' lines): the pilot's spaces are PILOT's.
- 878 A Dwarven Home: the pad raised land only inside its own cell (0.28 over its shore); the shore there stood 1.0 over the Gulf in main too, read as
  878's ground (open_sides OTHER_RIM) until its plate left with the house. A cell a space's room left (heights.json `vacated`) is now ground for the
  check (open_sides.ground_rects()), and the fronts hold every point the check reads (open_sides.checked_mask(), the same mask: building_fronts.apply()).
Kept in place now: 144 rows (was 79); proposed instances 76 (was 141), all of land rooms. Offline: the solve's node set with the fixed rules equals
main's (0 rooms leave, 0 join); 878's check on the bake's land passes. Needs the bake: floors_check.py.

2026-11-25 (s1125t's gate: test_place_walls ring_inner 1 > 0 at 1122:south|1365:north): 1b laid the ring's own town-wall modules on a side its
words name ("High walls rise up in the north"), and no ring holds that side (Harlond is too small to count as a ring town). A ring piece stands
only on a town's ring (FIX.535), so a wall a town side's words name is now the land's wall course (side_houses.WALL_COURSE, drystone_wall), never
ring modules. Open: the words say "massive"/"high" walls; the right high wall is Harlond's ring, which it lacks (ADR 0127 says every town has
one): a follow-up for the ring census, not houses.

2026-11-26 (worker H1, fix/batch-h, step 5): the open-world kit-wall drawer is gone at its source. side_kits.decide() on the world's land and its
storeys (`open_world`: side_compose.land_world(), side_pieces, side_frames.world_storeys()) answers None for every side with kit facts unless a model
stands over one of its rooms (side_kits.model_inside(), the edge table's `over`): that side is the land's own, composed as any land side (words,
terrain, landforms; a way through it the land's way with its gap and gate). Frames (instances, miniatures, legend homes) keep their kit walls.
Design call, decided by the worker (Fable unavailable), 2026-11-26: a building model's inside (`inside_only`, shown only with the model taken off,
MAPEDIT.971-975, FIX.653) stays: it is the building's inside, not the open world ("Kits build the model and the walls inside", the Goal above);
the 144 buildings kept in place keep their insides until they become instances. The client already draws no kit wall on land or small rooms
(RoomSides builds only a city's own sides, SidePieces.city_draws(): S4b B6); nothing left to delete there. Leftovers by rule, not per room: an
INDOORS room of the open world with no model takes the terrain its name says (side_compose.land_terrain(), NAMED_TERRAIN): 21368 Utterly Dark Forest
and 22317 On High Branches are FOREST land (no kit; 22317's sides a cliff face by its words); 123181 A Very Dark Misty Place (storey -1, no exits,
no words) has nothing on its sides. side_pieces.bin's header says `open_world_kits: model_inside`; tests/test_open_world_kits.py: the rule on
synthetic edges, and on a bin baked with the rule no kit module (cave, dungeon, wall kit, wall look) on the world's frame outside `inside_only`
but house_exceptions.json's rooms (ceiling 0; skips a bin baked before). Census on the preview (sides step on main 47c6e380a's land): kit modules
seen from outside on the world's frame 20 sides / 171 pieces -> 0 (land 16, storey -1 4: 105465|105508, 107258 E, 108301 W, 110312 E,
110555|110722, 110560 S, 113719 W, 11846 W, 2125 N, 2463 N, 2478 E, 4767 N, 21368 x4, 123181 x4); building insides unchanged (749 land, 7 storey
1). place_walls_census: house kit 516 -> 509, land kit 23 -> 20; bare +9 (report only): 2463 N, 2478 E (Hobbiton's patch, building_back on a town
plate), 110560 S (Grey Havens street), 21368 E/W (a plate room's course is not laid), 123181 x4 (frame_left). Pictures: 21368, 22317, 123181, 707,
14419, 113719, 2463, 110560, 2478 (storage/houses-1125/step5). T0-T9 0 offline and in the preview; the python side tests and side_draw_smoke,
side_one_drawer_smoke green against the preview. Open: 21368's and 22317's floors are still the INDOORS paint (planks, brick): the floor class is the
land stage's (surface_recipe CLASS_OF), a follow-up by the same name rule; the three town sides left open (2463 N, 2478 E, 110560 S) are candidates
for step 1b's town-side rule.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 707 A Hunting Cabin is still the big stone kit enclosure the user complained about. It is a full-cell box with cobbled floor and stone walls on the cliff edge (play-north, play-south, close), not a ramshackle hut of stone and sod leaning on a tree. From 709 the cabin model sits on a flat green slab a whole cell wide with hard straight edges, overhanging the cliff (709 play-north). The slab has no eased banks or retaining stones and is not the size of the house's footprint, and no tree is there. At 1122 the south side is a broken, gap-toothed drystone course on a straight cell line, with a tall flat pale slab at the west and water showing through the sand floor beside the elven building.

Look at: 707 play-north/close: the stone enclosure (it should be a model on a pad, with the inside as an instance). 709 play-north: the green socket's straight edge over the cliff and its size against the cabin. 1122 play-north/close: the south wall course, the pale slab on the west and the blue water patches on the floor.

Pictures:
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/709-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/709-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/709-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/709-close.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/707-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/707-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/707-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/707-close.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/1122-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/1122-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/1122-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.271/1122-close.png

## 2026-11-27 (A3 houses worker, fix/houses-a3): the verifier fails of 11-26

- 709 (the cabin's green whole-cell slab over the cliff): FIX.668 (ADR 0146): the slab is gone; the land is levelled under the model's drawn footprint plus a unit, in the land's own surface, eased into the slope.
- 707 (the stone kit enclosure inside): the hut is its own model inside (`house_inside`, ADR 0093) by hand, layout_hand.json mume:3790258: no full-cell kit walls and cobbles inside a one-room hut "of stone and sod"; its floor the land's (ADR 0146). Decided by the A3 worker (Opus), 2026-11-27, the user away (a hand fix for one place, not a rule). Not done: the tree it leans on (no hand tree prop exists; the forest round it stands).
- 1122 S (gap-toothed course): the drystone wall's base stones could sink only 0.3 of their height (side_pieces SPEC bury_hi); on the bank's climb to bridge 257 they shrank five times and fell, bramble fillers closed the rest. bury_hi 0.6 for drystone_wall (a re-run of the footing on the baked land stands all 23 stones). The same class at 1367 W.
- 1122 E (the user, 2026-11-27: "is there a bush wall between the bridge and ... right before harlond door?"): yes: the hedge of 1384:west (Beneath a Large Bridge, drawn under bridge 257 on 1122's east line) stood across the way 1122 east -> 257. bridges_of() cleared only the deck's own axis (north-south); a way off the deck across its axis is now an approach box toward that side (tests/test_side_pieces.py test_t9_a_way_off_the_deck_across_its_axis_is_an_approach).
- 1122 the tall pale slab: the city's gate model urgent_stone_arch_elven (GATE_PICKS) seen edge-on; not a side piece, left as it is.
- 1122 the water through the sand: the coast's sea classes under dry rooms, filed as FIX.673 (not houses).
