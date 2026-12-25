---
id: "FEAT.202"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.202 — Dunlending hut look for INDOORS rooms: a round hut in place of the box shell and hip roof

Depends on: FEAT.200 (settlements; the palisade ring rule of 2026-11-06)

## Goal and scope

The user, 2026-11-06, of the 12998 village: its houses are all different and look like Bree's. A Dunlending village's hut rooms (INDOORS, culture dunlending, in a palisaded settlement first) draw as the round hut (`made_hut_round`, the Meshy Dunlending hut; M6 later) over their cell, in place of the walled box and the area's hip roof; inside stays walkable. No Mannish or Bree house in a Dunlending village. Paths: src/runtime/rooms/map_roof.gd, the building shell (MapBuildings, room_sides), data/props/imported_pieces.json made_hut_round.

## Acceptance

- The huts of the 12998 village (13229, 13231, 13233-13235, 13227) read as round huts from outside, one house type.
- Their doors and insides work as before; Mannish and Bree villages unchanged.

## Validation

Off-screen captures on arch: 12998 from outside (orbit looking south) and the village from above (13230); `tools/quick_gate.sh --auto`, ratchets not raised.

## Decisions and evidence

- Cause (2026-11-06, shot arch:~/mume/storage/village-models-2026-11-06/r7/c13230.png): hut rooms are INDOORS rooms, built like every building: walled boxes on a stone floor under the area's hip roof (MapRoof). No rule gives a Dunlending hut room its own look; the round huts seen there are the readings' frontage huts (hut:round), not the rooms.
- Plan: a culture look for INDOORS rooms: where the room is a Dunlending hut (culture dunlending, a hut name) the round-hut model stands over its cell, the box walls and hip roof stand down. About 2 h.

## Handoff / resume

Updated: 2026-11-06 (CET)
Commit: none (filed from feat/village-urgent-models 7744388a4)
Implemented: nothing yet
Validation: none
Next action: Choose where the INDOORS shell yields (MapRoof and the side builder) and draw made_hut_round there; capture 12998.
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
