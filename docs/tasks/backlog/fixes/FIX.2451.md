---
id: "FIX.2451"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "No two faces of one door leaf overlap in one plane in any model with leaves"}
topic_plan: "self"
fast_check: "count over the models"
deep_check: "quick_gate --landing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/2451-leaf-planes-0101"
worktree: "mume3d-bf-1784"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/2451-leaf-planes-0101", "started": "2026-12-31T19:46:33Z"}
---

# FIX.2451 — The door leaf of the ruined temple at 103154 flickers: faces of the leaf model lie in one plane
## Goal and scope

Split off FIX.2429 (its own words, 2026-12-30): "the entrance  where the colours differ, flickers" and "the exit down frame is also flickering". This ticket holds the 103154 part; FIX.2429 keeps the frame down at 8050.
Outcome: no two faces of a drawn door leaf lie in one plane, for every model with leaves.
Constraints: the cure is in the tool that cuts the leaves and in the models it cut, so it needs Blender and a new asset release, not client code.

## Acceptance

- No flicker at 103154's opening east while the camera moves.
- A check over all models with leaves counts faces of one leaf lying over each other in one plane: none.

## Validation

Count over the model files before and after, then a picture run with two poses a hair apart at 103154.

## Decisions and evidence

- tools/blender/door_leaves.py make_leaf: a leaf cut from the wall moves every wall face, at any depth, flat to the front depth, so faces that stood behind each other now lie in one plane with different texture places.
- East_Priest_Temple.glb, mesh leaf_iron_door: 1074 overlapping pairs, 0.34 of its area. Over all models: 45 of 50 leaf nodes in 34 of 37 models with leaves have such faces.
- Not proved: that these faces are what the user saw flickering; no picture of the flicker was taken.

## Handoff / resume

Updated: 2026-12-31
Commit: none
Implemented: nothing
Validation: none
Next action: keep only the frontmost face when a leaf is flattened, cut the leaves again, release the models
Blockers / unverified: the link between the flicker and the leaf faces

## Note 2026-12-31

31 Dec: review 367 LAND for the tools and the 35 rebuilt models (storage/topics/bugfixing-1230/o3-leaves). The shared bake's list is closed (House kit), and the models are bake inputs, so both go with the bake after it, on fix/land-bake-c-0101; the store push comes then.
