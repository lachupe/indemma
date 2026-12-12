---
id: "FIX.922"
kind: "fix"
status: "done"
priority: "P0"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
landed: "28abd2da31b8 2026-12-11"
stage: "shots"
branch: "fix/922-door-fit-zero"
stage_note: "landed 2026-12-11, test-only: python3 tools/verify_tickets.py prove FIX.922 (no pictures)"
prove_by: "doors_smoke,doorway_openings_smoke,edge_kinds_smoke,scripts_compile_smoke,test_city_ring.py,test_door_fit.py,test_fact_owners.py,test_side_kits.py,way_kit_smoke,way_sides_smoke"
---

# FIX.922 — A door leaf and its opening come from two deciders and do not fit
## Goal and scope

Goal 1. The user, 2026-12-05, of the Cloak Room: "This seems like a critical issue, actually. I mean the cloak room problem".
The player (v0.0.1, MAPEDIT.1358, Cloak Room 5089, its north door): "the door does not quite fit the opening".
The user's standing words: "refactor, not per-case fixes"; "I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks."

The class: a door's leaf and the opening its side cuts come from two deciders and do not fit. The side stage lays the doorway piece
(edge `doorway`, KitFace.doorway()) at its own size, so the cut is the piece's opening (a pack's arch 2.7 x 3.4, a rock's hole 2.0 x 3.65, a
wall kit's own gate, a look's built square gate 2.7 x 3.41). The way's window and leaf.size came from WaySides.door_window() (the folk's door,
1.2 x 2.2 for men) and the leaf's shape from DoorLook (leaf "kit": the dungeon kit's arched plain leaf) whatever the doorway was. First
case: MAPEDIT.1358, 5089:north|103448:south: a narrow 1.3 x 2.5 arched leaf in a 2.7 x 3.4 opening, a square one (look/rough/gate) after r8a.

Count on the world baked before the fix (tools/door_fit.py, read only): 1904 leaves drawn by WayObject do not fit; all 1344 in a doorway
piece (1106 width and height, 129 also a square leaf in an arch, 73 width only, 35 a kit model in a pack's arch), and 560 in ways with no
piece, whose opening nobody owns yet.

Fact and owner: new `way.side_opening`, owner bake/edges/way_opening.gd:of (the measured table data/doorway_openings.json,
tools/doorway_openings.py; a look's built gate WayOpening.LOOK_CLEAR_*), written once on the edge's `doorway.opening` by KitFace.doorway().

## Acceptance

- The count (tools/door_fit.py misfits() on the shipped rows) reaches 0, held by tests/door_fit_ratchet.json (only falls) and by a rule test
  on made rooms (tests/way_sides_smoke.gd door_fit(), tests/test_door_fit.py Rule), never by a list of rooms.
- Every drawn leaf is as wide and as tall as its opening (tolerance door_fit.TOLERANCE, 0.02), and an arched leaf hangs only in an arched
  opening; the window is the opening.
- One owner: no leaf or window in a doorway piece sized from the folk's door, a kind's table or a copy of the clear numbers (the facts row's forbids).
- MAPEDIT.1358 verified on the whole Cloak Room after the bake (its north door fills the opening).

## Validation

python3 -m pytest tests/test_door_fit.py tests/test_side_kits.py tests/test_fact_owners.py; tools/doorway_openings.py --check;
Godot: tests/way_sides_smoke.gd, edge_kinds_smoke, way_kit_smoke, doors_smoke, scripts_compile_smoke; after the bake, the ratchet on the
shipped rows (expected: the unowned ways only, slice 2 takes them to 0).

## Decisions and evidence

- Slice 1 (branch wide9/cities-doorfit): the opening of a doorway piece is measured on its model (tools/doorway_openings.py: its triangles
  laid flat, the open run from the foot up; arch where the run near the top closes in under 0.8 of the width). The measurement shows the
  named numbers lie for some kits: numenorean gate_clear says 1.56 x 2.54, its model 1.1 x 2.6 square; rough, timber and troll gates are
  square, not the pack's arch. WaySides.row(): window and leaf.size = the opening (no folk scale) where a piece stands; the plain arched
  leaf ("kit" with no model of its kit) in a square or open opening is a plank (WayOpening.fitted_kind()). bake/side_kits.py reads the
  edge's opening (its own GATE_CLEAR / ROCK_CLEAR copy deleted). WallPieces.build_gate() reads WayOpening.LOOK_CLEAR_*.
- Cities' call (2026-12-05, relayed by the Coordinator), on the hobbit door: the door fits the hole it hangs in, so the opening decides.
  A folk-sized doorway, if wanted, comes from the side stage choosing a smaller piece, never from the leaf (a later ticket line).
- Slice 2 (same branch): a way with no doorway piece has the cut the side stage made as its opening (bake/side_pieces.py cut_of(), from
  the entrance row it wrote: the gap's width, the frame's height where it sets one (posts, a lintel, a rock's mouth, a flush plank wall;
  square where topped, open on posts), else the tallest piece laid beside the gap (a hedge, a kit wall's half walls round a bare gap: open)),
  written once into the row by way_records.set_walls() (row `opening`, both windows, leaf.size). The folk's door stays only where the stage
  wrote no entrance row (about 60 ways in the 12-05 world: a city's ways, a model's face, ways another pass lays). A land gap's width is
  itself the window the stage was given (the folk's door width): the cut follows it, the leaf follows the cut.
- Slice 2 deletions: CaveKit.clear_of() and its GATE_CLEAR/ROCK_GATE numbers, the kits' gate_clear (WallKitRule, KitFace.table()),
  WayLid.hang_kit_leaf()'s default clear, WayLooks.hang_model()'s kit depth (now the opening's), and the entrances header's leaf_size
  (side_frame.fitted(), LEAF_SIDES, LEAF_UNDER; the header carries the cut, `opening`). DoorArch.attach() takes the piece's file
  (WayOpening.clear()); an arch with no record is measured on its own mesh (WayLid.shut_clear()). doors_smoke measures the table again
  on the meshes (MEASURE 0.1).
- The ratchet ceiling stays 1904 until a measurement shows it lower; lowering it after the bake is the Coordinator's.

- Fable's decisions on slice 5's two open calls (2026-12-05, the user away; recorded as Fable's, copied whole from <storage>/coordinator/FABLE-DECISIONS-922-r2.md):
  Read: FIX.922 "Slice 5" on origin/wide10/doorfit-r2, FIX.907 (seat rules, face.wall owner), FIX.928 (a door needs both faces).
  Not run or probed: decided from the records only.

  ## (A) Way-in model faces (101674 N, 9083 N, 15689 S, 13235 W): A1, the model draws its own door

  - Decision: the drawer is "model:<space>"; WayObject draws no leaf there; the misfit check does not measure it.
  - Why: the side stage already holds these faces as "model" (entrance type "model"), FIX.907's seat check counts "a model seat
    counting closed", and the owner rule gives a miniature or instance the ownership. A2 would add a second measurer of a doorway
    the record does not even name: two deciders again.
  - Conditions for Cities:
    1. One decider: WaySides.drawer_of() reads the stage's held "model" from the record and decides nothing itself; WayObject's
       leaf path for such a way is removed, not skipped by a special case. A forbid plus a contract test (a way held "model" has
       no WayObject leaf).
    2. The misfit check counts these ways as "model-drawn" in its output, so they stay visible, not silently dropped.
    3. The model must really show a doorway on that face and the player must walk through it, not through its wall. 13235 W
       (walked through the hut model) is not closed by A1 alone: turn or re-seat the model, or file a model request. No
       WayObject leaf as a patch.
    4. The shut or open state stays readable from the way's marker (PortalIcon reads the way), since the model's door does not move.

  ## (B) Leaf ways with nothing laid on the side (6 ways): no leaf in nothing; the line's owner lays the seat course

  - First, for all six: apply FIX.928. A door flagged on one face of a two-way side is no door (the user: "there is no door,
    for sure") and leaves the list. Only what remains needs a seat.
  - Rings not laid (117094 W hedge, 1919 N fence): the ring lays its course with the gap and the cut (gate_cut(), as for the
    four laid ring gates). Why: FIX.907 "the seat's side always closes; an unlaid seat course is a T8 failure".
  - City keys (115146 N, 115198 S, 13228 E): the city's own wall lays the course and carries the opening. Same rule; the city
    holds the key, so the city is the owner.
  - Interface (15547 E): seat rule (2), the face with a wall of its own or whose side closes; if neither city face closes, it is
    composed as a land way (side_pieces.land_way_course()), the existing path, no new one.
  - Not allowed: dropping the leaf (FIX.907, Fable 12-04: keep the door, "a shut door stops the player in MUME"), a leaf
    standing free, or WayObject inventing an opening.
  - Conditions for Cities: leaf_seat_ratchet most.unseated stays 0 and T8 stays a failure, not relaxed; if a ring cannot be laid
    in this slice, the way is a named hold with its ticket, not a quiet skip; measure the six on a world copy before handing over.

- Coordinator, applying Fable's conditions to the measured 17 (2026-12-05): A1 (the model draws its own door) holds only where condition 3 is
  measured true; "not allowed: dropping the leaf" rules out the other 14, which keep WayObject's leaf. The drawer change in set_walls() is taken
  out until a model's own leaf per face is a measured fact (FIX.934: a tool measures each model's door nodes and doorway per face; set_walls()
  gives drawer "model:<space>" only where true; elsewhere WayObject draws the leaf in the model's measured doorway). The five walled ways
  (101674 N, 106446 N, 15689 S, 17235 S, 2224 S: a space's rooms or shell stand across a way into it): FIX.935. The city keys 115146 N,
  115198 S, 13228 E: the named hold FIX.933.

## Handoff / resume

Updated: 2026-12-05
Commit: wide9/cities-doorfit
Implemented: slices 1 and 2 (see Decisions).
Validation: see the branch report (Python tests; Godot smokes after the 12-05 bake landed).
Next action: land with the next bake; measure the ratchet on it; MAPEDIT.1358 picture on the whole room.
Blockers / unverified: the Godot smokes and the drawn leaf in the room are not run yet.

Slice 3 (2026-12-05, the Fable review of 31ab41538, <storage>/coordinator/FABLE-REVIEW-doorfit-1205.md):
- F1 done: WayOpening.LOOK_MODELS is the one list of the looks whose doorway is a model (timber and rough); WallPieces.model() draws
  WayOpening.look_gate(), its MODELS lost the "gate" entries (the copy that left rough out); a listed model not installed is an error, never
  the built gate. The facts row forbids a second list. The Cloak Room (5089 north, look/rough/gate) now gets the rough model's measured hole,
  2.1 x 3.15 square, depth 0.68 (was 2.7 x 3.41, the built gate); tests/way_sides_smoke.gd asserts the table's row.
- F2 done: tests/test_door_fit.py Table runs tools/doorway_openings.py's measure against the table (skips with no assets/).
- F3 done: tests/doorway_openings_smoke.gd measures every file KitFace.doorway() can name (packs, every kit's gate/gate_open/gate_rock and
  gate variants, every look's gate) against the drawn mesh; doors_smoke's three-piece check moved there. KitFace.doorway_problems(): the
  edge bake (and a patch) stops on a doorway piece with no measured opening, naming the file.
- Fable's design call (recorded as Fable's): the leaf is scaled to the opening, no frame infill; it hangs at the room face of the opening.
  WayOpening.PAIR_WIDTH (2.0) and leaves(): a board ("plank") in a wider opening is a pair, each on its own jamb
  (WayLooks.build_box_doorway(), which also hangs at the opening's depth now); a kit's own leaf model pairs by its shape (WayLid.hang_own_leaf());
  the plain arched leaf stays one (two arched tops do not fill one arch).
- To follow (ticket lines):
  - Model request: a narrower house-door doorway piece per kit (about 1.3 x 2.4) for a folk-sized door, chosen by the side stage
    (KitFace.doorway()), so that the opening, and with it the leaf, is a house door's (307 mannish doors are 2.75 x 3.4 today).
  - F4: a ruin's variant gate is chosen by the bake after the opening was written for the base file (bake/side_kits.py door_mesh() by seed;
    dwarven_defiled/gate 1.6 x 3.2 against dwarven/gate 1.5 x 3.05 leaves a slit). KitFace.doorway() names the variant
    (WallKitRule.variant(kit, "gate", key)), door_mesh() reads the file as given.
  - F5: WayLid.shut_clear() still measures at run time (CaveKit.opening()) and takes the larger of that and WayOpening's;
    WayLid.hang_way_leaf() (a climbing way's door) and the bars (RoomArches.hang_bars()) size their leaf from it, not the row. shut_clear()
    reads WayOpening only; CaveKit.opening() stays the tests' measure.
  - F1b (found in slice 3): bake/side_kits.py LOOK_GATE {"": (4.4, 4.15), "timber": (4.4, 4.4)} is the side stage's own list of the looks'
    gate slot sizes, keyed by the modelled look. The rough model is 4.4 x 4.15, the default's size, so nothing misfits today; but it is a
    copy of WayOpening.LOOK_MODELS by another name. Make the edge's doorway carry the drawn model's file (or the piece's bounds) and delete it.
  - F6 (Coordinator, at the bake): lower tests/door_fit_ratchet.json to the count on the new bake.
  - F7 done in the facts row: bake/side_pieces.py:cut_of() named as the owner for a way with no doorway piece (a disjoint domain).

Slice 4 (Cities, 2026-12-05, fix/door-fit-ratchet-922): measured on the bake of wide9bake (87fd74e4b): misfits 1904 -> 15, the ratchet
lowered to 15 (F6). 5089 north: look/rough/gate, opening 2.1x3.15 square depth 0.68, leaf plank 2.1x3.15 (a pair past PAIR_WIDTH).
Left: 14 unowned (no entrance row): 101674 N, 11493 E, 115146 N, 115198 S, 117094 W, 13228 E, 13235 W, 14423 E, 15547 E, 15689 S,
18174 W, 1919 N, 3902 W, 9083 N; 1 arched leaf in a square opening: 794 W|795 E. With F4, F5, F1b and the model request: the next round.
Slice 5 (2026-12-05, branch wide10/doorfit-r2; the 15 misfits on the landed bake, by cause):
- 794:west|795:east (arched leaf in a square opening): WaySides.fitted() took a kit leaf model on EITHER face as the leaf's own; the seat
  (leaf.hinge) is the side stage's later choice (face_walls()) and fell on face a (the earth look's square gate, no kit, no model). The rule
  now: the plain arched leaf stays only where EVERY face it may hang on has its kit's model; else a plank.
- F4 done: KitFace.doorway() chooses a ruin's doorway variant (WallKitRule.variant(kit, piece, edge key)) before it writes the opening;
  bake/side_kits.py door_mesh() draws the record's file, and the room's builders draw it too (CaveKit.doorway_mesh(): MapRoomView's DoorArch,
  WayOpenings' climbing doorway), no pick by `at` or seed. Forbids: a seed pick named "doorway" in bake/tools Python, WallKitRule.variant(..."gate")
  outside kit_face.gd.
- F5 done: WayLid.shut_clear() carries WayOpening's clear through the piece's place and measures nothing; the bars (RoomArches.hang_bars(),
  by the arch's file) and PortalIcon's door read WayOpening. Forbid: CaveKit.opening( in src/ and bake/ (it stays the tests' check).
- F1b done: the edge's doorway carries the model it is drawn as (`drawn`, WayOpening.drawn_file(); a built look ""), the side stage sizes the
  piece's slot from it; side_kits' LOOK_GATE table of looks is one constant for the built gate. Forbid: a LOOK_GATE table.
- Unowned (14), who holds each key (side_pieces.bin header on the landed bake): a town ring's gate 11493, 14423, 18174 (18799:east), 3902
  (3902:west); a ring not laid 117094 (hedge), 1919 (fence); a city's key with nothing laid 115146, 115198, 13228; the interface (nothing
  drawn) 15547, 13235 (walked through the hut model); a way-in model (held "model") 101674, 9083, 15689|15690.
  Done: a laid ring gate with no gate model and no gatehouse cuts the opening (bake/city_ring.py gate_cut(): the gap between its flanks, the
  flank module's height, open), handed to cut_of() as `gate_cuts` (4 ways expected). Open (a design call, not made here): (a) a way-in model's
  face: the side stage says the model is the frame and holds its leaf (entrance type "model", held "model"), WaySides.drawer_of() still gives
  the leaf to WayObject: two deciders of the drawer; either the model draws the leaf (drawer "model:<space>") or its doorway is measured
  (tools/doorway_openings.py, which model file is the face's is not on the record); (b) a city's or the interface's key with nothing laid:
  no wall, so no opening; a leaf there stands in nothing (should it be drawn?).
- Model request filed: docs/model-requests.md `module:house-doorway-per-kit` (P1).
  Waits on model: module:house-doorway-per-kit
- Not run: the Godot smokes (a quiet window); the count on a world copy (not asked).
- Slice 5, Fable's decisions applied (same branch):
  - (A) A1: set_walls() (way_records.py, the one writer of the stage's answers into the rows) gives a leaf way whose seat a model holds the
    model's drawer ("model:<space>", by.drawer MODEL_SEAT_BY); WayObject draws only drawer "way_object", so no leaf of its own there and no
    special case. WaySides.drawer_of() runs in the edge step, before the stage, and cannot read its held "model": the stage's answer is
    written after it, once (Fable's "drawer_of() reads the held model" taken as: one decider of this case, the stage's). On the landed bake
    17 leaf ways have a model seat (13 of them with an opening today). tools/door_fit.py report() names them "model-drawn"; a forbid on a
    third writer of a row's drawer; contract test tests/test_door_fit.py ModelSeat.
  - (A) open: condition 3, the model shows a doorway on that face and the player walks through it (13235 W through the hut model; the 17
    ways' models): needs a look in Godot; a model that shows none gets turned or re-seated by its rule, or a model request. Condition 4 (the
    way's marker shows shut or open, PortalIcon): not checked yet.
  - (B) FIX.928 applied to the six first: none is a one-face door (117094, 115146, 115198, 13228, 15547: DOOR on both faces; 1919: no DOOR
    flag on either face, a legend home's door, LegendHomeWay.is_door()). The global FIX.928 rule is that ticket's (not implemented here).
  - (B) rings: a hedge, fence or low-wall ring's gate now lays its course with the way's gap (it laid nothing: 117094 Bree's hedge, 1919's
    fence) where the city holds the key, and the gap is the opening (city_ring.course_cut(), open, as tall as the course); a ring gate in
    the apart path (stone and course) now reaches cut_of() too (the slice's first gate_cuts took only owned keys). Nothing stood: no cut,
    the way stays "unowned" in the report (no leaf invented, T8 not relaxed).
  - (B) interface: a door's way is never the interface's (side_city.interface_keys()); the side pass composes it as any land way
    (side_kits.decide() None: its course and gap), and its entrance row is the opening (15547 E).
  - (B) open: the city keys 115146 N, 115198 S, 13228 E (held by the city, no ring row): "the city's own wall lays the course and carries
    the opening" is not built in this slice; they stay "unowned" in the report, named here (a hold of this ticket).
  - Measure: run_df.sh in the storage scratch folder doorfit-r2 (edge step on a world copy, the coarse marks merged, the side stage, door_fit report on
    the 15 ways); waits for the Coordinator's word (Godot).

Slice 5b (2026-12-05, same branch; Fable's A conditions 3 and 4 measured, B's city keys):
- New check tools/model_door_check.gd (headless, `-- --map=`): every leaf way a model draws (drawer "model:*", or a leaf way whose seat face
  a model holds; --seat-only: the side stage's 17), the game booted and each face's room drawn as the window draws it: rays across the side
  through the face's window (WayObject.window_transform() on the room's ground), three heights to 1.8 and three places across, from 1.5 inside
  to 1.5 past the window's depth; door leaves do not count, the land only under a low ray. Condition 4: the leaves the door state swings there
  (WayLid.door_leaves()) opened and shut by WayLid.set_door_open(). PASS where the middle column is clear from both faces and a leaf moves.
- Result on the 12-05 bake (seat only, 17): 3 pass (118096:north, 707:west, 7298:north: a model's own leaves move). 14 fail:
  - walled (condition 3): 101674:north (face b, the space entering-a-damp-chamber drawn across it), 106446:north (the cave shell, Secret/Shell),
    15689:south (the space hidden-camp), 17235:south (the space rael-s-alcove), 2224:south (room 2223's mesh across the window);
  - open but no leaf the door state moves (condition 4): 101336, 13235 (the hut: open from both rooms), 18534, 2547, 3144, 3153, 5279, 706:south,
    9083; and the five walled ones too.
  So A1's drawer answer (set_walls(): the model draws the door) holds for 3 of 17: on the other 14 the model carries no leaf, and WayObject
  would draw none after the bake: the shut state would be unreadable. Not landed as is without a call (the Coordinator / Fable): either the
  model gets the drawer only where it carries the way's leaf (a fact the bake does not hold today: HouseDoor leaves are the model's), or
  PortalIcon shows the state (condition 4 as written; PortalIcon reads no door state today). The five walled ways are placement, not a missing
  doorway: what stands across the window is a space's drawn rooms or shell, or a neighbour room's wall (no model request filed).
- (B) the city keys 115146 N, 115198 S, 13228 E: side_city.own_keys() gives them to the city (outer-edge gates, an entrance into a frame), run()
  lays nothing there (CITY_DRAWN), and face_walls() reads `course:city`, a seat no piece stands on, for towns with no ring. A named hold:
  FIX.933 (the city's pass lays its closure course with the gap, or the key is not the city's; course:city only where something is laid).
  Not built here: no world copy was allowed, and answering `none` alone lifts the unseated count over its ceiling.
  Waits on: FIX.933
- Python: test_door_fit, test_side_city_stacked, test_city_ring, test_side_pieces, test_leaf_seat, test_fact_owners, test_code_stages 226 passed;
  tools/facts.py check ok. Godot (after tools/worktree_setup.sh, one at a time): way_sides, doorway_openings, doors, edge_kinds, scripts_compile,
  architecture smokes pass (architecture first named the check's own ground write; it stands the window by WayObject.stand_on() now).

Slice 5c (2026-12-05, same branch; the Coordinator's decision above):
- A1 taken out by hand (no revert of f45e8bc8a, whose ring and interface work stays): set_walls() writes no drawer; WayObject keeps the leaf of
  a seat a model holds. tests/test_door_fit.py ModelSeat now holds that contract (the leaf stays WayObject's; a row the edge step gives a model
  is reported "model-drawn"); test_way_sides_carried accepts only the gem's drawer again; the facts forbid on a third drawer writer stays
  (allow: way_records, way_sides), its reason reworded. tools/door_fit.py report()'s "model-drawn" now names the rows the edge step or
  ring_gates() give a model (the entrance models' own doors, a gem's gate). Kept: 794 W plank, F4/F5/F1b and their forbids, ring gates and
  courses, the interface way, tools/model_door_check.gd.
- Filed: FIX.934 (a model's own leaf per face, measured), FIX.935 (the five walled ways).
  Waits on: FIX.934, FIX.935, FIX.933
- Python 230 passed (door_fit, way_sides_carried, side_city*, city_ring, side_pieces, leaf_seat, fact_owners, code_stages); facts check ok;
  Godot, one at a time: way_sides, way_object, doors, edge_kinds, scripts_compile, architecture smokes pass. No gate, no world copy (a package ran).

Slice 5d (2026-12-05, same branch; the world-copy trial of 365e3167c stopped on T9, ('bridge:2434', 'piece:tuft')):
- Cause: the ring's course 'ring:town/2434#0' laid tufts on bridge 2434's way: city_ring.clear() cleared every way at CLEAR_H (0.4), a bridge's
  way is BRIDGE_CLEAR_H (side_pieces.bridges_of()), as clear_ways() and verify() read it. Rule fixed: clear() reads each way's own height. Test
  tests/test_city_ring.py RingKeepsOffABridge.
- bake/side_pieces.py main() --stamp: a trial stamps the world copy's rows as extras() does (never data/world); the first re-run measured
  unstamped rows.
- Trial (edge step re-run, main's coarse marks, side stage with --stamp; the storage trial folder doorfit-r2/df): T0, T1, T3, T7, T8, T9, T10 all 0. Census
  against main's world (r8m/before3): corner 3852 -> 3853, own_corner 3966 -> 3968, pseudo 505 -> 506, positions 9048 -> 9052, the rest equal.
  door_fit misfits 6 (all "unowned"), model-drawn 288 (the edge step's entrance models): 115146, 115198, 13228 (FIX.933), 101674, 15689, 9083
  (a model's seat with no cut: FIX.934). Fits now: 117094, 1919, 15547, 13235, 11493, 14423, 18174, 3902, 794.
- Seen, not changed: the stone ring gates' cuts (11493, 14423, 3902) are 3.12 x 6.0, the flank module's height: a leaf 6 tall (gate_cut(),
  slice 5's first commit); 18174's fence gap 5.9 wide.

Slice 6 (2026-12-05, branch wide11/door-form; the user: "About doors - but the door form has to pass"):
- Check (tools/door_fit.py): a misfit is also a FORM mismatch, both ways: a square leaf in an arch (a board, a pair, a slab, a field or
  palisade gate, the timber gate, a kit's square model) and an arched leaf in a square or open opening (the plain leaf, the bars, the elven
  or mannish arched model); and a model leaf drawn more than ASPECT_TOLERANCE (15%) off its own aspect, as WayLid.hang_own_leaf() pairs it.
  A leaf with no outline (growth, rock, cloth, furniture, an inlay) has no form. The leaf models are measured on their meshes by
  tools/doorway_openings.py into data/doorway_openings.json `leaves` (the plain leaf is the gate-door's node "door", 3.0 x 3.6). The measure
  tells arch from square, not round from pointed.
- Count on main's world (c04bc1109, before this fix): 555 (square-in-arch 431, arched-in-square/open 10, distorted 132, unowned 14);
  examples by kind in the state note (<storage>/wide-1203/door-form-STATE.md).
- Fix, the one chooser WayOpening.fitted_leaf() (fitted_kind() deleted; asked only by WaySides.fitted(); facts forbids on both): an arch
  gets an arched leaf (the kit's own arched model where it keeps its shape on every face, else the plain arched leaf, `plain` on the leaf
  so seat_details() writes no kit model); a square or open opening a square leaf in its shape, else a plank; the bars only in an arch; with
  no piece (the side stage's cut, sized later) a model leaf is a plank. A cut is never an arch: way_records.set_walls() refuses one
  (CUT_SHAPES). Seen: kind "pair" carried no model and was drawn as two blocks; in an arch it is now the kit's arched pair or the plain leaf.
- Estimated on main's rows with the chooser applied (a Python mirror, not a bake): misfits 14 (the unowned only); 325 wait on a model,
  shown by report() as "waits-model <request>" (door_fit.WAITS_MODEL): the plain arched leaf or the bars out of shape in the narrow arches
  (dwarven, orcish, the rock's, the elven ruined gate; non-elven doors in the elven gate; the mannish ruin doorway; bars in the packs' arch).
  Model requests: module:door-leaf-arched-narrow (P1), module:door-leaf-arched-ruin-mannish, module:iron-gate-leaf-arched-wide,
  module:iron-gate-leaf-square (P2).
  Waits on model: module:door-leaf-arched-narrow, module:iron-gate-leaf-arched-wide, module:door-leaf-arched-ruin-mannish, module:iron-gate-leaf-square
- Look change: 28 secret slabs in pack arches become the plain arched leaf (stone); barred doors in square doorways become planks.
- Ratchet: not raised (1904 here, 15 on main). The shipped rows read 555 until the next bake; after it, the estimate is 14.
- Tests: Python test_door_fit (Form), test_way_sides_carried, test_side_kits, test_fact_owners, test_code_stages 135 passed; facts check
  ok; doorway_openings.py --check ok. Godot, one at a time: scripts_compile, way_sides (door_form()), doors, doorway_openings,
  door_leaf_kits, architecture smokes pass.

Slice 6b (Cities, 2026-12-05, wide11/door-form; the Coordinator accepted WAITS_MODEL for the 325 under three conditions): WAITS_MODEL may only
shrink (tests/test_door_fit.py WaitsOnlyShrink; an entry goes when its model is installed and fitted_leaf() takes it); each request row in
docs/model-requests.md names its count and two example ways (narrow 300, of which the mannish ruin doorway 14; bars arched wide 25; bars
square 9, a plank today). Follow-up line: leaf kind "pair" (DoorLook: a kit's own pair leaf) carries no model, so WayObject draws two
square blocks; in an arch the form rule now gives the kit's arched pair or the plain leaf, in a square opening it is still two blocks:
the pair must draw its kit's pair model (or a board pair) through the one chooser.

Slice 6c (Cities, 2026-12-05): on the wide11bake world (dedc11603) door round 2 brought misfits 15 -> 6 (all unowned: FIX.933, FIX.934);
the ratchet lowered to 6. With this branch's form rule the shipped rows read 468 until its bake (431 square-in-arch, 22 stretched models,
9 arched-in-square, 6 unowned); the form chooser should take them back to 6 (the estimate), the 325 waiting on their models listed apart.

Slice 7 (Cities worker, 2026-12-05, wide12/model-leaf-934; slice 6b's "pair" line): WayOpening.fitted_leaf(), the one chooser, takes DoorLook's
pair leaf (PAIR_LEAF, a kit's own leaf modelled as one of a pair) as a kit leaf: its own pair model where it keeps its shape on every face
(seat_details() carries `pair`, WayLid.hang_own_leaf() hangs two), else the plain arched leaf in an arch and a plank (a board pair past
PAIR_WIDTH) elsewhere. No row leaves the chooser as "pair"; WayObject's two-block pair drawer and WayLooks' "pair" case are deleted.
tests/way_sides_smoke.gd door_form(): pair cases and a sweep that no choice is "pair". BOARDS no longer lists "pair".
FIX.934 slice 1 on the same branch: trial door_fit misfits 6 -> 5 (15689|15690 drawn by its model's measured leaf).

Slice 8 (Cities, 2026-12-05, wide15/miniature-leaves-922; development pictures new-1205b, 105224 N: an elven gate arch standing empty):
the cause is a class, not the room. MapRoomView.build_map_room() hung no WayObject in a room drawn inside a miniature (`if not miniature`,
since FIX.794 slice 2), and LocalSpaceRoot.welcome() relights such a room when the body comes in but never added its ways: every leaf and
every secret's cover in a miniature's rooms was missing (probe: view 105224 miniature=true, no WayObject holder; door_fit counted the
row fitted, because the row is right and only the drawing skipped it). The guard is gone: every room view hangs its ways, a miniature's at
its scale (the leaves are in the room's frame). The owner rule (the user): "the miniatore or instance should always take ownership". The
door state reaches them as any room's: DoorState follows every MapRoomView the window adds (child_entered_tree -> WayObject.follow_doors()),
a miniature's included (MapWindow.make_room() adds each view to the window).
101637 W (Ruin_Doorway_Mannish and its leaf not seen, a dark bar across the path): open. The leaf is drawn upright, 1.3 x 3.55, on its view's
ground; the lead is drawn land standing over the room's ground there (the doorway's lintel the bar). One capture after wide15bake lands.

Slice 9 (Cities, 2026-12-05, wide16/miniature-seat-922; 101637 W, new-1205b: no doorway, a dark bar across the path): the cause is the
leaf's seat, a class. 101638 is a room of an in-place miniature (space:a-partly-roofless-room) drawn on 101637's land at 0.219; the doorway
(Ruin_Doorway_Mannish) is its kit's, drawn in its own view at that scale, and the side is the miniature's own (side_miniature.own_side()), its
reed course laid at 0.219 with the way's gap (0.22 m, the doorway's 1.3 x 0.219). Both faces read that course as their wall, so
side_stretches.seat() fell to the door's word and hung a full-size 1.3 x 3.55 leaf on the land face, with no doorway round it and the
miniature's low course across it (the "bar"). The user: "the miniatore or instance should always take ownership": seat() takes the face of an
in-place miniature's room after a model's (side_pieces.miniature_face() from world["mini_rooms"]); fact face.wall says so. On 046365b4b it
changes the seat of 14 way_object leaf ways (101637 W, 105465 N, 13784 S, 21893 E, 10 kit-faced such as 110430 W); every new seat stands a
wall (leaf_seat_ratchet 0 holds). The drawn-land lead of slice 8 was wrong: the leaf stands on its view's ground.
The Coordinator's rule with it: no closing piece in a door's opening, tools/door_fit.py crossed() and tests/door_opening_ratchet.json
(only falls; 1 today, 1919 N's 0.32 m reed of 2661 S); FIX.949 empties it.

Flying doors hunt (2026-12-10, fix/flying-doors; the user: "esp. interested in broken terrain and flying door"): of the six cases only
MAPEDIT.1346 had a door piece nothing holds: the side stage's dark 'recess' sheet in a rock course (28 in the world). Fixed in side_frame.
frame_pieces() (no sheet), rule NothingUnheld, census tests/frame_pieces_ratchet.json. The others have other causes (notes in each ticket
and the hunt note doors-notes.md (storage, tmp, hunt); pictures <storage>/shots/flying-doors/now/ (main 2da5f9ba54)): FIX.524 mineworks props, MAPEDIT.827 which room is Tharbad's gate, FIX.1020 already a 1.4 field gate (yard_gate), FIX.1000 the
vertical way's drawer in open air, MAPEDIT.1355 the land mouth and the kit's gate_rock as two drawers of one opening. Still open from slice 9:
leaves on a model face with no doorway (FIX.934/935).

Closing slice (2026-12-11, bug fixes session): on main a75a481c4b, tools/door_fit.py misfits() on the shipped rows finds 0
(the ceiling was 6: the city keys went with FIX.933, the model seats no longer count). tests/door_fit_ratchet.json lowered to
0. Acceptance left: MAPEDIT.1358, the whole Cloak Room 5089 after the package's bake (verifier, stage shots). FIX.934 (a
model's own leaf per face) and FIX.935 (a space standing across a way) stay their own tickets.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (28abd2da31 2026-12-11 FIX.922: the door-fit ceiling falls to 0); not re-verified by picture.
