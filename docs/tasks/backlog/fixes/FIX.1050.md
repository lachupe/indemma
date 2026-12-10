---
id: "FIX.1050"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bug Fixes"
---

# FIX.1050 — Main red: spaces_index_smoke: ceilings of 117697 and 117641 hidden 5 frames into first person
## Goal and scope

tests/spaces_index_smoke.gd at 117089, first person: all 46 roofed rooms get their ceiling built over 5 frames, yet two stay hidden. Found red on a clean main while gating PERF.43 (far ring); not caused by that branch.

Fact and owner: the owner named above finds the fact with `tools/facts.py who` while fixing.

## Acceptance

- The test passes on main for the reason its check names, the check unchanged.

## Validation

`tests/run_all.sh --jobs=1 TEST` with the test named in the title, then quick_gate.

## Decisions and evidence

Failing lines, word for word:
- FAILED CHECK: Room 117697 has its ceiling 5 frames on
- FAILED CHECK: Room 117641 has its ceiling 5 frames on

Proven: main 98ba11b581, test log indemma-tests-1931037 in the storage scratch folder, throwaway worktree, test alone. First seen: 2026-12-10.
Cause so far: MapRoomView.set_ceiling() hides a ceiling for over_head, model_walled, open_over, CaveRoomField.takes_ceiling or WindowRoofs.show_ceilings(); the test exempts only open sky. Which one hides these two is not found (code reading only).

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing; filed by mume-d6 for the coordinator.
Validation: the test named in the title fails on a clean main worktree; same checks word for word on perf/far-ring (PERF.43 Handoff).
Next action: Bug Fixes reproduces with the test alone and finds the cause.
Blockers / unverified: none
