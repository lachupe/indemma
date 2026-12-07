---
id: "FIX.984"
kind: "fix"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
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

- 2026-12-07, arch worker: the leak is in bake/room_heights.py, not the fixture. flat_clusters() walked its members (a set of room id
  strings) in set order; a one-way exit between two built rooms joined them only when the walk started at the room it leaves, so the
  groups, their count and their levels moved with the seed (land_lay.laid's report flat_clusters differed). Its sums ran over sets too.
  corridor_cells() read the members in set order, so the cells' order and a cell's sum moved. On the made-up land of
  tests/test_land_stage.py (fix/land-store-out), rooms_height, surface and height_report differed under seeds 1 and 2; with the fix,
  every field of the stage is equal under seeds 1, 2 and 3 for all four shapes. The real bake pins seed 0, so its land changes once
  (groups joined by one-way exits become one group).

## Handoff / resume

Updated: 2026-12-07
Commit: fix/flat-clusters-order
Implemented: flat_clusters() groups rooms joined by exits either way (union-find, order free), sums with math.fsum, lists the groups by
first id; corridor_cells() reads its members in id order; facts row room.built_group_level; tests/test_land_lay.py: the land laid is the
same bytes under three hash seeds (subprocesses), a built group is the same in any order (both fail on the old code)
Validation: tests/test_land_lay.py, tests/test_world_bake.py; the whole land stage on the made-up land equal under seeds 1, 2, 3
Next action: a package bake (the land changes once where built rooms join by a one-way exit); then FIX.365's open part
Blockers / unverified: the real map's count of groups the one-way exits joined is not measured before the bake
