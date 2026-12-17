---
id: "FIX.748"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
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
