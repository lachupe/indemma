---
id: "FIX.748"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "House kit"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "main"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24); not started"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "main", "started": "2026-12-24T21:55:00Z"}
track: "House kit track"
---

# FIX.748 — 102813 Inside a Towering Keep: the column is a stretched sandstone block, the words say a grey stone column, hexagonal, widening to the ceiling
## Goal and scope

102813 Inside a Towering Keep: the words say "A grey stone column with hexagonal base widening toward the ceiling
is standing in the middle of this large room ... A stone bench runs around the column". The picture
(storage/tmp/shots-s1130j/sheets/r102813.png, eyes 180) shows a square column with a stretched, smeared sandstone
texture, no hexagon, no widening, no bench round it.

## Acceptance

- The column is grey stone, hexagonal, widening toward the ceiling, its texture not stretched; a bench round it.

## Validation

Pictures at 102813 (eyes and orbit); the quick gate.

Named checks: a new test: test_column_from_words.py (to be written by the fix: a room whose words name a hexagonal column widening to the ceiling gets that column shape, with a bench round it).

## Decisions and evidence

Seen by the Caves track, 2026-12-01, from the s1130j after-shots (nothing touching this room landed since). Probably a
piece scaled to the room's height without its UVs following (the stretch), and no reading of the column's shape;
check whether a pillar piece or prop is chosen by words (indemma-place-assets) before making a new one.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing; filed by the Caves track
Validation: none yet
Next action: find which drawer places the column (a hand spec, a prop kind or a kit pillar) and why its texture stretches
Blockers / unverified: none

## Capture

Capture rooms: 102813
Look from the south at the column in the middle of the room.
## State 2026-12-17 (old bugs batch 13): still open; shape needs a model, the stretch needs a picture

Today's room record (data/world/room_records/angmar.jsonl.gz, fp:bf75e690aeb0, room notes): the column is drawn as the
generic `column` kind ("grey: generic"), and "central column on a hexagonal base" is listed missing; the bench is drawn as
the generic `bench` kind, not round the column. The `column` kind (data/props/rules.json) picks one of 13 pieces (dungeon
column, temple and arcane columns, mossy square pillars) at height 3.6; none is hexagonal or widens upwards; 102813 is
INDOORS, so `of_walls` does not apply and the piece keeps its own texture tinted by the room's kit. Another Angmar room
(fp:59ac6274ef53, "thick hexagonal columns", two rows down a hall) wants the same shape.
Next action: a model request (skill indemma-request-model) for a grey hexagonal stone column widening toward the
ceiling, with a ring bench round its foot, chosen by the words "hexagonal"; then the column kind's appearance by those words.
Picture wanted of today's main: 102813 eyes 180 and orbit, to judge whether the stretched texture is still there (which
pool piece is drawn decides it).

## House kit check 2026-12-30

Stays open: the column is still the generic one in tonight's world.
