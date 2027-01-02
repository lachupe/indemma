---
id: "FIX.2550"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-water"
verification: {"visual": "the river at 7131 is clear of trees"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/forest_filler_smoke.gd"
deep_check: "one view of 7131 from above looking south-west"
implementers: ["bugs-water"]
stage: "in-progress"
branch: "fix/water-nobake-0102"
worktree: "mume3d-bugs-water-0102"
assignment: {"session": "bugs-water", "name": "bugs-water", "machine": "archalpha", "worktree": "mume3d-bugs-water-0102", "branch": "fix/water-nobake-0102", "started": "2027-01-02T09:42:10Z"}
---

# FIX.2550 — Filler trees stand in the river: they ask the coarse land picture for water, not the water that is drawn
## Goal and scope

Outcome: no filler tree stands in drawn water.
Fact and owner: src/runtime/world/filler_pose.gd, forest_band.gd, filler_ranks.gd

## Request and cause 2027-01-02

Capture rooms: 7131

Request: MAPEDIT.1859, "a tree stands in the river at 7131".
Cause: none of the baked side pieces round 7131 stands in the water (read from side_pieces.bin). The tree comes from the forest filler in the client, which plants empty cells and asks for water only in the land classes' picture (b over WATER_CLASS). The drawn river is wider than that picture's water at its banks. CoverSettle, which lays bushes and stones, asks the drawn water as well (GroundHeight.water_near against the ground).
Rule to hold: whether growth may stand at a point is asked of the drawn water, by one function, for filler trees and for cover.

## Acceptance

- No filler tree's foot is under drawn water.
- The river at 7131 is clear of trees.

## Validation

tests/forest_filler_smoke.gd; one view of 7131 from above, looking south-west. No bake.

## Note 2027-01-02

Correction 2027-01-02: the filler did not plant the pine at 7131 and its water rule is withdrawn (8a774f5845): its test stays green without it. Hiding one layer at a time shows the pine belongs to the rooms layer: it is the tree of the WATER room 7134 (words: under the pine forest). Cause: PropLand.on_water() guesses a river room's bank from its painted rim and never asks the drawn water, while logs (FIX.1900) already ask it through FloatingGrid.wet_at().
