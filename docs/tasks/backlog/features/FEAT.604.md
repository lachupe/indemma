---
id: "FEAT.604"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.604 — Bake step 7 (stage 2, world) split into release steps
## Goal and scope

Step 7 (645.2 s cold) is the whole stage 2 (planes, faces, paint, cover, sides) in one step: an edit reruns all of it. Split it into release steps, each on the folder rule. The cut waits for the user's decision. Part of FEAT.586 (the bake is Python; the bake reshaping track, docs/plan/bake-track.md).


## Acceptance

- Stage 2 as several steps with declared reads and writes; an edit reruns only the parts it reaches.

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
Blockers / unverified: the user's decision on the cut
