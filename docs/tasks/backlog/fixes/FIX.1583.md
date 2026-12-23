---
id: "FIX.1583"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "room_around_smoke"}
topic_plan: "self"
fast_check: "tests/room_around_smoke.gd,tests/room_entrances_smoke.gd"
deep_check: "none"
requests: []
dropped_requests: ["FIX.1131"]
implementers: ["10891b12-1c87-4741-ab79-29a7d9ac4a96", "FIX.1465, 1466", "Landed tickets wrongly reopened by the room check"]
landed: "f1aa9ba769a0 2026-12-23"
landed_work: "afdae6206c13"
review: {"reviewer": "fresh indemma-reviewer", "model": "opus", "day": "2026-12-23", "sha": "afdae6206c13", "verdict": "land", "check": ["room_around_smoke", "room_entrances_smoke"], "source": "reviewer's hand-back to the session FIX.1465, 1466, 2026-12-23, four rounds", "topic": {}, "recorded_by": "10891b12-1c87-4741-ab79-29a7d9ac4a96", "landed": "f1aa9ba769a0 2026-12-23"}
proven: "76182e72ec91 2026-12-23 room_around_smoke,room_entrances_smoke"
proof_landing: "f1aa9ba769a0 2026-12-23"
closed: "2026-12-23"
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

`room_around_smoke` (34 checks) and `room_entrances_smoke` (107 checks) passed at 4d1ad8eb51.

203 rooms (200 drawn at random, and 108, 109292, 60838) printed from kept worlds on the test machine, 2026-12-23:

| Worlds | Changed by the old print | Quiet by the old, changed by the new |
| --- | --- | --- |
| neighbouring bakes (0169126f to e890b32f by height_fine.bin) | 142 | 11 of 61 |
| neighbouring bakes (67b9b834 to 0169126f) | 71 | 35 of 132 |
| many bakes apart (ce68f6f8 to e890b32f) | 178 | 19 of 25 |

- Room 108's drips are one of the 11: the old print called it unchanged. This is the case FIX.1131 was reopened on.
- The other ten of the 11 are land, paint or cave rock beside a rebaked place that moved by at most 6 cm, most by under 1 cm. Most of the 35 are
  changed face kinds in a few places of the ground.
- So the print errs towards "changed". That word closes nothing: it only means no automatic reopening, and the pictures or the named check decide.
  The cost is that a fix which did nothing, beside a rebaked place, is caught by the review and not by this check.
- The new part costs about 4 to 5 ms a room.
- `tools/land_package.sh` prints the rooms before its merges, so with the old tool: the first package has two formats and gives no word.

Review of 2026-12-23 (two rounds, LAND at 82bb25537f): added water's flow, marsh and sea, the way cave rock faces, and cases for the envelope and water.
Known limits it left: rock re-triangulated between the same points still prints the same; renumbered water bodies in an instance's frame
read as changed; no test changes a house plan, a sea flag, a rock's facing, or light other than gloom.

## Handoff / resume

Next action: independent review, landing gate, hand-over to the coordinator. No bake needed.

## Independent review 2026-12-23 · 82bb25537fa1 · fresh indemma-reviewer

- reviewer: fresh indemma-reviewer
- model: opus
- day: 2026-12-23
- sha: 82bb25537fa1
- verdict: land
- check: room_around_smoke, room_entrances_smoke
- source: reviewer's hand-back to the session FIX.1465, 1466, 2026-12-23, two rounds
- recorded_by: 10891b12-1c87-4741-ab79-29a7d9ac4a96

## Request link 2026-12-23

FIX.1131 is only quoted as the case that showed the gap; this is a tool fix with no camera (requests none. dropped FIX.1131, which held requests of its own that are not settled there)

## Independent review 2026-12-23 · 5a1699d21bfb · fresh indemma-reviewer

- reviewer: fresh indemma-reviewer
- model: opus
- day: 2026-12-23
- sha: 5a1699d21bfb
- verdict: land
- check: room_around_smoke, room_entrances_smoke
- source: reviewer's hand-back to the session FIX.1465, 1466, 2026-12-23, three rounds
- recorded_by: 10891b12-1c87-4741-ab79-29a7d9ac4a96

## Independent review 2026-12-23 · afdae6206c13 · fresh indemma-reviewer

- reviewer: fresh indemma-reviewer
- model: opus
- day: 2026-12-23
- sha: afdae6206c13
- verdict: land
- check: room_around_smoke, room_entrances_smoke
- source: reviewer's hand-back to the session FIX.1465, 1466, 2026-12-23, four rounds
- recorded_by: 10891b12-1c87-4741-ab79-29a7d9ac4a96

## Note 2026-12-23

Handed over in the bundle land/small-fixes-1223 @ cbf4099e53, gate 18 of 18 green (2026-12-23)

## Carries FIX.1580 2026-12-23

Commit 5a1699d21b of this ticket also cured FIX.1580 (room_entrances_smoke red: "room 10140 window holds six spaces no room wants"). The window was right: the test asked before the far rooms' list was renewed. room_entrances_smoke is a named check of this ticket's review and passed on main 76182e72ec91 after the landing.
