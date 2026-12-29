---
id: "FIX.747"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "cave shell rooms whose stated floor is not drawn, before and after"}
topic_plan: "self"
fast_check: "test_room_floors"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
track: "Shaders track"
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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
## State 2026-12-17 (old bugs batch 13): still open, needs the bake and a design step

Re-measured on today's world (python3 -m bake.tools.materials_census --world=<main's data/world>): the shell's part of
`stated_not_drawn:floor` is 124 rooms (flagstones 65, planks 29, rushes 19, marble 7, tiles 4); the band row
materials_floor_not_drawn counts 160 against 150 (warns every package). 119135 Branching Tunnel and 119136 Stone Staircase
still draw shell rock; 2454 In a Dusty Hobbit Hole is now met (built, INDOORS: no longer a shell room).
Cause unchanged: bake/rooms/room_floors.py decide() returns ("", "shell") for every room cave_shell.rooms.floor_rooms()
owns, and the shell's floor is one batch (src/runtime/world/cave_shell_draw.gd `cave|floor`) with no per-room material.
Too big for one worker slice (bake + shell floor material + game shader + a bake to prove). Options, recommended first:
1. the shell carries the room's stated floor kind into its floor vertices and the floor shader paints that kind (the floor
   stays on the shell's own surface, its bumps kept, no second surface);
2. room_floors lays the stated floor as a plate over the shell floor for the hewn finishes only (rough, finished), natural
   caves keep rock (needs surface.rank for plate over shell floor and fails on a lumpy natural floor).
Pictures wanted after the fix: 119136 (eyes, looking at the steps), 119135 (eyes), one natural-finish room of the list.

## Map-edit package 2026-12-21

- 118667 (MAPEDIT.1236): "causeway? where is it though?"
- 118677 (MAPEDIT.1237): "flickers. i guess this whole area is standing on the bridges, causeways etc"
Please add both to the acceptance: the walkway or the bridge is seen as the floor its words state. The flicker at 118677 has no open owner. Look at it here, and file it alone if it is still there with the floor laid.

Capture lines: `causeway:118667:orbit:0:0.8:20`, `deck:118677:orbit:0:0.8:20`

## Map-edit audit 2026-12-22

Correction for 118677, MAPEDIT.1237, 2026-11-26. The user: "flickers. i guess this whole area is standing on the bridges, causeways etc". This room is not a room whose floor the cave shell draws: its shell finish is "built", and `room_floors.json` already states "planks" for it. Laying the stated floor is therefore not expected to cure the flicker. Read in code: the bridge deck has its top at 0, and the room's own ground is a dark plate 4.5 below it (`room_floor.gd`, `bridge_bed()`, DRY), unless the land draws under the deck, which was not checked. Deck and plate are not in one plane. `RoomMaterials.dress_floor()` puts the stated planks on that lower plate, so check in the picture that the bottom of the chasm does not look like a plank floor. The cause of the flicker is not known. An earlier report at this room (2026-10-27, "flickers") came from thin dark gaps between the boards, and the boards were closed for it (FEAT.124). Suspects still to test, none proven: the fine alternating board shades under a moving camera, and the neighbours' shell floors at the ends of the deck (118676, 118678). First step: a slow camera move over the deck on the current build. If it flickers, file it alone with the two surfaces named; if not, MAPEDIT.1237 has only its floor half left. Capture lines: `deck:118677:orbit:0:0.8:20`

## Note 2026-12-24

Counted on the world of 24 December: 105 cave rooms state a built floor and draw rock (flagstones 57, planks 24, rushes 19, tiles 3, marble 2); 119135 and 119136 among them, 2454 no longer a cave room. Five lie under water and keep rock (97961 116030 117982 60848 112621), 100 are left. Plan (Bugfixing): one surface, no second floor over the shell's (it would flicker). The bake sorts the shell's own floor triangles by floor kind (the heaviest room at the triangle's centre) into surfaces of their own; room_floors.decide() stays the owner of the kind; the game dresses each surface with the paving of floor_kind. About 330 lines in 9 files. The hard part is the shader: floor_kind lives in terrain_body.gdshaderinc, which the shell's shader does not include, and cut_away, floor_holes and shell_cell_hidden must keep working. Needs a bake and pictures while it is built, so it waits for whoever has both. Findings: storage/topics/bugfixing-1223/b6-747-findings.md

## Note 2026-12-24

2026-12-24: taken by the Shaders track, after PERF.216. The shader step changes with PERF.214 (perf/214-all-1224): terrain_body.gdshaderinc is deleted, floor materials come from FloorSlots and data/render/floor_tiles.json.

## Note 2026-12-24

The Shader session takes it after PERF.216. terrain_body.gdshaderinc goes with perf/214-all-1224; the floors' materials then come from FloorSlots and data/render/floor_tiles.json (flags, planks and rushes are there).

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: 100 cave rooms draw rock over a stated floor; walkway 118667, deck 118677 notes.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
