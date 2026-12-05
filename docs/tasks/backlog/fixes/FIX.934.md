---
id: "FIX.934"
kind: "fix"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-05
Commit: wide10/doorfit-r2
Implemented: nothing yet (the record).
Validation: none.
Next action: write the measuring tool and its table (models a seat names: way-in models, house models, icons, gems).
Blockers / unverified: which model file a "model:world" seat names is not on the row (face_walls() names the space, or "world").
