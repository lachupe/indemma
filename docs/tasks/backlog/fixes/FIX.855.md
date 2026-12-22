---
id: "FIX.855"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a0d136938a9b 2026-12-04"
proven: "a0fb20a58b6f 2026-12-04 found_equivalence_smoke,parse_stress_smoke"
closed: "2026-12-04"
---

# FIX.855 — found_equivalence_smoke crashes now and then (signal 11 in map_catalogue read_nodes), passes alone
## Goal and scope

Caves (2026-12-03, fix/hewn-816-s3): found_equivalence_smoke crashed once with signal 11 in map_catalogue read_nodes during quick_gate and passed when run alone. A native crash in the map reader under load.

Fact and owner: none (tools)

## Acceptance

- The crash reproduced (MALLOC_PERTURB_, many runs under load) and its cause fixed, or shown to be the test harness.

## Validation

The tools test named above; quick_gate.

## Decisions and evidence

Filed by the coordinator, 2026-12-03; evidence: Caves' gate logs for fix/hewn-816-s3 a73e244b8.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/test-infra-wide
Implemented: the cause is the test harness: lay_beside() started its two loads with raw WorkerThreadPool.add_task(), so the process's first parse ran read_nodes() on two pool threads at once (godot#124010; the crash log's propagate_notification ERROR is the crash handler's, from the pool thread). It now starts them through Workers.start() under one key (the first load alone, the later pairs side by side). tests/parse_stress_smoke.gd (nightly) has a side-by-side phase started the same way
Validation: reproduced: parse_stress_smoke's side-by-side phase with raw WorkerThreadPool.add_task (4 whole readings a round on cold bytecode) crashed with signal 11 at read_nodes() line 496, the same stack and ERROR as the gate's; the same phase through Workers.start(): 2000 rounds of 4, no crash (419 s)
Next action: land with fix/test-infra-wide
Blockers / unverified: the live/stored branches a first pair did not take still first-run side by side in later pairs (Workers' documented limit)
