---
id: "FIX.923"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d54b046f4ee9 2026-12-05"
proven: "44f95c59ab68 2026-12-05 test_adr_index.py,test_task_index.py"
closed: "2026-12-05"
---

# FIX.923 — task_index new reserves a number that an unlanded remote branch already uses
## Goal and scope

`tools/task_index.py new` (and `tools/adr_index.py reserve`) hand out a number that a record on an unlanded remote
branch already holds. 2026-12-05 had four clashes: an ADR number for FEAT.507's ADR 0254, PERF.51 twice (the
overlay-merged-once record on text/perf51-overlay-once and the profile editor's stall), and PERF.52 (the profile
editor's record on records/profile-editor-1205 and the idle-GPU record, renumbered PERF.53). Each cost a renumber, a
push and a new SHA for the coordinator.

Fix at the source (the Coordinator, 2026-12-05): the reservation checks every remote branch, not only the local tree
and main: a `git fetch` then `git ls-tree` over refs/remotes/origin/* for the kind's folder (or one listing of every
record path on every remote ref), and takes the next number above the highest found anywhere. The same for ADR
numbers. A number on a deleted branch stays free; a provisional id is unaffected.

Fact and owner: the next free task or ADR number: `task_index.py new` and `adr_index.py reserve` (one helper both call).

## Acceptance

- With a record PERF.N only on a pushed unlanded branch, `new --kind=perf` returns PERF.N+1 or above.
- The same for `adr_index.py reserve`.
- A test builds a scratch repository with a remote branch holding a record and checks the number handed out.

## Validation

quick_gate (Python only).

## Decisions and evidence

- The Coordinator asked for this ticket, 2026-12-05.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: see branch fix/task-numbers-923
Implemented: task_index.remote_record_names (every record and ADR file name on all refs/remotes/origin/*, ~0.2 s) and remote_numbers; next_number and adr_index reserve both use it
Validation: tests/test_task_index.py, tests/test_adr_index.py (43 passed)
Next action: land
Blockers / unverified: none
