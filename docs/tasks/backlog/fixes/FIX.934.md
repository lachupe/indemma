---
id: "FIX.934"
kind: "fix"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.934 — A model's own leaf per face is a measured fact
## Goal and scope

Goal 1. The user, 2026-12-05, of the Cloak Room: "This seems like a critical issue, actually. I mean the cloak room problem"; "refactor, not
per-case fixes"; "I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks."
Owner rule (the user): "there might be a miniature or instance logo behind. In this case the miniatore or instance should always take ownership though".

Follows FIX.922 slice 5 (the Coordinator, applying Fable's conditions to the measured 17, 2026-12-05). A leaf way whose seat face a model holds
(bake/side_pieces.py face_walls(): face.wall "model:<space>") may be drawn by the model only where the model really carries the way's door on
that face: a doorway the player walks through and a leaf the door state moves. Nothing records that today, so set_walls() writes no drawer and
WayObject draws the leaf, whatever the model shows.

The fact: a model's own leaf per face. A tool measures each model's door nodes (HouseDoor leaves, a gem's gate) and its doorway per face, as
tools/doorway_openings.py measures a doorway piece (the table data/doorway_openings.json, checked against the drawn mesh), into a table the
bake reads. bake/way_records.py set_walls() reads it: drawer "model:<space>" only where the model's face has its own leaf; elsewhere WayObject
draws the leaf in the model's measured doorway (its opening, way.side_opening), never the folk's door in a wall.

Fact and owner: new: model.face_leaf (the measuring tool and its table); readers bake/way_records.py set_walls(), tools/door_fit.py, tools/model_door_check.gd.

## Acceptance

- One table, one measurer: every model a seat can name has, per face, {own leaf, doorway opening} measured on its mesh; a check fails on a
  model a seat names that the table lacks.
- set_walls(): drawer "model:<space>" only where the table says the face has its own leaf; tools/model_door_check.gd passes on every such way
  (passage clear and a leaf the door state moves).
- Every other seat-in-a-model way keeps WayObject's leaf, sized to the model's measured doorway (door_fit misfits 0 on them).
- No leaf dropped (Fable 12-05).

## Validation

python3 -m pytest tests/test_door_fit.py tests/test_way_sides_carried.py; the measuring tool's --check; Godot: tools/model_door_check.gd
--seat-only on the baked world (one Godot), way_sides_smoke, way_object_smoke.

## Decisions and evidence

- FIX.922 slice 5b, tools/model_door_check.gd --seat-only on the 12-05 bake (<storage>/wide-1203/doorfit-r2b/seat.json):
  - pass (the model's own leaves move, passage clear): 118096:north|118097:south, 707:west|709:east, 7298:north|99911:south;
  - passage open, no leaf the door state moves: 101336:north|103028:south, 13235:west|13236:east, 18534:north|18826:south, 2547:west|17720:east,
    3144:west|3148:east, 3153:west|3154:east, 5279:west|5280:east, 706:south|707:north, 9083:north|9211:south;
  - walled (FIX.935): 101674, 106446, 15689, 17235, 2224.
- The Coordinator (2026-12-05): A1 holds only where condition 3 is measured true; "not allowed: dropping the leaf" rules out the other 14.

## Answer 2026-12-09

Asked a third time (the same question as on 2026-12-08, by this session, in a round over the open questions), the
user, 2026-12-09: "i have no fucking idea what you are talking about. I need sample, picture or better explanation.
Who handpicked the models then, if they dont fit? or do they fit?"

What the data says about "who picked": only 7 rooms of the hand layer carry a house_model written from a map edit
of the user's (MAPEDIT.323, 807, 878 and the like). The rest of the 27 were chosen by rules, not by a hand: the house
census (tools/house_waves.py, FEAT.271, data/overlays/house_census.json), a building in place, or hut words in the
room's text. "Hand-picked" in the question was wrong for most of them.

Decided by Fable, 2026-12-09 (the user could not judge it without a picture and should not be asked again in
words): a building's model does not stand over a room that is open ground or a cellar. For each of the 27 the owner
either seats the model on the building's own room (where the texts name one) or drops the rule's pick for that room,
and the result goes to the user as before/after pictures at acceptance, never as a question in words. 13397 (roofed,
standing nowhere for another reason) is looked into by the owner.

Told that most of the 27 were chosen by rules and not by a hand, the user, 2026-12-09: "Then don't put them, if it
does not fit". This replaces the Fable decision above for the rule-chosen ones: a model a rule (the house census, a
building in place, hut words) chose for a room that is open ground or a cellar is not put at all; the rule's pick for
that room is dropped, and the rule is changed so it no longer picks for such rooms (the source, not 27 cases). Only a
model that one of the user's own map edits named is seated on the building's own room instead.

The question as it stood: Hand-picked (house_model) and Dunland hut models over rooms that are no ruin, so ADR 0259 ("ruin models - i guess let ruins stand chosen models") does not cover them: 27 rooms whose chosen model stands nowhere (probe on 046365b4b). Standing a house model over open ground or a cellar puts the body inside the model; slice 1c took 15690 (an open camp) off for that. Should a chosen model stand over such a room too? Recommended: no; the hand line goes on the building's own room instead. Asked through the Coordinator at its next report.

- Roofed, standing nowhere for another reason: 13397 Dunland_Round_House (hut).

## Handoff / resume

Updated: 2026-12-05
Commit: wide10/doorfit-r2
Implemented: nothing yet (the record).
Validation: none.
Next action: write the measuring tool and its table (models a seat names: way-in models, house models, icons, gems).
Blockers / unverified: which model file a "model:world" seat names is not on the row (face_walls() names the space, or "world").

Slice 1 (Cities worker, 2026-12-05, branch wide12/model-leaf-934 from wide11/door-form):
- The table, one measurer: tools/model_doors.py measures every model a seat can name (assets props/meshy-*, town/meshy-*,
  nature/fantasytown: 1031 files) into data/model_doors.json: per model its bounds and, per face ("front" +Z, "back", "right", "left") that
  carries `leaf_` nodes (HouseDoor's, GemLeaves'), the leaves and the doorway they stand in (their outline: width, height, sill, shape,
  depth; model units). 36 models carry a leaf; every house's leaf is on its front. A face with no leaf node is not listed: the model has
  no door of its own there. `--check` compares the table with the meshes; `--check --world=DIR` fails on a model a seat names that the
  table lacks (ok on main's world). Facts row model.face_leaf (drawn_check tools/model_door_check.gd).
- Readers: bake/model_doors.py Faces.of() answers per way face {file, face, leaf}: the building model over the face's room (or the far
  room's), the face of it the way meets, the table's own leaf there; a way-in portal model's front. The house's turn stays MapRoof.entrance()'s
  (lid's room order, then SIDES order, a door first); house_front() reads it only where the rooms force it (every way out through a door
  leaves one room: first in SIDES order); else "unsure" (no model drawer); a way between two rooms of one house is "inside".
  side_pieces.face_walls() puts it on each "model:" face; way_records.set_walls() writes face.model {file, face} (the open point: the seat
  names its model file) and, where the answer's leaf is true, drawer "model:<space>" with by.drawer MODEL_LEAF_BY. Elsewhere WayObject keeps
  the leaf in the way's opening (a doorway piece's or the side stage's cut).
- Trial (edge step + side stage --stamp on a world copy, the storage scratch trial w12b/df): door_fit misfits 5 (all unowned), model-drawn 292.
  Of the 17 model seats: model-drawn 15689|15690 (Village_Timber front), 2224|2227 (Ruined_Stone_Cottage front), 707:west (Small_Cabin),
  7298|99911 (Small_Cabin); WayObject's leaf in a measured opening: 12 (706:south|707:north meets the cabin's right face: no leaf).
  Still unowned: 101674|101675 (inside the tower: both rooms one model, no face of it; walled, FIX.935) and 9083|9211 (the hollow tree:
  no leaf node, no doorway measured: no opening on the record).
- Left: "unsure" houses (118096, 13235, 18534, 9083): the runtime's lid order picks the front; the bake cannot read it (make
  MapRoof.entrance() read a bake answer, one decider). A doorway measure for a model with no leaf (the tree's hollow) or a model request.
  The edge step's 125 SpaceNesting.house_model() rows (drawer model) are not yet checked against the table.

## Handoff / resume (slice 1)

Updated: 2026-12-05
Commit: wide12/model-leaf-934
Implemented: the table and its measurer, bake/model_doors.py, set_walls() drawer from the table, model_door_check picks the rows up.
Validation: Python test_door_fit (ModelSeat, ModelFaces), test_way_sides_carried, test_fact_owners, test_code_stages pass (Ratchet red on the
pre-bake shipped rows, 468 > 6, as on the base branch); facts check ok; Godot way_sides, way_object, doors, doorway_openings, door_leaf_kits,
scripts_compile, architecture smokes pass; trial and model_door_check in <storage>/wide-1203/w12b-STATE.md.
model_door_check --seat-only on the trial world (MUME_WORLD_FINE=the storage scratch trial w12b/df/world; its mdc.json): 17 ways, 3 pass.
Model-drawn by the table: 707:west|709:east PASS, 7298:north|99911:south PASS (the cabin's leaves move); 15689|15690 and 2224|2227 FAIL:
walled (FIX.935's list) and secret on both faces (HouseDoor hands no leaf until the way is found, by design), so the state check reads none.
118096:north (unsure, WayObject's leaf) still has the model's leaves moving too: a double door until the front is one decider's.

Slice 1b (Cities worker, 2026-12-05, same branch): why 15689 S and 2224 S have no leaf the door state moves.
- Read from code and data, then probed (one Godot on the trial world: MapBuildings.key_of(), the drawn MapRoof's named model, front, leaves). The front is not the cause: 15690 (Hidden
  Camp) and 2227 (A Ruined Cottage) each have one way out (north, a hidden door); house_front() and MapRoof.entrance() pick it alike.
- The cause is one step earlier, whether the house model stands at all, decided twice: the bake's EdgeTable.building_models()
  (DoorLook.building_model() minus a lidless room) gives the way to the model; at run time the model stands only as a MapRoof lid's
  named_model, and a lid exists only where MapBuildings.key_of() registers a building (encloses(), not lidless, not aloft, not streets,
  sunk, under rock or ruined()). 2227's name says ruined: no lid, no model, no adopt_door(). 15690 is not enclosed (encloses() false: a camp whose
  portal is a cave's mouth): no lid. The world faces show the miniatures' portal icons (a hut, a cave), not the house models.
- Option (a) taken: both rows move to tools/model_door_waits.json section "FIX.934 slice 2" (shrink-only, WalledOnlyShrink); model_door_check
  excuses them only while no leaf moves. Their leaves are not handed to WayObject in this slice: any rule for it in the bake would be a
  third copy of MapBuildings.key_of(); the one decider is slice 2's.
- Slice 2 (one decider for whether and where a house model stands): the bake's edge step asks MapBuildings (key_of(), and the front as
  MapRoof.entrance() picks it, moved to shared) once and writes {rooms, model, front} per house; MapRoof reads that record instead of
  key_of()+entrance() for a named model; bake/model_doors.py reads the same record (house_front() and its UNSURE deleted). Bigger than half a
  day: the lid grouping is per drawn level and footprint (MapBuildings.on_level(), main_footprint()), the 125+ house models' walls and
  pads move with it, and it needs an edge re-bake to verify.
- 118096:north|118097:south (Log Collection Area, Village_Timber over 118095+118096, door ways out of both rooms): the bake says "unsure"
  (WayObject's leaf), the run time's lid (Roof_118095, rooms 118096 then 118095) fronts the model north of 118096 and its own leaves move too: a double door. Slice 2 removes it.
- 9083:north|9211:south (the hollow tree, space inside-the-belly-of-an-old-tree, leaf "roots"): no leaf node and no doorway measured on the
  model, so no opening on the record; needs a doorway measure for leafless models (tools/model_doors.py) or a model request.
- Validation (slice 1b, merged with wide11/door-form e343c4616): model_door_check --seat-only on the trial world: 4 ways, 2 PASS (707:west,
  7298:north), 2 WAITS on FIX.934 slice 2 (15689 S, 2224 S), 0 fail, exit 0. Python test_door_fit, test_way_sides_carried,
  test_fact_owners, test_code_stages, test_side_kits pass but the pre-bake Ratchet (468 > 6, shipped rows); facts check ok; Godot
  scripts_compile, architecture, way_sides, way_object, doors, doorway_openings, door_leaf_kits smokes pass. The waits list moved to
  tools/model_door_waits.json (architecture: a tool reads nothing under tests/).

Slice 1c (Cities worker, 2026-12-05, same branch; the Coordinator: no leaf may be dropped, so 15689 S and 2224 S may not wait):
- One fact, house.model_stands: MapBuildings.stands() (shared): a lid stands over the room (key_of(), the window's and a miniature's lids)
  or it is the way in of a legend home standing as the town's house (LegendHouse). EdgeTable.building_models() keeps a room's model only
  there; its own copy of the lidless rule is deleted, and the registry forbids it elsewhere (drawn check: tools/model_door_check.gd).
- Measured on a world copy (edge step, coarse marks, side stage --stamp, census, door_fit): models 279 -> 239, none gained; the 40 lost are
  the rooms the game never stood a model over (7 ruined by name, 5 in a ruined or sunk group, 28 not enclosed). 15689 S and 2224 S go
  to WayObject's leaf (door_fit: fits). T0-T10 0; door_fit misfits 5 (all unowned, as before); model-drawn 292 -> 290.
  Census: double 0 -> 4, all from squeezed miniature rooms now laid (18762 Under the Barn, 0.19 x 0.096 cell; 105510/105511, 0.073
  cell wide): a question for the Coordinator.
- The waits list is empty; its slice-2 section and the checker's path for it are deleted.
- Left: Settlements.turf_house() (edge_ways: arch suppression and a legend home's face) still asks has_building_model() without the stand
  test; FEAT.271's ruin models over rooms named ruined never stand (FIX.652: no lid over a ruin); 118096's front stays slice 2.
- Validation (slice 1c): model_door_check --seat-only on the world copy: 2 ways, 2 PASS (707:west, 7298:north), 0 wait, 0 fail. Python
  test_door_fit, test_way_sides_carried, test_fact_owners, test_code_stages, test_side_kits pass but the pre-bake Ratchet (shipped rows);
  facts check ok; Godot scripts_compile, architecture, way_sides, way_object, doors, buildings, entrance_models, smial_roofs,
  building_fronts, legend_home, house_door, lid_height_map smokes pass.

Slice 1d (Cities worker, 2026-12-05, same branch; the Coordinator: slice 1c's census `double` 0 -> 4, and one owner of "a model stands"):
- Thin rooms, one line (bake/side_stretches.py one_lines(), read by plan()): two keys on parallel lines of one storey stand on ONE line where
  their rooms are drawn on one cell, they overlap along it, and they stand closer than the deeper course's own depth (depth(): how far its
  candidate stones reach across). The join is the keys' (with the keys of their own line overlapping them), never whole lines: the first
  trial joined whole lines and a cell-deep room's north and south became one line (46 keys). line_of(..., joined); plan(), owners() (T10),
  others(), covered(), unclosed() (T0) and way_spans() read it; side_pieces keeps it in the pass result for the holds' proofs and side_frames.
  No per-room list.
- One stand test: Settlements.turf_house() and has_building_model() are deleted (has_building_model() copied DoorLook.building_model()'s
  "whether" with no stand test). DoorLook.standing_model() is building_model() where MapBuildings.stands(); EdgeTable.building_models() and
  EdgeWays.house_stands() (a legend home's house "model", no read arch before a house) read it; facts row house.model_stands forbids the old
  names.
- World copy (the slice 1c base; edge step, coarse marks, side stage --stamp, census, door_fit): census double 4 -> 0 (base 0), one_floor 9,
  end_meet 169, apart 331, corner 3870, own_corner 3988, inside_apart 212 (both above the pre-1c base by 1c's newly laid model rooms, both
  lower than 1c), pseudo 506; T0-T10 0; door_fit misfits 5 (all unowned), model-drawn 290. 13 keys lay nothing now (held stretch or open,
  proven): 18762 S, its twin 18761 S, 105511 W, and half-cell rooms whose courses reach across each other's line (10167/22618, 17171/16600,
  16739, 17175, 2734/2735, 5635, 110296|117601). Edges: models unchanged; 5 ways gain the arch their words read, before a model the game
  never stands (103074|103075, 113745|113746 Ruined Farmhouse, 2729|2730, 2863|2864, 3028|3029 In a Farm); no legend home lost its house.
- Validation (slice 1d): model_door_check --seat-only on the world copy: 2 ways, 2 PASS (707:west, 7298:north), 0 wait, 0 fail. Python
  test_side_stretches (ThinRooms, 6 new) and every test_side_*, test_door_fit, test_way_sides_carried, test_fact_owners, test_code_stages,
  test_side_kits pass but the pre-bake Ratchet (shipped rows); facts check ok; Godot scripts_compile, architecture, way_sides, buildings,
  entrance_models, legend_home, house_door, building_fronts smokes pass.

Slice 2 (Cities worker, 2026-12-05, branch wide13/house-front-934 from fb9ee4008):
- One decider, fact house.front (new row; owner src/shared/rooms/door_look.gd:house_record): MapBuildings.register() keeps a building's
  rooms in id order (they came in the search order from whichever room was asked first: the window's lid order the bake could not know);
  describe() puts the house record {rooms, model (first room's DoorLook.building_model()), front (front_of(): first door way out, else first
  way out, over ALL rooms and storeys)} on the building; on_level()/main_footprint() carry it to every lid. MapRoof.build() reads it
  (named_model, entrance() for a named model); named_house_model() and MapRoof.ways_out() deleted (MapBuildings.ways_out()/front_of()).
  EdgeTable.house_records() -> edges.json.gz `houses` (edge_pieces section); bake/model_doors.py Faces reads it: houses(), house_front()
  and UNSURE deleted. Forbids: house_front/UNSURE in bake, ways_out/named_house_model funcs outside map_buildings.gd.
- What changed at run time: a named model's front is the whole building's (upper-storey lids no longer guess a side; 107263's upper lid now
  faces 107263 east, not 107264 west); multi-door houses take the first door in id order (2527, 6164, 9757, 78443, 107545, 117320, 118095).
- 118096:north|118097:south: record front 118095:south (door to 118084); 118096 north is the model's back: WayObject's leaf only.
- World copy (storage tmp w13/t1 from w12b/df4): edges/doors/sides/models identical, houses 186; T0-T10 0; census identical (double 0);
  door_fit misfits 2 (101674, 9083 unowned; 115146/115198/13228 gone with the base merge); model-drawn 290 = 290; drawer changes 0;
  face labels on 19 rows (unsure -> back/front; "" -> front on doorless fronts). model_door_check: 2 seat ways PASS; new "one leaf" pass
  (every leaf way WayObject draws in a model wall has no model leaf on it): 14 ways, 0 with a model leaf too (118096 north among them).
- Findings, not fixed: bake/house_pads.py groups()/door_sides() and bake/side_small.py building_of() are further copies of the grouping;
  13764 and 17237 sit under a house model without a model of their own (not in edges `models`: walls laid under the model).
- Layer fix (Cities session, same day): architecture_smoke refused MapBuildings (map layer) calling DoorLook (rooms layer) for the model.
  The map layer now builds the plan only, MapBuildings.house_plan() {rooms, front}, which describe()/on_level() carry to every lid; the
  record's model is added by DoorLook.house_record(plan) (the rooms layer's, beside building_model()), read by MapRoof.build() and
  EdgeTable.house_records(). Same record as before, so the trial's edges stand. Smokes scripts_compile, architecture, buildings,
  building_fronts, legend_home, house_door pass (the worker's run: way_sides, entrance_models pass too); Python test_door_fit,
  test_edge_pieces, test_fact_owners, test_code_stages, test_vocab_parity pass; facts check ok.

Slice 3 (Cities worker, 2026-12-05, branch wide14/house-copies-934 from 3794fb09f; the house record is the one grouping):
- Deleted copies: bake/house_pads.py groups() (house_floor rooms of one model path joined by an exit) and door_sides() (every best-ranked
  side out); bake/side_small.py building_of(over, edges) (a union of model rooms over the edges' exits, a copy of MapBuildings.key_of()) and
  _room_order(). building_of(houses) keys each room of a house record by its first room; table_buildings() reads the table's `houses`.
  house_pads.lay(rooms, plates, houses, floors) pads each record over its rooms on the land (settle house_floors), turned to the record's
  front (no front: both turns); bake/surface_io.py edge_houses() hands the edges' `houses` to the surface (edges is a fine_field input).
- One source for `models`: EdgeTable.building_models(houses) lists every room of every record under the record's model. The class behind
  13764 and 17237: building_models() asked each room's own DoorLook.building_model(), the record stands the first room's model over all
  its rooms, so a record room with no model of its own (no house_model, house_in_place or hut words) was left out (MAPEDIT.878's hand
  house_model on 17239 was a per-case fix of the same class). DoorLook.room_house() is a room's record (stands(), key_of()'s plan or a
  legend home alone); standing_model() reads it, so EdgeWays.house_stands() asks the record too; EdgeTable.house_records() uses it.
- Model-less buildings: neither building_of() nor the pads serve them (building_of() covers model rooms only, the pads house_floor rooms
  under a model), so no second path. A model the game never stands has no record and now no pad.
- Facts: building.rooms folded into house.front (readers, guards, drawn_check, the union_rooms forbid); forbids (removed_by FIX.934 slice
  3): building_of() not of houses and _room_order() in bake, groups()/door_sides() in house_pads.py, and (house.model_stands)
  building_models() not of the records.
- World copy (storage tmp w14/t1 from w13/t1; edge step, side stage --stamp, census, door_fit): edges: only `models` changed, +13764
  (Dunland_Chiefs_Hall), +17237 (Hobbit_Stone_Cottage), none lost; houses, edges, way rows identical (0 changed rows). Side pieces' bytes
  identical; header inside_only changed on 29 keys: 13764's and 17237's walls (east/north/south, east/north/west) are now their houses'
  kit walls seen from inside only (before: shown round the standing model), their house's lists gain them; 2219 and 13233/13234 leave
  their neighbour's lists (two lids and two models in the game, joined by a way in the old union). Census: double 0, end_meet 169 -> 168,
  inside_apart 212 -> 213 (the same pair 13764:east|13767:east, now an inside wall), rest identical; T0-T10 0; door_fit misfits 2 (101674,
  9083, unowned), model-drawn 290.
- Pads (offline from the slice-2 surface rows with the new records, the same rects; no bake): 6 rows go: 1020, 9188 (Ruined_Stone_Cottage),
  113746 (House_Ruined), 3029 (Farmhouse), 119764 (Elven_House) have no record (the game stands no model there: a pad under nothing), and
  the merged 2217+2219+110143 becomes [2217,110143] and [2219] (two models in the game); 707 and 11905 held both turns, now the record's
  front west: half 6.442 x 6.442 -> 5.264 x 6.442. Every other laid pad identical. 29 -> 25 laid.
- Findings, not fixed: MapLayout.house_floor() does not ask whether the model stands, so the five unstood rooms above still lose their
  floor plate and take the land's terrain with no model drawn (FEAT.271's ruins among them).
- Validation (slice 3): model_door_check --seat-only on the world copy: 2 ways, 2 PASS (707:west, 7298:north), 0 wait, 0 fail; one leaf:
  14 ways WayObject draws in a model wall, 0 with the model's leaves too. Python test_side_* (33 modules), test_door_fit, test_house_pads,
  test_building_rooms, test_fact_owners, test_code_stages, test_vocab_parity, test_edge_pieces pass; facts check ok; Godot scripts_compile,
  architecture, way_sides, buildings, entrance_models, legend_home, house_door, building_fronts smokes pass.

Slice 4 (Cities, 2026-12-05, wide16/ruins-stand-934; ADR 0259): the user, on the ruin question (verbatim): "ruin models - i guess let
ruins stand chosen models". FIX.652 gives a ruin no lid, and since slice 1c a building model stands only where MapBuildings.stands() says,
so every model a hand chose for a ruin (FEAT.271: Ruined_Stone_Cottage, House_Ruined, Ruined_Cabin) stood nowhere. Now a ruin one of
whose rooms has a chosen model is a building whose model stands over all its rooms, roofless ones too (MapBuildings.housed(): encloses()
or a ruin with a chosen model; key_of() registers a ruined group only with one); its model stands in place of a lid. MapBuildings.chosen()
is the one reading of the chosen-model lines (a hand's house_model, a building in place, a hut); DoorLook.building_model() resolves its
file from it. Probe on 046365b4b: 13 rooms stand their model now (1020, 2227, 9188, 104072, 113746, 101638/101639, 105510/105511,
117589-117592); a ruin with no chosen model keeps no lid. Left, not decided: 27 rooms whose hand or hut model still stands nowhere
because they are no ruin, open ground or a cellar (3029 Farmhouse, 119764 Elven_House, 13394-13397 Dunland_Round_House, 18762
House_Ruined over Under the Barn, ...; the probe's list in the hand-over).

## Answer 2026-12-08

The question: Open ground (sky open): 3029 Farmhouse (In a Farm), 6563 and 17770 Numenorean_Tower_Ruined_Shell, 7810 and 96013 Village_Timber, 9212 Single_Tree_Hollow_Old, 12591 Ruined_Stone_Cottage, 13235 Dunland_Round_House (hut), 18071 and 119961 Hobbit_Low_Thatch.

The user's words (tools/accept.py, 2026-12-08-2309.json):

> dont know. Every one i open is broken somehow. Lets retry later

## Answer 2026-12-08

The question: Cellar or underground sky: 6562 Numenorean_Tower_Ruined_Shell, 13394-13396 Dunland_Round_House (hut), 15690 and 79965 Village_Timber, 18762 and 110999 House_Ruined, 101675 Tower_Small_Mannish, 102652 and 110628 Farmhouse, 105039 Hobbit_Thatched_Cottage, 107566 and 119050 Ruined_Cabin, 119764 Elven_House, 119959 Hobbit_Low_Thatch.

The user's words (tools/accept.py, 2026-12-08-2309.json):

> also broken miniatures

## State 2026-12-17 (old bugs batch 20)

Measured on main 708a8646f0 (one headless Godot, `tools/model_door_check.gd --seat-only`, log `<storage>/ticket-analysis-1216/b20/mdc-seat.log`):
- The table and its one measurer, the drawer from the table, and the one-leaf rule hold: 39 ways the bake gives to a model's own leaf;
  every one has a leaf the door state moves (0 "no leaf"); the one-leaf pass found no WayObject leaf in a model wall with the model's
  own leaves too. `python3 -m pytest tests/test_door_fit.py tests/test_way_sides_carried.py`: 46 passed; tests/door_fit_ratchet.json
  misfits 0 (9083's and 101674's unowned leaves gone since 2026-12-11).
- The user's 2026-12-09 rule ("Then don't put them, if it does not fit"): none of the 27 rule-chosen rooms of the 12-08 questions
  (3029, 6562, 6563, 7810, 9212, 12591, 13235, 13394-13397, 15690, 17770, 18071, 18762, 79965, 96013, 101675, 102652, 105039, 107566,
  110628, 110999, 119050, 119764, 119959, 119961) stands a model in today's data/world/edges.json.gz `models`.
- Still failing: the passage. 18 of the 39 are walled, 15 of them from face a's room by that room's own space as drawn (space:fields-of-combe
  4, trail-to-a-farm 2, field-of-pipe-weed 2, cobblestone-street 2, a-ruined-cottage 2, rushey, broken-hilltop, between-the-gates,
  a-space-in-dunland-3, an-overgrown-courtyard) and 3 by a neighbour's roof (Roof_2217, Roof_2219, Roof_17700). That is FIX.935's class
  (a space's drawn geometry across a way), not this ticket's fact; this ticket's last acceptance line closes when FIX.935 does.

## Refresh 2026-12-22

Waits for FIX.935 (a space's rooms stand across a way into it) only: 18 of 39 passages are still walled and belong to that class. FIX.935 had a landing on 2026-12-19 (41cb230cd3) and is still open. The handoffs above are done work.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
