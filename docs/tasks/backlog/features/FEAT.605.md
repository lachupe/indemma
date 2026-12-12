---
id: "FEAT.605"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.605 — Bake steps 1 and 1s (found refresh, readings' sides) on the step-folder rule
## Goal and scope

Steps 1 (found refresh, `tools/found_refresh.sh`) and 1s (readings' sides, `tools/readings_sides.py`) write committed files and stay outside the step-folder rule (ADR 0346); they are not run in the release. Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- Both run as release steps in their own folders, outputs as pieces, nothing committed by the bake.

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
