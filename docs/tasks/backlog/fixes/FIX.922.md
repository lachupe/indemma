---
id: "FIX.922"
kind: "fix"
status: "open"
priority: "P0"
area: "geometry/presentation"
renamed_from: []
owner: "wide9/cities-doorfit"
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

Fact and owner: new `way.side_opening`, owner src/shared/rooms/way_opening.gd:of (the measured table data/doorway_openings.json,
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

## Handoff / resume

Updated: 2026-12-05
Commit: wide9/cities-doorfit
Implemented: slices 1 and 2 (see Decisions).
Validation: see the branch report (Python tests; Godot smokes after the 12-05 bake landed).
Next action: land with the next bake; measure the ratchet on it; MAPEDIT.1358 picture on the whole room.
Blockers / unverified: the Godot smokes and the drawn leaf in the room are not run yet.
