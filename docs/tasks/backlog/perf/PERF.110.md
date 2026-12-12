---
id: "PERF.110"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.110 — Bake step 3 (edges) cold run in parallel: 813 s in one process
## Goal and scope

Step 3 (edges) took 812.8 s from an empty store on 2026-12-12: 343,251 outputs computed in one process (`bake/edges/per_room.py`, one call for the whole map). Warm it reuses pieces (41 s). Run the cold computation per room on the worker pool. Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- Step 3 cold under 3 minutes on arch with BAKE_WORKERS; the same pieces and edges.json.gz bytes.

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
