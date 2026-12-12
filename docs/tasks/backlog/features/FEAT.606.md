---
id: "FEAT.606"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.606 — Props as a bake step on the step-folder rule
## Goal and scope

Props are placed outside the bake (`tools/bake_props.gd`, the props layer). Make them a release step on the folder rule with declared kinds; room tiles' props follow (8t). Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- A props step in bake/recipe.py and bake/folders.json; the props from its pieces.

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
