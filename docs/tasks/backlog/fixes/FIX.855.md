---
id: "FIX.855"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
Commit: none
Implemented: nothing
Validation: none
Next action: build the fix with the tools test
Blockers / unverified: none
