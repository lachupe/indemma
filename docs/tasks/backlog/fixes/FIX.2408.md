---
id: "FIX.2408"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No look down beside an opening into a built room falls into nothing"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell"
deep_check: "the same looks at every such opening of the map, in memory"
track: "Bugfixing"
---

# FIX.2408 — At the corners of every cave opening into a built room a strip of the floor is missing
## Goal and scope

Found 2026-12-30 while proving FIX.2401, not asked by the user. Where a cave opens into a built room, a narrow strip of the cave's
floor is missing at both ends of the opening, in the corner of the jamb: about one look in twenty straight down beside the side
(20 of 384 in the made-up rooms) falls into nothing. It is so with water and without, and the same before FIX.2401.
Outcome: the floor reaches the jamb at the corners of every opening into a built room.
Depends on: none.
Constraints: the walked way and its sill stay as they are.

Fact and owner: `cave.built_footprint` (bake/cave_shell/field.py:built_beside).

## Acceptance

- Straight looks down in the hollow beside such an opening all end on the shell, wet and dry, at every height of the built floor.
- The hollow stays closed (0 loose edges) and the opening's width does not change.

## Validation

Fast: a test in tests/test_cave_shell.py on made-up rooms at several places of the grid. Deep: the same looks at every such
opening of the map, in memory. No bake for the proof.

## Decisions and evidence

Whether the figure or the camera ever sees the strip in the game is not checked; it is a few tenths of a unit wide.

## Handoff / resume

Updated: 2026-12-30
Next action: find which part should reach the corner, the floor's rim or the sill.
Blockers / unverified: seen only in memory, not in a picture.
