---
id: "FIX.1289"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
worker_size: "medium"
---

# FIX.1289 — Instance huts: the hut rooms' square cells show as dark slate ground round the round house models (Dunlending village, MAPEDIT.1390, MAPEDIT.1471)
## Goal and scope

Request: the user in the Dunlending village (space:dunlending-hut, an instance): MAPEDIT.1390, 2026-12-08 at the Village Circle 13230: "again, broken ground under the huts. This time in an instance" (accepted broken 2026-12-17: "Still broken"); MAPEDIT.1471, 2026-12-17 at the Entrance to a Village 13228: "ground is still broken".
Outcome: inside an instance, a room drawn under a building model (rooms.json `house_model`, here res://assets/props/meshy-next/Dunland_Round_House.glb) shows the instance's own ground round the model, as the world does for a house on its land (fact room.house_floor), never the room's square cell in another colour round a round model.
Depends on: none. Related: FIX.1008 (the 2026-12-08 pack that listed MAPEDIT.1390), the building join (MAPEDIT.1471's second ask, in the same village).
Constraints: AGENTS.md principle 1 (the class: every instance with building models, not this village).

Fact and owner: room.house_floor (owner src/shared/map/map_layout.gd:house_floor, which today speaks of the world's land and a miniature only); check `tools/facts.py who house_floor` before deciding.

## Acceptance

- From 13228 looking south (the request picture's view) and from over 13230, the ground round each hut is the village's sand or the instance land, with no dark square cells round the huts or along the east side.
- The same in another instance with building models (pick one from rooms.json rows with `house_model` inside a space).

## Validation

A fast smoke on a made-up instance with one room under a house model: no square plate of the room's floor shows past the model's footprint; captures of 13228 and 13230 after the package bake.

## Decisions and evidence

Seen 2026-12-19 (the MAPEDIT 1471/1470/1465 worker) in both request pictures (keep/finds/request-pictures/MAPEDIT.1390.webp, MAPEDIT.1471.webp): dark slate-blue rectangles exactly the size of the hut rooms' cells (13227 and 13229 on the west, 13231, 13393 south, 13233-13235 east), the round huts standing in them; the sand of the open rooms stops at their edges.
Leading guess, not proved: these are the hut rooms' own floor plates (INDOORS, closed stone), drawn square because inside an instance the room under a house model is not a house floor (MapLayout.house_floor() -> ground.house(): the baked `H` is laid for the world's land and miniatures only), so the room keeps its plate where the world would level the land under the model. A capture with the floor plates hidden decides it.

## Handoff / resume

Updated: 2026-12-19 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: one capture of 13228 (orbit south) on main to confirm the plates; then the house floor for instance rooms
Blockers / unverified: the cause is a guess from the pictures and the code
