---
id: "FIX.1051"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bug Fixes"
---

# FIX.1051 — Main red: local_spaces_smoke: the game loads the live world_overlay.json, not the test's layers
## Goal and scope

tests/local_spaces_smoke.gd: the overlay sources must be the shipped layers plus the test's HAND fixture; the list ends with the live res://data/world_overlay.json and lacks the fixture. Found red on a clean main while gating PERF.43 (far ring); not caused by that branch.

Fact and owner: the owner named above finds the fact with `tools/facts.py who` while fixing.

## Acceptance

- The test passes on main for the reason its check names, the check unchanged.

## Validation

`tests/run_all.sh --jobs=1 TEST` with the test named in the title, then quick_gate.

## Decisions and evidence

Failing lines, word for word:
- ERROR: over the shipped layers and the fixture: [... "res://data/overlays/layout_hand.json", "res://data/overlays/readings_places_over.json", "res://data/world_overlay.json"]

Proven: main 98ba11b581, test log indemma-tests-1931037 in the storage scratch folder, throwaway worktree, test alone. First seen: 2026-12-10.
Cause so far: The test reads a user-written file (world_overlay.json) instead of its own fixture: a test that depends on the machine's live overlay.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing; filed by mume-d6 for the coordinator.
Validation: the test named in the title fails on a clean main worktree; same checks word for word on perf/far-ring (PERF.43 Handoff).
Next action: Bug Fixes reproduces with the test alone and finds the cause.
Blockers / unverified: none
