---
id: "FEAT.601"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.601 — Bake step 6e (edges on the land) answered in Python
## Goal and scope

Step 6e runs `bake/steps/edge_land.gd` (92.8 s cold) for the land's answers to the edges that ask it, then the Python transformer. Port the Godot part. Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- 6e starts no Godot; edges_land the same as the Godot run's.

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
