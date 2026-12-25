---
id: "FIX.794"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d85ed13fc05e 2026-12-21"
requests: ["790399e5cc1651055158061546597860", "b2c3627c9e6d80fa79032e129c7b2f78", "93ae0373b8fafaa83a74bc5d49c12f70", "7153c78f4def6548bae84f539b35b1e4", "48f4c0bdf73b4f7c0c43a2751879211e", "0be411b0ad3b098bb5a777b0940ea8a7", "2423da008013b520866ff3779418e0a6", "5cf51dfb998c842f921a17b0a095bd5a", "1a0c1b056688ac130ce53b31667374a7", "bea571ecb6baa3e0406156d2c7e6b51c", "07f4b7ee7c92bb0b456c838a38e7204a", "49aec538768a3bef6ac0bd1626b95132", "f3e5ca718eaa9fb895d2058bb33b0661", "f9346ea307b4804831ae38a85f7b99c1", "956ec68d27fd66efa188b347dcf20bd6"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.794 — One way record and one drawer per exit: no baked piece closes a way; door, cover, gate, frame are one object (root cause 2026-12-02)
kind: fix
priority: P1 (proposal). 17 of the 29 items in class B; about 540 doors in the map can be opened onto a wall that stays.
Analyst: doors (Fable), 2026-12-02. Notes and evidence: storage/rootcause-2026-12-02/findings/doors.md. Read on main 2ee3a12a3,
from data/world/edges.json.gz and data/world/side_pieces.bin. Nothing was run in Godot; nothing was baked.

## Problem

An exit of a room (a "way") is described by up to six records and drawn by up to seven drawers, and none of them owns it.

Records, each written on its own:
- `edges.json` `door` (EdgeWays.door(), DoorLook), `portal` (the Portal's look), `arch`, `doorway`, `doorway_prop`,
  `closure_a` / `closure_b` (MapPresentation.boundary(), doorless_wall());
- `side_pieces.bin` header `entrances[key]` (bake/side_compose.py plan_openings(), bake/side_frame.py header_look()), with
  `secret_faces`; a cross-frame way is re-keyed to a one-face key by bake/side_portals.py one_face(), so its row is not under
  the edge's key;
- `side_pieces.bin` header `held[key]` and `ring[key]`.

Drawers: the baked pieces (side_pieces.run(), side_kits.lay(), side_frames.lay(), city_ring), and in the game RoomDoors,
FaceCover, EntranceModels, PortalIcon, RoomArches, FenceDoors, the city builder.

The bugs this produces, each with the room that shows it:

1. **The bake closes a way with static pieces (D1).** bake/side_frame.py `whole_of()` / `runs_whole()`: a secret door in a kit
   wall whose leaf is one of WALL_LEAVES (slab, furniture, cloth, inlay, rockdoor) gets the wall laid WHOLE over it; on the land
   every secret whose leaf is not in DOOR_LEAVES gets its course whole (rocks, thicket, heap). Those pieces cannot move. The
   game's leaf (room_doors.gd hang_slab_leaf(), written for a 4-unit GAP that the slab fills) swings; the wall stays.
   - REQ-45, 4725 north: one course of 16 units, no doorway piece, leaf slab. "opening exit north leaves this broken wall".
   - MAPEDIT.1009, 200 south: 12 closing rocks over the whole side, across the cave's way. "totally covered".
   - Map-wide: 166 kit doors and 373 land doors of this kind.
2. **A secret's cover is a second static object, tied to "found", not to "open" (D2).** src/runtime/rooms/face_cover.gd:
   "It is static: it stays when the door opens ... and goes when the door is found and the room is built again."
   - REQ-62, 101110 north: the door is hidden only from 101109; its cover (`cover: "mannish"`) is the brick panel the user sees
     through the arch from 101110. "door opens, but the wall doesnt." 356 such rows.
3. **Records of one way disagree and the leaf falls between them (D4).**
   - REQ-02 / REQ-03, 3902 west | 3933 east: closure = fence; ring = stone; pieces = ruin_run; door = palisade_gate; portal =
     waymark, leaf stone. No gate from either room.
   - MAPEDIT.561, 117032 east: door = pair / stone / numenorean; portal = house model; row = field_gate / timber / posts.
   - MAPEDIT.1299, 11473 west: door = kit timber, hand portal look "none", a gem on the line: the user meets a wall.
   - REQ-54, 13235 west: door = field_gate; no entrance row and no piece under any key.
   - Map-wide: 708 door edges are also a Portal's way; 312 door edges have no entrance row; 83 have no piece on their side.
4. **The hand lever for a door changes an input; the look is derived after it (D3).** sides_hand `door_leaves` sets
   `leaf_said`; material and mesh then come from the wall's kit family.
   - MAPEDIT.1174, 5598 west: leaf_said "kit" arrived; kit cut_rock has no leaf, so material is "rock": "still a rockslab". The
     words say "massive metal door".
   - REQ-22, 10236 east: the reading `gap_in_hedge` is in the door record; the leaf is a mannish kit door, walled: true.
5. **A way's frame stands with no wall beside it (D5, the walls ticket's cause).** bake/side_checks.py `holder_stands()`:
   "any other reason names no other drawer: True". Holds "miniature" (534 sides), "gem" (31), "mouth" (269), "frame_left" (36)
   are never proven; only "model" and "twin" are.
   - MAPEDIT.1120 (97368 west) and MAPEDIT.1242 (3857 north): held "frame_left", `loose_arch: true`.
   - REQ-77 (13420 north), REQ-22 (10236 east): held "miniature"; a cave icon and a door leaf stand alone.
6. **A way's opening is not sized from the walk (D6, medium-low confidence).** MAPEDIT.1123 and REQ-50 are one edge
   (3505:east | 17765:west, way `cleft`): a 2.2-unit window (0.14 of a cell) in a rock course, between two hand-placed rooms of
   different sizes.

## Why it was possible

- **No owner.** No module's job is "this exit, as the player meets it". EdgeWays decides words and kinds in GDScript; the side
  pass decides pieces in Python from its own reading of the same edge; the game hangs leaves from a third reading.
- **The bake bakes game state.** "Secret and not yet found" and "closed" are states of play. whole_of() turns them into
  geometry that has no state.
- **No invariant ties a door's open state to free space.** Nothing asserts "an open door leaves its window empty". The tests
  check each drawer by itself (door_leaf_dispatch_smoke, face_cover_smoke, doorways_smoke, edge_ways_smoke, entrances_smoke).
- **A hold is a word, not a hand-over.** `held` records why the land pass laid nothing; nobody checks that the named drawer
  drew the side.
- **Keys carry meaning.** A cross-frame way becomes "A:dir|" and loses its other face (cities-cross-frame-neighbours.md), so a
  join by the edge's key silently finds nothing.
- **Hand levers sit upstream of rules.** A hand line is one more input to rules that may ignore or re-derive it, and nothing
  reports "this hand line changed nothing".

## Why it was hard to fix

- **Each fix patched one drawer.** FIX.434 added FaceCover for one-face secrets; FIX.512 made kit secrets with a door leaf hang
  in a doorway but kept WALL_LEAVES whole; FIX.597 kept entrance rows for mouth sides; FIX.632 fixed leafless doors under
  models; FIX.531 moved entrance pieces. Each left the other records as they were. FIX.512's own record says: "NOT LANDABLE
  ALONE. The bake lays a secret's kit wall whole, with no doorway ... because the leaf used to be a slab flush with it." It
  is still open at stage shots, FIX.597 and FIX.568 too.
- **A fix on one side of the bake/game line is cancelled on the other.** MAPEDIT.1242 round 1: a side-pass rule changed
  nothing because Fornost's sides are drawn by the city builder, and was reverted.
- **Checks passed on the wrong thing.** MAPEDIT.1120 was closed on a picture where the arch was not seen; MAPEDIT.1299 passed
  on "one cabin icon" while its west way was a wall; MAPEDIT.1278's hand line laid 37 closing pieces and the user still sees an
  exit, because the water joins across the side. A ticket was judged on the line it named.
- **Map edits were linked to a class ticket and left.** 1120 -> FIX.597, 1123 -> FIX.568, 1291 -> FEAT.272. The class tickets
  never closed, and the 12-01 triage sweep then staged the map edits as landed (partial-fable-notes-stopped.md).
- **The hand lever cannot express the ask.** 1174 asked for "a normal door"; the only lever was `door_leaves kit`, which on a
  rock wall is the rock slab by rule.
- **The history is not readable per item.** main's history is fresh since 2026-12-01; `git log --grep` finds none of the item
  ids. The account above is from the task records.

## Solution

One change of ownership, in six steps. Each step lands alone; steps 1-3 remove the user's "door opens, wall stays".

1. **The Way record (bake, one writer).** New `bake/ways.py`, run after the edge table and before any side drawer. For every
   edge with an exit it writes one row to `data/world/ways.json.gz`, keyed by the edge's full key (both faces, also across
   frames; a cross-frame way keeps both rooms and names both frames):
   `{key, faces: {a, b}, window: [centre, width, height] per frame, kind (open, door, gate, arch, mouth, portal, ford, cleft),
   leaf, material, frame, states: {open, closed, unknown_a, unknown_b}, cover_a, cover_b, drawer, wall_a, wall_b, by: {...}}`.
   It folds in edge.door, edge.portal, edge.arch, edge.doorway, edge.doorway_prop and the entrance row, by stated precedence:
   hand line > the room's words (the reading, e.g. `gap_in_hedge`, "massive metal door") > door name > kit rule. Every field
   keeps its `by`. Where two sources disagree it records the loser too, so a census can list them.
2. **No closing piece in a way's window (bake).** Delete `whole_of()`, `runs_whole()`, WALL_LEAVES and DOOR_LEAVES from
   bake/side_frame.py and their uses (side_kits.way_through(), side_compose.py state "secret" at plan_openings(),
   side_bodies). Every drawer of pieces (side_pieces.lay_side(), side_kits.lay(), side_frames.lay(), city_ring, side_houses,
   side_miniature) takes the way's window from ways.json and lays nothing with the closes bit inside it. What fills the window
   is step 3's object.
3. **One runtime drawer with states (game).** New `src/runtime/rooms/way_object.gd` (WayObject), built from the Way row, the
   only thing that puts a leaf, a cover, a gate, a frame or a mouth in a window. States:
   - `unknown` (Discovery mode on and not found): the cover fills the window from the hidden face (today's FaceCover.stand(),
     secret_wall() pieces, and the wall or course piece the bake used to lay whole);
   - `closed`: the leaf fills it;
   - `open`: nothing with a mesh or a collider is inside the window, from either face.
   Opening a door from either room sets the way found for both faces (DiscoveryPolicy) and removes the cover at once, with no
   room rebuild. Delete the leaf and cover paths of FaceCover.hang(), hang_or_wall(), secret_wall(), RoomDoors
   hang_slab_leaf()'s gap logic, the leaf parts of EntranceModels and FenceDoors; they become looks WayObject picks from.
   PortalIcon and EntranceModels keep the model; the way's leaf on a model is the model's own door or WayObject's, named in
   the row's `drawer`, never both and never neither.
4. **The window comes from the walk.** The window's centre is the middle of the stretch the two rooms share (after hand
   layout and sizes), its width at least the walked corridor's (the same number side_pieces.corridor_of() clears). A `cleft`,
   `ford` or `gap` narrower than the corridor is a bake failure. This is the fix for 3505 | 17765.
5. **Hand way lines state the result.** `tools/side_kinds.py --add-line` gains a `way` line: `{room, dir, leaf, material,
   frame, state, evidence}`, applied last in step 1. The bake writes `ways_hand_report.json`: for every hand way line, the
   fields it changed in the final row. A line that changes nothing fails the bake. `door_leaves` lines are migrated and the
   old lever deleted.
6. **Jambs meet a wall (with the walls ticket).** A way whose `frame` is an arch, a doorway or a kit gate may be drawn only
   where `wall_a` or `wall_b` names a laid course on both sides of the window; else the row's frame is `none` (an open way)
   or the side fails the walls ticket's contract. `loose_arch` is deleted.

**Belongs to the walls ticket, not built here:** which drawer lays each closed stretch (the one-course contract,
fable-decision-one-course-per-stretch.md); proving every hold ("a hold is a hand-over": holder_stands() for miniature, gem,
mouth, frame_left); a side's uncovered remainder (cities-uncovered-side-remainders.md); the map neighbour across a frame
border (cities-cross-frame-neighbours.md). This ticket needs from it one thing: `wall_a` / `wall_b` per side, and it gives
back one thing: the windows to subtract. REQ-84, REQ-85, REQ-80, REQ-00 and the wall parts of REQ-77, REQ-22, REQ-14,
REQ-03 ("a city wall, not a fence"), MAPEDIT.1120 and MAPEDIT.1242 are fixed there.

**Belongs to the water analyst:** the water bake reads the Way record: no exit between two water rooms means no joined sheet
(MAPEDIT.1278).

Size: L. Step 1 M (Python, data only, no look changes; ships with the census). Step 2 M (one bake). Step 3 L (game code,
the main risk). Steps 4-6 S each. Two bakes in all (after 2, after 4-6). Steps 1-3 are one worker each, in order.

## Contract tests

All on made-up rooms or on rules any map satisfies; none holds today's counts.

1. `tests/test_ways_one_record.py`: every edge with an exit has exactly one Way row; every row names exactly one `drawer`;
   no key in `entrances`, `door`, `portal` is read by any file outside bake/ways.py (a forbid-the-old-way check over the tree).
2. `tests/test_way_window_clear.py`: for every Way row, no piece of side_pieces.bin with the closes bit lies inside its window
   (both frames of a cross-frame way). Ratchet 0 from the day step 2 lands; today it would list 4725 north and 200 south.
3. `tests/way_open_smoke.gd`: made-up pairs (a kit wall with a slab secret, a one-face secret, a land secret under rocks, a
   gate on a Portal's way, a door under a model): after `set_door_open(true)` a box cast through the window from each room
   hits nothing, and no MeshInstance3D's bounds cross it. After closing, the leaf fills it. With Discovery on and not found,
   the cover fills it from the hidden face only.
4. `tests/test_way_hand_lines.py`: every hand way line changes at least one field of its final row (built with and without
   the line, offline).
5. `tests/test_way_width.py`: no window narrower than the corridor; every window lies inside the stretch its rooms share.
6. With the walls ticket: no Way row with a frame whose jambs meet no course.

## Verification on the user's rooms

After the bake of step 2-3, one off-screen picture per room from the room named, then the door opened and a second picture
(pictures one at a time, never in parallel). The whole room is judged, not the line.

| room | look for |
|---|---|
| 4725 Fallen Inn, north | shut: the wall reads whole; opened: a clear 4-unit way into 4730, no ruin run across it |
| 101110 A Hidden Tunnel, north | from 101110 a metal door in the rock arch; opened: 101109 seen, no brick panel |
| 5598 Tunnel, west | a metal door in a frame, not a rock slab (hand way line: leaf plank or iron, material iron) |
| 200 Worn Trail, south | the boulders stay (the user: "Keep the slab"); the cave's mouth stands north of them at the contact line (the user's move: a hand line, with this ticket's window) |
| 3902 / 3933 Fornost, west / east | one palisade gate seen from both rooms; the wall kind beside it is the walls ticket's |
| 13235 Private Corral, west | a gate, as east |
| 117032 Ancient Broken Road, east | one building front at the east side with one door |
| 11473 / 11794 Swanfleet cabin | the cabin's door reachable from 11473 west; no wall across the way |
| 3505 / 17765 the cleft | a walkable gap between the rocks from both rooms |
| 13189 End of Animal Track, down | the ruin with a dark opening and its foliage door over the way down (with the up-down ticket) |
| 8438 Dark Dry Cave, south | a mouth with daylight, no rock behind the gap |
| 106793, 11595 | the secret's entrance shown once found or with Discovery off; shut it reads as trunk / rock |

## Covers

| item | room | what | cause |
|---|---|---|---|
| REQ-55 | 86 | the entrance dark panel is rounded while the opening above is a slab (the panel shape; its height is FIX.792) | added 2026-12-02 |
| REQ-45 | 4725 | open door, wall stays | D1 |
| MAPEDIT.1009 | 200 | boulders cover the cave's way | D1 (+ the user's move north) |
| REQ-27 | 106793 | entrance north missing, a secret trunk | D1 |
| MAPEDIT.1314 | 11595 | north lacks a cave entrance (secret crack) | D1, D4 |
| REQ-62 | 101110 | door opens, cover stays | D2 |
| MAPEDIT.1174 | 5598 | hand "door" still a rock slab | D3 |
| REQ-22 | 10236 | a lone door in a field | D3 (leaf), walls (the hedge) |
| REQ-02 | 3902 | the gate is missing | D4 |
| REQ-03 | 3933 | the gate is missing | D4; "city wall, not a fence": walls |
| REQ-54 | 13235 | west is a wall, the map has a gate | D4 |
| MAPEDIT.561 | 117032 | building entrance, three records | D4 |
| MAPEDIT.1299 | 11794 / 11473 | the house has no exit west | D4 (the place "in the middle": models) |
| MAPEDIT.1291, REQ-79 | 13189 | the ruin over the way down lacks a door | D4 (with up-down) |
| REQ-86 | 8438 | no opening south from inside | D4 (cross-frame way; the neighbour: walls) |
| MAPEDIT.1123, REQ-50 | 3505, 17765 | rocks block the cleft | D6 |
| MAPEDIT.1120 | 97368 | archway with no walls | step 6; the wall: walls |
| MAPEDIT.1242 | 3857 | arch north with no walls | step 6; the wall: walls |
| REQ-77 | 13420 | no walls beside the cave entrance | step 6; the wall: walls |
| 790399e5cc1651055158061546597860 | 3306 | Storage Tunnel: "The doors are well very plain and do not fit the opening" (picture keep/finds/request-pictures/790399e5cc1651055158061546597860.webp) | D1 doors fit their opening (bake: the dungeon door kit) |
| b2c3627c9e6d80fa79032e129c7b2f78 | 16292 | A Rocky Path: "Moria east gate is broken again. It does not touch the wall behind it" (picture keep/finds/request-pictures/b2c3627c9e6d80fa79032e129c7b2f78.webp) | D1 gate meets its wall |
| 93ae0373b8fafaa83a74bc5d49c12f70 | 15279 | Mountain Trail: "door to the east? Missing completely" (picture keep/finds/request-pictures/93ae0373b8fafaa83a74bc5d49c12f70.webp) | D1 a way the map has is drawn |

Open backlog map edits of the same kind (titles read, rooms not traced; the coordinator checks each against the census of
step 1 before assigning): MAPEDIT.1127 (13752, white rocks block the exit west), 1126 (101283, rocks block the way to the
tent), 1132 (108901, boulder does not look like an exit), 1063 (107778, missing door, blocked exit), 831 (12549, a block in
front of the door), 1210 (109510, door does not cover the opening), 732 (5096, a normal door drawn secret), 600 (3773, secret
from both sides, no door), 516 (17847, exit west missing, there is a door), 1231 (16026, entrance does not touch the wall),
1244 (17235, door stands 1 m in front of the house), 1241 (113001, entrance high up the wall), 539 (12640, south lacks an
entrance), 1010 (8437, north must be a cave entrance: the outside of REQ-86), 452 (16290, east has an exit and looks
impassable), 712 (3777, plain archway without wall), 180 (39, a wall with an archway), 1252 (110040, door north has no wall
round it), 1247 (6169, wall with an opening and no door), 1250 (117079, east broken, no wall).
"No exit, nothing drawn" map edits go to the walls ticket: MAPEDIT.111, 210, 349, 261, 403, 406, 407, 410, 457, 470, 529,
591, 1104, 1138.

## Not this class

- REQ-84 (112685), REQ-85 (112717), REQ-80 (13143), REQ-00 (116659): sides with no exit, held "miniature" or "gem", nothing
  laid. No way is involved: the walls ticket (unproven holds, uncovered remainders).
- REQ-14 (12076): the trunk icon's place and facing: models; its bare sides: walls.
- MAPEDIT.1187 (5718): no exit west; the user wants a building with a tower on the hill: models and terrain. The hill LH.67
  was added and the user still sees "the same rock".
- MAPEDIT.1278 (14640): the side was closed as asked (37 pieces); the lake's water joins the tributary across it: water.
- REQ-60 (112138): the map's east exit is UNMAPPED: a new request for an instance entrance.
- MAPEDIT.642 (117954): the cavern's sides are closed rock in today's data; "north fully accessible" (11-14) is not
  reproducible from data. Needs one fresh picture; the way is a slope portal: up-down.

## One key for a way's state (FIX.800 7b, 2026-12-02)

DoorState keys the session's door state by MUME's bare room id (`12345`, else `map:<id>`: DoorState.key_of()), while the
player's knowledge ("found") keys rooms by RoomKey.of(PROFILE) (`mume:<id>`, else `local:<id>`): two spellings of one room,
so anything joining "open" and "found" must convert. FIX.800 step 7b measured this and moved the fix here, because a call
swap would change every comparison against MUME's id. When the way record takes over a way's state, use one key scheme
for it (RoomKey.memory: `mume:<id>` where MUME gives one) and convert MUME's package id once, at the session boundary.
Registry row `door.state_key` (docs/contracts/facts.json) lists it as open until then. The state is session-only (not
saved), so no stored data moves.
## The user's words on the goal (2026-12-02)

"The cover of the secret should go away as soon as its discovered." So the test of FIX.794 is what the player sees: a secret
way is drawn as the wall (its cover) until the character has discovered it; from the moment it is discovered, the cover is
gone and the way shows (a door where MUME has one, its leaf swung by open or shut). "Discovered" is the player's knowledge
(`found`), keyed the same way as the way's state (section "One key for a way's state").

## Next slice (2026-12-16): the leaf in its doorway, one state from both rooms

From the ticket analysis (<storage>/ticket-analysis-1216/clusters.md class B, 16 reports since 12-08): (a) a leaf's hinge, width and
height come from the opening and its plane lies in the opening's depth (request f9346ea3, MAPEDIT.1244, FIX.1020, FIX.1095); (b) the
door seen from both rooms is one state and does not appear or vanish with the viewer's room (MAPEDIT.1412, 1413); (c) a census measures
leaf-in-opening on every leaf way and reports offsets over 0.1. The swing (b of the analysis) is on fix/794-open-leaf-1216.

Landed 2026-12-19 (agy-ea3b, `a73bade952` in `nobake1219h`, branch `fix/794-one-door-state-1219`): parts (b) and (c) — synced
`HouseDoor.adopt()` to `DoorState` across both rooms, wired generic smial `MapRoof.adopt_door()`, `PortalIcon.add_smial_parts()` leaf
tagging, and `LocalSpaceRoot.stand_model()` fallback adopt, made `DoorState.read_room_info()` transitions atomic, and added
`tools/door_fit.py` `leaf_in_opening()` / `leaf_offsets(limit=0.1)` census (0 offsets > 0.1 across all 1,877 shipped leaf ways).
Remaining on FIX.794: steps 4-6 (window from walk, hand way lines, jambs meet wall) and visual check of 2426/2428.

## Handoff / resume

Updated: 2026-12-02 (coordinator)
Commit: none (filed from the root-cause run; analyst notes storage/rootcause-2026-12-02/findings/doors.md)
Implemented: nothing yet; this record is the analyst's ticket as written.
Validation: none yet
Next action: the coordinator assigns a session; the Covers map edits point here.
Blockers / unverified: the analyst marked which backlog additions were found by title only; check them before closing any.
Sweep 2 (2026-12-02, one-writer sweep, storage/one-writer-1202/SWEEP2.md): S1 (a doorway's height and width: nine numbers in six files, none read from data/folk_sizes.json; the opening size belongs in the way record, registry row door.size) and S5 (fence, palisade and low wall height: the bake's course against RoomDoors.FENCE_HEIGHT 1.3 beside a gate; MAPEDIT.901 raised one writer, registry row course.height; the town fence_run() part goes with FIX.793) end here.

Slice 1 (Cities, 2026-12-02, fix/doors-sides-794 @ 66f6a49db, package w5): step 1, the "sides" section of
data/world/ways.json.gz. Owner src/shared/rooms/way_sides.gd:rows, written only by bake/steps/bake_ways.gd (--edges), read through
WayRecords.sides(). Census (bake_ways alone on the S2b trial's edge table): 41042 rows in 23.7 s. By kind: door 1500, open 34561,
ford 3096, portal 1302, arch 524, cleft 34, mouth 19, gate 6. 1701 covered faces on 1113 secret ways, 736 of them covered by the
door's own leaf (growth or rock out of doors). Entrance models draw 327. Sources disagree on 1060 rows: portal frame over a kit gate
808, the portal's leaf vs the door's 574, arch 192, roots 84. Row spec agreed with Caves: <storage>/cities-icons/fix794-sides-row.md.
Slice 2 (Cities, 2026-12-02, fix/doors-size-s1): sweep S1, a door's window is its folk's least door (data/folk_sizes.json,
registry row door.size). Sweep S5 (one fence height, data/course_heights.json) went on its own branch, fix/fence-height-s5.
Next for Cities: FIX.793 S3 + step 2's bake half (S4a), in one package with Caves' WayObject.

## Requests of 2026-12-01 held here (verbatim; filed 2026-12-02)

The user's own requests from their install, analysed in the root-cause run and taken off the requests Worker once held by this
ticket (the user, 2026-12-02: "If the tickets have either mapedit OR fix ticket filed, then they may be removed"). The picture of
each is kept at <keep>/finds/request-pictures/<request id>.webp.

- REQ-02, request 7153c78f4def6548bae84f539b35b1e4, 2026-12-01 20:33, room Gate in the Palisade (3902): "west, the gate is missing. Fable to review"; picture <keep>/finds/request-pictures/7153c78f4def6548bae84f539b35b1e4.webp.
- REQ-03, request 48f4c0bdf73b4f7c0c43a2751879211e, 2026-12-01 20:33, room West of the Wooden Gate (3933): "and east, the gate is missing. I am also quite sure, there should be a city wall, not a fence."; picture <keep>/finds/request-pictures/48f4c0bdf73b4f7c0c43a2751879211e.webp.
- REQ-27, request 0be411b0ad3b098bb5a777b0940ea8a7, 2026-12-01 21:18, room Abundant Undergrowth (106793): "Entrance to the north is totally missing. Door suggests its some trunk"; picture <keep>/finds/request-pictures/0be411b0ad3b098bb5a777b0940ea8a7.webp.
- REQ-45, request 2423da008013b520866ff3779418e0a6, 2026-12-01 21:38, room Fallen Inn (4725): "opening exit north leaves this broken wall still coverin open exit"; picture <keep>/finds/request-pictures/2423da008013b520866ff3779418e0a6.webp.
- REQ-50, request 5cf51dfb998c842f921a17b0a095bd5a, 2026-12-01 21:47, room Cleft in the Weather Hills (17765): "Rocks are still blockin west. How comes? FABLE THIS ISSUE"; picture <keep>/finds/request-pictures/5cf51dfb998c842f921a17b0a095bd5a.webp.
- REQ-54, request 1a0c1b056688ac130ce53b31667374a7, 2026-12-01 21:52, room Private Corral (13235): "west is a WALL. FABLE IT"; picture <keep>/finds/request-pictures/1a0c1b056688ac130ce53b31667374a7.webp.
- REQ-55, request bea571ecb6baa3e0406156d2c7e6b51c, 2026-12-01 21:54, room Marble Staircase (86): "The entrance doorway is flying above the ground, like half a meter. and the entrance dark slab is rounded, while above it is a slab."; picture <keep>/finds/request-pictures/bea571ecb6baa3e0406156d2c7e6b51c.webp. New to this ticket: the entrance dark panel is rounded while the opening above is a slab (the panel shape; its height is FIX.792).
- REQ-62, request 07f4b7ee7c92bb0b456c838a38e7204a, 2026-12-01 22:11, room A Hidden Tunnel (101110): "Exit norht is half covered with walls. door opens, but the wall doesnt."; picture <keep>/finds/request-pictures/07f4b7ee7c92bb0b456c838a38e7204a.webp.
- REQ-79, request 49aec538768a3bef6ac0bd1626b95132, 2026-12-01 22:42, room End of Animal Track (13189): "This entrance lacks a door"; picture <keep>/finds/request-pictures/49aec538768a3bef6ac0bd1626b95132.webp.
- REQ-86, request f3e5ca718eaa9fb895d2058bb33b0661, 2026-12-01 23:38, room Dark Dry Cave (8438): "The cave has no opening to the south. there is a clean exit without a doorleaf or so, but nothing"; picture <keep>/finds/request-pictures/f3e5ca718eaa9fb895d2058bb33b0661.webp.

## Covers (2026-12-02)

Open P1 fixes that are cases of this ticket (each carries `covered_by: "FIX.794"`); its proof checks each one's acceptance:

- FIX.512: Doors and exits: census of every way, every class fixed at its source

## The way's pieces fade with their side (2026-12-05, camera_keep_out_smoke)

Since this ticket's WayObject hung leaves, covers and frames under `view/Ways/Way_*`, nothing made them fade with their
side: a closed door, a secret's rock cover or a gate tower stayed solid between the camera and the figure while the wall
beside it went see-through (camera_keep_out_smoke red at 15257, 7645, 8227). fix/main-reds-camera-keep-out (f561137e1)
hands every drawn piece to `Chamber.fade_with_side()` again, as before this ticket. Open point, not seen in a picture: a
piece with no material of its own (a model leaf drawn with its glb's materials) is now hidden while its wall is faded,
the way a side's tree band is; before this ticket such a piece in the wall group stayed solid. A look at a glb door leaf
beside a faded wall decides whether it should fade instead.

## Current work 2026-12-15

The way object merged in `518e82dced` and the fade change followed in `ef87158505`. Check the remaining model door leaf beside a faded wall and the linked room cases.

## Requests of 2026-12-16 held here (verbatim)

The user, install 86c4c606, room Kizdin Crafts:

| Request | Words | Picture |
| --- | --- | --- |
| f9346ea307b4804831ae38a85f7b99c1 | "the doors are not in the doorway, but standing a bit outside of it" | <keep>/finds/request-pictures/f9346ea307b4804831ae38a85f7b99c1.webp (a pale arched leaf stands on the floor in front of a dark carved doorway, not in it) |
| 956ec68d27fd66efa188b347dcf20bd6 | "After double clicking on the highlighted door, it disappeared" | <keep>/finds/request-pictures/956ec68d27fd66efa188b347dcf20bd6.webp (the same doorway after opening: the frame stands empty, no leaf swung open) |

Both are this ticket's class: one object for door, leaf and frame, the leaf hung in its frame and swung by its state.

### 2026-12-16: an opened leaf swings, never vanishes (branch fix/794-open-leaf-1216)

Cause of request 956ec68d: WayObject.filling() returned NOTHING for an open way, so draw_state() took the leaf away. The looks
(WayLooks, WayLid.hang_kit_leaf/hang_own_leaf) already hang every leaf as a Door to swing, but nothing swung them: WayLid.door_leaves()
never finds a WayObject's leaf, and WayObject removed it first. Now filling() keeps LEAF when open (a secret's cover only while shut);
WayObject.swing() turns its hung leaves with WayLid.swing_leaves() (the one swing, taken out of set_door_open()), at once on a fresh
build and over Door.SWING_SECONDS on a change, and switches the leaf's collider off while open. The leaf pieces WayObject builds itself
(a leaf's file, gate, bars, board) are hung as Doors on their pivot edge too; a leaf with no hung piece is hidden while open. They swing
into the hinge face's room as every Door does (WayLid's convention; ADR 0079 "outward" for building doors is the house model's own leaves).
Tests: door_leaf_kits_smoke, door_state_smoke and doors_smoke read the swung leaf (WayFixture.swung_open()) where they read an empty window.
doors_smoke's two panel checks (check_wording, the [url] wrap) are red on main as well, not from this branch.

Request f9346ea3 (the leaf stands in front of the doorway) is not done: the kit looks hang the leaf at the room face of the opening's
depth (hang_kit_leaf: hinge at -opening.depth/2 from the window's `at`), and Kizdin 1 N's row has window depth 0.6 but opening depth 1.4;
which of the two the gate frame stands on is still to measure.

### 2026-12-17: the leaf stands in its doorway's throat, not in front of it (branch fix/794-leaf-in-doorway-1217)

Cause of request f9346ea3 (Kizdin Crafts 1 north, "the doors are not in the doorway, but standing a bit outside of it"): every leaf
hangs at ±depth/2 of its opening (WayLid.hang_kit_leaf/hang_own_leaf, WayLooks.build_box_doorway, DoorArch, PortalIcon), and
`tools/doorway_openings.py` measured that depth as the doorway piece's whole bounds. The dwarven gate is 1.4 deep, but its jambs hold the
1.5 clear width only over 0.9 of it; the outer 0.25 of each face is a carved splay 2.1-2.6 wide, and the leaf stood there.
Now the one measurer takes `depth` as the throat: rays cast across the opening's lower half at each depth slice, the slices no wider
than the width (+0.1), symmetric about the side line the piece is laid on, to the nearer end. Changed: dwarven gate 1.4 -> 0.9, dwarven
defiled 2.1 -> 0.8, dwarven ruined 2.69 -> 0.8, elven 1.4 -> 1.2, elven ruined 1.15 -> 0.75, cave and dungeon gate 1.4 -> 1.1, cave rock
gate 2.45 -> 1.85, Mannish ruin doorway 1.4 -> 0.8, Numenorean 1.4 -> 1.1, Mannish and timber 1.4 -> 1.3, rough 0.68 -> 0.62.
The troll doorway's model lies wholly behind its side line (z -2.76..0, its brief says 1.4 deep), so no leaf can be seated in it: it keeps
its whole depth and is filed as FIX.1218 (tests/test_door_fit.py UNSEATED, may only shrink).
Rule test: tests/test_door_fit.py Table.test_a_leaf_at_the_opening_face_stands_between_its_jambs (every doorway piece, both faces).
NEEDS BAKE: the way rows' leaf.opening is copied from the table by the edge step (KitFace.doorway()). Left of this ticket's next slice:
(b) one door state from both rooms (MAPEDIT.1412, 1413), (c) the leaf-in-opening census on every leaf way; MAPEDIT.1244 (a house model's
own door) and FIX.1020 (a leaf into the lid) are other causes.

## Validation

Named checks: a new test: test_one_drawer_per_way.py (to be written by the fix: no baked piece closes a way that has a door; one record per exit).

## Capture

Capture rooms: 4725, 116335
Look from the north at the way that opens in the wall.

## Reconciled 2026-12-18 (Stabilize)

Unchanged status (open), noted. Landed and baked (release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53)): an opened leaf swings, never vanishes (fix/794-open-leaf-1216),
and the leaf stands in its doorway's throat (cf32fe976b, fix/794-leaf-in-doorway-1217): requests 956ec68d and f9346ea3 of Kizdin
Crafts are addressed and owe a picture of Kizdin Crafts 1 north, shut and open. Open in this record: (b) one door state from both
rooms (MAPEDIT.1412, 1413), (c) the leaf-in-opening census; the troll doorway is FIX.1218.

## 2026-12-21 exit audit

The 19 December landing above supersedes the older reconciliation. Keep the two-room state and leaf census. Next check step 4 in bake/side_pieces/side_pieces.py. entrance_gap reads the entrance centre and width. Compare the resulting opening with the shared walk in both directions, including offset, narrow and asymmetric sides. Require the passage to clear the walk and reject impossible fits. Step 5 still needs authored way lines and migration of door_leaves. Step 6 still uses loose_arch and needs the actual flanking walls. Coordinate wall ends with House Kit. Check 2426 and 2428 shut and open, including a faded wall. DeepSeek audit in <storage>/topics/FIX.794-1221.txt.

Read-only check of main f2aef37242 data/world/edges.json.gz, sides.rows. All 37 cleft rows have minimum face widths below the nominal 2.6 corridor (28 at 2.2, eight at 2.0 and one at 1.45). The ford is 3.0. The reported 3505 east to 17765 west has two 2.2 windows. bake/edges/way_sides.py defaults clefts to 2.2. side_pieces.exit_way takes min(width, CLEAR_WAY), so clearance can shrink to the opening it is meant to check. Compare actual room scales and fitted kit openings before widening anything. face_of uses geometry.door_local and hand_along. Compare these with the walk crossing and shared span in side_records/geometry.py, preserving hand layout. Do not treat all 37 as proven collisions.

## 2026-12-21 win2200 follow-up

Natural opening branch fix/walk-openings-794 merged win2200 as 745aa6eb06. The edge writer checks the shared stretch and corridor, skips undersized optional gates and rejects a required narrow opening. Side clearance and plain cave shell measurements also enforce the limit. The current map had 28 default narrow clefts, nine clefts with narrow gate models and two additional gaps with narrow models. House Kit door state preserved. 162 focused tests passed on the merge. Await the release bake before counting final openings. Steps 5 and 6 remain, including five door_leaves entries and wall support under ADR 0427.

## Map-edit package 2026-12-21

For the verifier of this ticket:
- 12549 west (MAPEDIT.831): no block stands before the door. The user, 2026-11-15: "wtf is this block in from of the door?"
- 109510 north (MAPEDIT.1210): the door covers the whole opening. The user, 2026-11-25: "the door north hier does not cover the whole opening or tunnel"
- 3777 north (MAPEDIT.712): still open in the data. The edge 3776:south|3777:north is `cavekit/gate` with a natural face. Read: `owner_first()`, `family_of()` and `way_piece()` in `bake/edges/kit_face.py` take the owner's face, and the cave owns this side. Wanted: the built hall's face and doorway take the hall's kit, and the cave's face stays rock. FIX.1241 lists the room too.
- 108901 north (MAPEDIT.1132): the boulder door's roll and look are FIX.1351.

Capture lines: `tunnel-slit:12549:eyes:270`, `grotto-door:109510:side:north`, `hall-north:3777:eyes:0`

## Request link 2026-12-22

the ticket's own covered reports; the intake held each request for this ticket, words and room checked (requests 790399e5cc1651055158061546597860, b2c3627c9e6d80fa79032e129c7b2f78, 93ae0373b8fafaa83a74bc5d49c12f70, 7153c78f4def6548bae84f539b35b1e4, 48f4c0bdf73b4f7c0c43a2751879211e, 0be411b0ad3b098bb5a777b0940ea8a7, 2423da008013b520866ff3779418e0a6, 5cf51dfb998c842f921a17b0a095bd5a, 1a0c1b056688ac130ce53b31667374a7, bea571ecb6baa3e0406156d2c7e6b51c, 07f4b7ee7c92bb0b456c838a38e7204a, 49aec538768a3bef6ac0bd1626b95132, f3e5ca718eaa9fb895d2058bb33b0661, f9346ea307b4804831ae38a85f7b99c1, 956ec68d27fd66efa188b347dcf20bd6)

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: d85ed13fc05e and later; check: door smokes why: record 2026-12-21 "Steps 5 and 6 remain, including five door_leaves entries and wall support"; its package note says 3777 north (MAPEDIT.712) "still open in the data". Request also stores a camera. not checked: each of the 15 linked requests.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
