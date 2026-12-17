---
id: "PERF.146"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.146 — A model swap re-bakes the world: bake steps key on the whole imported_pieces.json, not on what they read
## Goal and scope

Request: the user, 2026-12-17, about package bake1217w (FIX.562, one `"white_tower"` added to the small elven tower's
`entrance.looks` in data/props/imported_pieces.json, 86 min from start to landing): "Fix this. This is terrible and absolutely
stupid. We do know where the model is used, we do know what changes. There is no reason to do a complete bake."
Outcome: a change to one piece's record in data/props/imported_pieces.json wakes only the bake steps that read the changed part
of that record, and inside a woken step only the rooms or pieces that use that model are made again; the rest replays from the
piece store. Root fix in the read tracking, one owner, not a per-step exception list.
Depends on: none.
Constraints: ADR 0324 (runner reads), ADR 0355 (release step records); bake/shared/reads.py stays the one record of what a
computation read; no comments in code; tests guard rules, not map state.

Fact and owner: the piece catalogue data/props/imported_pieces.json (`tools/facts.py who data/props/imported_pieces.json`).

## Acceptance

- A change to one piece's `entrance.looks` (the FIX.562 change) wakes no step that does not read entrance looks: bake/needs.py
  and the release runner name only the steps that read that field, and steps 5, 7 and 8f are not among them unless they really
  read it (show which reader does if one does).
- A change to one piece's size or `gem` block wakes only the steps that read sizes or gem blocks, and inside them only the rooms
  that place that piece.
- A step that reads a field the view does not record cannot replay stale: reading a piece record outside the tracked loader is
  a recorded whole-file read (as today), never silently missed.
- Timing: the FIX.562 change replayed on the current world bakes in minutes, not 69 min (measured once, at the end).

## Validation

Fast: a Python test that records a step reading one piece's one field through the catalogue loader, changes another piece or
another field, and shows the step's record still holds; changing the read field moves it.
Deep: bake/needs.py on a tree with the FIX.562 change against the world before it lists only the readers of entrance looks;
one timed release replay at the end.

## Decisions and evidence

Evidence (storage/packages/bake1217w/land.log): runs woke "its data changed: data/props/imported_pieces.json" in 3l, 3, 3r,
6e, 8g, 8f, 8t; step 5 woke "its sources changed" because bake/bake_inputs.py INPUTS lists the whole file for its `gem` blocks
(line 64). Costs: 5 1528 s, 8f 927 s, 7 361 s, 8t 253 s, 6w 123 s, 8 124 s, 7s 119 s; whole bake 4135 s.
Today a step's record holds a sum of the whole file (step_folders._sources(), code_ran tables, reads "f" rows). The found
layer already records a view of a file ("v" reads, reads.viewed(), call_cache.file_sha(viewed=True)): proposed (Orga) to give
the piece catalogue the same kind of view, one loader that records which pieces and which fields a computation read and sums
only those, used by every reader (model_pool, building_size, gem_layout, socket_bed, curtain_walls, entrance_fronts,
door_models, side_takers, overlay_check, ways_census) and by bake_inputs for step 5.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none yet
Implemented: nothing
Validation: none
Next action: implement the catalogue view and its test
Blockers / unverified: whether steps 5 and 8f replay per room once their sum holds per piece
