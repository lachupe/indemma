---
id: "FEAT.598"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.598 — Bake step 1t (terrain facts) in Python: no Godot, its facts as pieces
## Goal and scope

Step 1t runs `tools/terrain_facts.gd` in Godot (95.5 s cold, 2026-12-12) and writes `terrain_facts.json`. Port it to Python under `bake/facts/`, its facts as store pieces; the file only as the release export. Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- 1t starts no Godot; the facts come from pieces; the release's terrain_facts.json the same bytes as the Godot run's on the same map.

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
