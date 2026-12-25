---
id: "BAKE.126"
kind: "bake"
status: "done"
priority: "P1"
area: "feature"
renamed_from: ["FEAT.601"]
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.126 — Answer uncached land faces in Python (6e)
## Goal and scope

Python drives 6e (92.8 s cold). In `bake/edge_land/transform_edge_land.py`, `run_step()` takes bank, land
and sea answers from stage 1's side-bank and land-cell pieces using the land box. It calls
`bake/steps/edge_land.gd` only for a nonempty set of face questions when the cached answers cannot be reused.
Part of FEAT.586.

## Acceptance

- Call BAKE.119's single Python port of `MapPresentation.raised_face` on stage 1 land. 3l calls the same
  rule without land. Coordinate the switch so neither step retains a second implementation. No Godot in 6e.
- Build the face view from upstream map, layout and stage 1 land pieces, including the land box. The layout
  run in 6w comes later and cannot feed 6e. Replace file-based face freshness with dependencies
  on questions, relevant map and land pieces and rule code. Reuse valid answers and remove obsolete ones.
- Preserve `land_answer` and the resolved edge table. Move 6c, 6w, 7 and 8s off `edges_land.json.gz`
  onto pieces. Only final exporters write game binaries.

## Validation

Set `work` to a prepared scratch run through 5 with the matching edge and stage 1 pieces.

```sh
python3 -m bake.step_folders try 6e --work="$work"
```

Force a cold face lookup and compare every answer and the resolved table against the old Python/Godot run.
Change a face question, its terrain and its rule separately. Check invalidation against fresh answers, including
question removal, a missing cached answer and the no-face case.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
Commit: none
Implemented: nothing yet
Validation: none
Next action: start when the track takes it
Blockers / unverified: none

Land base (branch feat/layout-land-base, BAKE.119's land modes): 6e's layout is the land-mode layout 6w lays out (one state at every
boundary B3..B9f, dumped with --mode=6e); its 20943 face answers from the dump equal the store's. 6e becomes MapPresentation.raised_face
over the ported land layout (workers/layout-land-plan.md, groups G1-G7), not a separate port.

## Refresh 2026-12-22

Landed 2026-12-13: 0f5aa2ef1c. Step 6e runs from bake/edge_land/transform_edge_land.py; "nothing yet" is older. It is part of every release bake since. Left: the shared proof of FEAT.586 (a bake without Godot): a cold bake compared, a one-room edit against a clean bake. Reviewed before landing (the record did not say so): land steps HOLD, answered in aef9c09724, no second verdict (<storage>/bake-split/neon/REVIEW-land-switch-codex6.md).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
