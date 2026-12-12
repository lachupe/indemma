---
id: "FEAT.603"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.603 — Bake step 8t (room tiles) produced in Python, no Godot shards
## Goal and scope

Step 8t produces the rooms' ground and trees in Godot shards (177.0 s cold, `bake/room_tiles/produce.gd`) into the store. Port the producer to Python. Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- 8t starts no Godot; room_tiles.bin from the Python pieces equal to the Godot shards' output.

## Validation

The step's own `python3 -m bake.step_folders try TAG`, then the quick gate; the batch's release bake.

## Decisions and evidence

Cold times: docs/current/bake-pipeline.md, The release steps, one by one (2026-12-12).

## Handoff / resume

Updated: 2026-12-12
Commit: none
Implemented: nothing yet
Validation: none
Next action: start when the track takes it
Blockers / unverified: none
