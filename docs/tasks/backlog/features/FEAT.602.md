---
id: "FEAT.602"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.602 — Bake step 8f (far levels) drawn without Godot
## Goal and scope

Step 8f draws the far levels' changed tiles in Godot (367.9 s cold, `bake/steps/far_tiles.gd`, a shader). Draw them in Python/numpy or the native kernels. Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- 8f starts no Godot; far_levels.0-3.bin within the agreed tolerance of the Godot drawing.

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
