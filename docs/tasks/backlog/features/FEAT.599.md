---
id: "FEAT.599"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.599 — The layout in Python: steps 3l, 6w, 8s and 8 run no Godot layout (one port)
## Goal and scope

Steps 3l (93.5 s), 6w (227.6 s), 8s (201.0 s) and 8 (102.1 s) each run the Godot layout (LayoutPipeline) of the map: one port of the layout to Python serves all four. Ways already decide in Python on the layout's answers (feat/ways-store, landed v0.2.1). Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- None of 3l, 6w, 8s, 8 starts a Godot; layout pieces equal to the Godot layout's on the same map (a parity check while both exist).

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
