---
id: "PERF.119"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"test": "Worker and landing select and reject the right cases, with measured worker wall time on real changes"}
topic_plan: "self"
fast_check: "Compare direct picks for props and worker verdicts"
deep_check: "Time a cart edit and broad changes, run the focused footprint smoke and scratch landing regressions"
implementers: ["01a278cf-0406-7893-a091-95a8ed296dcf"]
landed: "a7abb73418d0 2026-12-15"
proven: "7db0f96559b4 2026-12-15 prop_footprint_smoke,test_gate_results.py,test_quick_gate_gate.py,test_worker_gate.py"
proof_landing: "a7abb73418d0 2026-12-15"
review: {"reviewer": "01a27c44-7c4f-7d33-bce9-6315c878f92b", "model": "GPT-6", "day": "2026-12-16", "scope": "37292f2a35a0192fefff6e1e3df5259f1e2b445411292157a4829a372b6c66cc", "topic": {}, "checks": {"ticket-1": ["pass", "one-minute-gate-20261215 measured cart 33 s including 1 s wait and 90 paths 52 s with 12 s summed waits. Under contention 217 s. PERF.120 retains the slot delays."], "ticket-2": ["pass", "Cart selects three Python modules and prop_footprint_smoke. Reverted yaw measured width 1.65 above 1.20. Corrected smoke passed again in gate1191215a."], "ticket-3": ["pass", "quick_gate.sh keeps lint and compilation. test_worker_gate rejects failing lint even with a passing extra and denies landing on worker proof."], "ticket-4": ["pass", "test_quick_gate_gate passed named selection. test_worker_gate passed split phase checks including world dependencies."], "fast_check": ["pass", "Worker selector tests passed for direct imports, structural edits and mixed diffs."], "deep_check": ["pass", "one-minute-gate-20261215 regressions.log reports 19 modules green. Rechecked test_landing and test_quick_gate_gate in scratch."], "test": ["pass", "gate1191215a passed 665 Python modules and the footprint smoke took 5 s. The full gate took 404 s."], "regression": ["pass", "Reviewed a7abb73418 against ADR 0378. Numeric-only policy strips only numeric transforms. Unknown structure expands reach and other changed inputs keep coverage in test_worker_gate."]}}
closed: "2026-12-16"
---

# PERF.119 — Keep the worker quick gate near one minute and route broader tests to landing and verification
## Goal and scope

The user, 2026-12-15, goal 4, fast loop

> Implement the one minute quick gate. Narrow down the test selection so a change to a mine cart doesn't trigger 338 python modules. Move the remaining checks to the verifier or landing where they make sense.

Independent worker and landing gate change. The release bake and full verifier schedule stay as in ADRs 0080, 0140 and 0025.
The worker gate is for handover. The landing must check the merge. No game rule or mirror changes.

## Acceptance

- The ordinary worker gate aims for one minute of wall time on the test machine. Measure a real cart orientation diff and a broader edit, recording slot waits separately. Preserve failures and avoid a timeout-based pass.
- A visual prop change selects a few direct Python tests and a map-free footprint check. Reversing the mine cart fix fails the geometry check. Other changed inputs retain their own coverage.
- Keep file checks, script compilation, relevant short tests and explicit requests. Route heavy suites and map checks to the merged landing or verifier. A worker pass cannot replace landing coverage.
- Verify that named tests stay partial and that a split landing selects input and world tests in their proper phases.

## Validation

Run test_worker_gate.py, test_gate_results.py, test_quick_gate_gate.py and prop_footprint_smoke.
Compare the original and new selections and elapsed time. Exercise a scratch landing and a failed cart placement.

## Decisions and evidence

The previous 90-path worker gate took 307 seconds. A diagnostic subset gave feedback in 60 seconds but omitted the cart failure.
See ADR 0378 for routing. The coordinator retains the release bake and verifier.

## Handoff / resume

The selector used to follow transitive imports through the world and props loaders. A single prop file
reached hundreds of modules, including unrelated bake and runner fixtures. The worker now scans short test
modules for direct dependencies. Landing expands the graph and runs affected integration checks. For numeric
prop transforms it leaves distant readers in the regular suite to the verifier. On-demand modules keep full reach.

Uncached worker timings on 2026-12-15, using temporary Git trees as comparison bases

| Change | Python | Godot | Wall |
|---|---|---|---|
| Mine cart yaw only | 3 modules in 1 s | footprint smoke in a 28 s run, 1 s slot wait | 33 s |
| Prior cleanup, same 90 paths | 42 modules in 19 s | 9 tests in 46 s, 12 s summed slot waits | 52 s |
| Same paths under contention | 42 modules in 36 s | 9 tests in 195 s, 93 s waiting for compilation alone | 217 s |

A trial including test_transform_edges.py spent 22 s checking the step inputs and writers.
It now runs at landing. The cart landing selector returned 46 modules and includes props_smoke on the world.
The footprint smoke places the models using MapProps. The reverted yaw failed with width 1.65 against 1.20.
The corrected model passed. These replays preceded overlapping lint with the tests. The one-minute target
depends on available slots and load. Run the normal gate on the committed branch for handover.
Evidence is in <storage>/perf/one-minute-gate-20261215. The coordinator handles the merged gate and review.

## Independent review 2026-12-16 · a7abb73418d0 2026-12-15 · GPT-6 · 01a27c44-7c4f-7d33-bce9-6315c878f92b

- ticket-1 pass · one-minute-gate-20261215 measured cart 33 s including 1 s wait and 90 paths 52 s with 12 s summed waits. Under contention 217 s. PERF.120 retains the slot delays.
- ticket-2 pass · Cart selects three Python modules and prop_footprint_smoke. Reverted yaw measured width 1.65 above 1.20. Corrected smoke passed again in gate1191215a.
- ticket-3 pass · quick_gate.sh keeps lint and compilation. test_worker_gate rejects failing lint even with a passing extra and denies landing on worker proof.
- ticket-4 pass · test_quick_gate_gate passed named selection. test_worker_gate passed split phase checks including world dependencies.
- fast_check pass · Worker selector tests passed for direct imports, structural edits and mixed diffs.
- deep_check pass · one-minute-gate-20261215 regressions.log reports 19 modules green. Rechecked test_landing and test_quick_gate_gate in scratch.
- test pass · gate1191215a passed 665 Python modules and the footprint smoke took 5 s. The full gate took 404 s.
- regression pass · Reviewed a7abb73418 against ADR 0378. Numeric-only policy strips only numeric transforms. Unknown structure expands reach and other changed inputs keep coverage in test_worker_gate.
