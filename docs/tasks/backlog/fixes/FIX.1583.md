---
id: "FIX.1583"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "FIX.1465, 1466"
verification: {"test": "room_around_smoke"}
topic_plan: "self"
fast_check: "tests/room_around_smoke.gd,tests/room_entrances_smoke.gd"
deep_check: "none"
implementers: ["10891b12-1c87-4741-ab79-29a7d9ac4a96", "FIX.1465, 1466"]
stage: "in-progress"
branch: "fix/print-room-surround-1223"
worktree: "cool-mccarthy-658afc"
assignment: {"session": "10891b12-1c87-4741-ab79-29a7d9ac4a96", "name": "FIX.1465, 1466", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "cool-mccarthy-658afc", "branch": "fix/print-room-surround-1223", "started": "2026-12-23T18:39:15Z"}
---

# FIX.1583 — The room print leaves out what the window draws round a room, so a baked change there reads as unchanged
## Goal and scope

Request: the lead session "Laptop Stabilization", 2026-12-23, after FIX.1571: `tools/room_fingerprint.gd` builds the room, its props and its
entrances, never the particles in the air, so a baked change of drips, spray or snow prints the same and its ticket is reopened wrongly
(FIX.1131). Prefer covering what the room draws, read from its owner, over a list of exempt tickets; look once at what else is left out.
Outcome: a room's print also holds what the window draws round the room's own view from the bake. No bake, no change in the game.
Constraints: ADR 0521 (closing rule), FIX.1571 (when "unchanged" counts), FIX.791 step 5 (a pass needs its room changed).

Fact and owner: none new. Every row is read through the owner that draws it.

## What a room draws and the print left out

| Drawn from the bake | Owner the print now asks |
| --- | --- |
| particles in the air | `place_particles.gd` entries_of() |
| ground cover | `place_cover.gd` entries_of() |
| waterfall, place mist, random-exit mist, envelope | `waterfalls.gd`, `maze_mist.gd`, `place_envelope.gd` |
| light: sky, gloom, light through a mouth, a look out | `BuildingIndex.sky_over()`, `MapLighting` |
| land: heights, cuts, classes, face kinds, cover, paint and ways | `WorldSurface`, `LandPaint`, over the room and half a cell round it |
| water: level and sheet | `WorldSurface` |
| land and water of an instance's frame | `FrameLandFile` |
| cave rock, formations, hidden ways | `TileStore` cave shell, `CaveFormationDraw` |
| the house over the room | `BuildingIndex` crowns |

Already in the print: ceilings (hall, rise, unseen), lamps, materials, palette and saturation (built into the room's view), and the sides.

Not covered, and why:
- Sound: a room's bed and point sounds come from `data/audio`, which no bake writes; a ticket that only changes them has no baked work, so
  FIX.1571 gives it no word. The sound of drips and spray follows the particle row.
- The forest filler beyond the rooms, the distant map, exit lines and Durin's Chimney's shaft: drawn for a window or a storey, not for a
  room. A ticket whose only baked change is there can still be called unchanged.

## Acceptance

- A changed particle family, ground cover, waterfall, mist, envelope, light, land, water, cave rock or house plan changes the room's print.
- A row the game does not draw (a particle kind with no family) does not change it. The same input prints the same twice.
- The first landing with the new print calls no room changed or unchanged.

## The first comparison

The print carries its format in `_format`, and the new one has a new name. Prints of two formats are never compared
(`room_changes.comparable()`): no ticket gets a word and the pictures decide, as after any widening of the print. The next package
compares new with new.

## Validation

`room_around_smoke`, `room_entrances_smoke`; two kept worlds printed and compared on the test machine.

## Handoff / resume

Next action: build on fix/print-room-surround-1223.
