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

## Handoff / resume

Updated: 2026-12-07
Commit: none
Implemented: none
Validation: none
Next action: run the fixture's land stage under seeds 1 and 2 and diff the outputs to the first set iteration that differs
Blockers / unverified: whether the leak is in the fixture or the stage
