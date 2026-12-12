---
id: "FEAT.600"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.600 — Bake step 4 (bake facts: settle input and census) in Python
## Goal and scope

Step 4 runs `tools/found.gd bake-input` (64.0 s cold) and writes bake_input.json, census_storyoff.json and settle_input.json. Port to Python, results as pieces. Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- 4 starts no Godot; stage 1 reads the settle input and census from pieces.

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
