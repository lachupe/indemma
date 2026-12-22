---
id: "FIX.661"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.661 — Height solve not deterministic: two identical runs differ on 61 rooms (Midgewater 4297-4306 by 1.62)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

Cause (2026-11-26): hash randomization of str sets. story_enforce() builds the story solve's `base` from `story["land"]`, a
set of str room ids, so its order changed with PYTHONHASHSEED; story_solve() took its node order (the Gauss-Seidel sweep order
of the C kernel and the Python sweeps, each union's first room, the sums' order) from it. With PYTHONHASHSEED pinned, two runs
were already bit-identical; the first solve (room_heights) and the story's inputs other than that order were identical.
Fix: story_solve() orders its nodes `sorted(base, key=str)` (and each union's rooms), whatever order base comes in.
Proof on the release snapshot release-keep/20261126-025607.HRKg/runs/20261126-033900-release-land, solve stage only:
before, two plain runs differed on 666 rooms (Midgewater 4297-4306, 4354 by 0.88; seeds 1 vs 2: 1483 rooms, 1.94);
after, PYTHONHASHSEED=1, =2 and unpinned give the same heights bit for bit on all 27581 rooms; solve time unchanged (~27 s).
Guard: tests/test_story_determinism.py (base in shuffled orders, both kernels; four hash seeds in subprocesses); it fails
on the old code.

## Handoff / resume

Updated: 2026-11-26 CET
Commit: branch fix/solve-determinism (SHA in the stage record)
Implemented: story_solve() node order sorted (bake/story.py); test tests/test_story_determinism.py.
Validation: two/three solve-only runs on the release snapshot bit-identical; tools/quick_gate.sh plain (see stage note).
Next action: land in the next package bake.
Blockers / unverified: other stages (land, fine_field, planes) not checked for order dependence; planes_faces pins its own seed.

## Goal and scope

Found by a diagnosis worker, 2026-11-26 (package s1126a, the Rock Top fix f5f5f1715): running only the height solve
stage twice from the same release fit snapshot with the SAME code gives different heights on 61 rooms (Midgewater
4297-4306 by +1.62). So the solve is not deterministic: two bakes of one input can differ, and a before/after
comparison mixes real changes with noise.

Find the source of the nondeterminism (set or dict iteration order, parallel workers finishing in different order,
float summation order, an unseeded random) and remove it, so the same input gives the same heights bit for bit.

## Acceptance

- Two runs of the solve from one snapshot give identical heights on every room.
- A test runs the solve twice on a small made-up map and asserts equal output.

## Validation

Two solve runs on the release snapshot, compared.
