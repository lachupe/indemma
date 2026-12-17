---
id: "FIX.747"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.747 — The cave shell lays no floor its words state: 123 shell rooms draw raw rock under stated flagstones, planks or tiles (119135, 119136, 2454)
## Goal and scope

A cave-shell room whose words state a built floor (flagstones, planks, tiles, marble, rushes, cobbles) is drawn as the
shell's raw rock floor. bake/room_floors.py lays a stated floor on every terrain but leaves the shell's rooms out, so
tools/materials_census.py counts 123 shell rooms "stated, not drawn" (2026-12-01, main 91e51f7a3): flagstones 67,
planks 28, rushes 21, marble 5, tiles 2. Examples: 119136 Stone Staircase ("a winding stone staircase", Troll Caves;
its rough natural ceiling is right, the steps are not), 119135 Branching Tunnel (flagstones), 2454 In a Dusty Hobbit
Hole (planks). Block B9 (docs/tasks/blocks/BLOCKS.md). Owned paths: bake/room_floors.py, bake/cave_shell/ (the floor),
the shell's floor material in the game.

## Acceptance

- A shell room whose words state a built floor draws that floor (on the walk, under the shell's own walls and ceiling).
- materials census: the shell's part of `materials_floor_not_drawn` falls from 123 towards 0; the band's base is
  lowered to the new count (data/count_bands.json, now a warning past 150 by the user's word, 2026-12-01).

## Validation

python3 tools/materials_census.py on the trial bake; a look at 119136, 119135 and 2454; the quick gate.

Named checks: tests/test_materials_census.py asserts that a shell room whose words state a built floor draws it (materials_floor_not_drawn for the shell falls to 0).

## Decisions and evidence

The band: it failed at 157 against 155 after FIX.738 re-read the rooms for the new map (54ad464b8): 119135,
119136 and 2454 now state a floor, 113372 Small Tomb no longer does. The user, 2026-12-01: "Max the limit a
warning, past 150" (branch caves/floor-band-warn). Verdict for 119136 (MAPEDIT.1268's room): the raw rock walls and ceiling
match its words; the floor should be built steps.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing; filed by the Caves track
Validation: none yet
Next action: take after B6 and the scaling set (the Caves track's order, the coordinator 2026-12-01)
Blockers / unverified: none

## Capture

Capture rooms: 119136, 119135, 2454
Look from the south at the floor of the cave room.
