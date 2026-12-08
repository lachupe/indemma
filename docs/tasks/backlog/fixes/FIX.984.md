---
id: "FIX.984"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
landed: "89032af98410 2026-12-08"
asked_user: "2026-12-08 89032af98410 8949ee3612887d1e the user decided 2026-12-08 evening: \"I can refresh the page, no need to wait for pictures.\""
stage: "user"
---

# FIX.984 — The land stage's bytes move with the hash seed on a made-up land: a set or dict order leaks
## Goal and scope

Bake reproducibility. The made-up land fixture of tests/test_land_stage.py (inherited from tests/test_land_result.py, branch
fix/land-store-out) gives different rooms_height, surface and height_report bytes from process to process unless PYTHONHASHSEED is
pinned, at the branch's parent commit too. tools/py_tests.sh states the land code gives the same bytes under any seed (FIX.365,
tools/planes_seed_identity.py), and runs every module under a random seed.

The bake itself pins the seed: tools/world_bake.py re-runs itself with PYTHONHASHSEED=0 when unset (its `__main__`), as do
bake/surface_bake.py (pin_hash_seed) and bake/transform.py; the no-change pair of 2026-12-07 wrote byte-equal land files. So the
real bake hides the leak; a test calling the land stage in-process does not.

Find which iteration (a set or a dict built from a set, in the fixture or the land stage) leaks its order, and remove it at the
source, so the claim in py_tests.sh holds; never pin the seed in the test.

Owned paths: the land stage (tools/world_bake.py land_stage() and what it calls), tests/test_land_stage.py.

Fact and owner: none (bake determinism, FIX.365).

## Acceptance

- The land stage on the made-up land writes the same rooms_height, surface and height_report bytes under two different hash seeds.
- A rule test runs the stage under two seeds in subprocesses and compares the bytes.

## Validation

tests/test_land_stage.py under tools/py_tests.sh (random seed), twice.

## Decisions and evidence

- 2026-12-07, the Bake reshaping coordinator through the laptop coordinator: file as P2, bake reproducibility (the land-store-out
  worker's finding). The bake pins PYTHONHASHSEED=0 (tools/world_bake.py, bake/surface_bake.py, bake/transform.py).

- Found (arch worker, 2026-12-07): two walks in set or dict order, both in the land code, not the fixture.
  - bake/room_heights.py flat_clusters() walked `members` (the body, a set). With one-way exits, the room a walk starts from decides the
    groups, so the cluster count (31 vs 30) and the levels moved with the seed: 56 room heights off by up to 2.6, and the surface by up to 5.1.
  - bake/land_lay.py laid() walked `height` in its dict order, so rooms_height's keys and each texel's sum came in that order. Now it walks
    `height` sorted and writes the texels sorted.
  With both sorted, all 76 compared fields of the stage (four shapes) are equal under seeds 1, 2, 3 and 7.
- The real bake pins seed 0, so its bytes may move once (the clusters now start from the sorted body): the change rides a package's bake.

## Handoff / resume

Updated: 2026-12-07 CET (arch worker)
Commit: fix/land-seed-order
Implemented: flat_clusters() walks the body sorted; laid() walks the heights sorted and writes rooms_height in texel order;
tests/test_land_stage.py test_the_same_land_under_any_hash_seed (two subprocesses, seeds 1 and 2; fails on the old code).
Validation: tests/test_land_stage.py, test_land_lay.py, test_room_heights.py, test_story_*.py pass.
Next action: land with a package's bake (the land's bytes may move); then FIX.365's unpinned bake.
Blockers / unverified: the bake under a seed other than 0 (FIX.365's step).
