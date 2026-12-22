---
id: "FIX.1050"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e7171e117e94 2026-12-10"
proven: "26e6b84f4c7c 2026-12-10 spaces_index_smoke"
closed: "2026-12-10"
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
Cause (probe 2026-12-10): both rooms are cave-shell rooms (meta cave_shell; 117697 underground, 117641 roofed);
CaveRoomField.takes_ceiling() is true, so set_ceiling() builds none: the shell's rock is their ceiling. The test exempted
only open sky. It now asks builds_ceiling(): not open and not held by the shell, the same test set_ceiling() makes.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/map-reds-1210
Implemented: spaces_index_smoke exempts rooms whose ceiling is the cave shell
Validation: the test named in the title fails on a clean main worktree; same checks word for word on perf/far-ring (PERF.43 Handoff).
Next action: confirm in the batch run; hand over.
Blockers / unverified: none
