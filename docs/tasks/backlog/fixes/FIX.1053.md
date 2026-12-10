---
id: "FIX.1053"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bug Fixes; Bake reshaping"
---

# FIX.1053 — Main red: smial_roofs_smoke: turf lids come out thatch, shingles or slate after rip-out cut 14
## Goal and scope

tests/smial_roofs_smoke.gd: hobbit-hole (smial) rooms must have turf lids and their hill models; they come out thatch, shingles or slate with no models. Found red on a clean main while gating PERF.43 (far ring); not caused by that branch.

Fact and owner: the owner named above finds the fact with `tools/facts.py who` while fixing.

## Acceptance

- The test passes on main for the reason its check names, the check unchanged.

## Validation

`tests/run_all.sh --jobs=1 TEST` with the test named in the title, then quick_gate.

## Decisions and evidence

Failing lines, word for word:
- 44 "has a turf lid: thatch/shingles/slate"
- "0 models, 44 hills"

Proven: main 36a48d3383 and 98ba11b581, throwaway worktree, test alone. First seen: 2026-12-10.
Cause so far: MapBuildings.building() lost its roof facts in Bake reshaping's rip-out cut 14 (200ac41a6e) (code reading). Owners: Bug Fixes and Bake reshaping.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing; filed by mume-d6 for the coordinator.
Validation: the test named in the title fails on a clean main worktree; same checks word for word on perf/far-ring (PERF.43 Handoff).
Next action: Bug Fixes reproduces with the test alone and finds the cause.
Blockers / unverified: none
