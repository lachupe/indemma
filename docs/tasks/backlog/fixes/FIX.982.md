---
id: "FIX.982"
kind: "fix"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/982-codex"
stage_note: "Python tests passed. Worktree index is read-only and warm-bake verification is pending."
---

# FIX.982 — The story cache never keeps shifts: every pass forks its window workers and a fork is marked unseen
## Goal and scope

Bake speed. bake/story_cache.py registers os.register_at_fork(before=_note_fork) (line 104), and _note_fork marks the running record
"forked a worker" as unseen; every land-bake pass forks its height-window workers, so record.unseen is never empty and keep (line 411)
logs "a pass forked a worker and read the land back, whose code the record does not see: nothing kept". No bake ever keeps the
passes' shifts, so both trial passes (trial-a, trial-b) run in every bake, warm or cold. A warm no-change bake of main 69554459bb
(<storage>/bake-model/switch/BAKE-CLOCKS-nochange1207.md) logged "story cache: no shifts kept under this key" in both runs.

Owned paths: bake/story_cache.py, tools/world_bake.py (the passes' fork).

Fact and owner: none (a bake cache, the bake's own).

## Acceptance

- A fork whose child's code the record does see (the window workers run code under the recorded root) no longer marks the record
  unseen; a record is still not kept where a pass runs code the record cannot see.
- A second identical bake reads the passes' shifts back and runs no trial pass.

## Validation

A rule test in tests/ for the fork case; the step-5 log of the second of two identical bakes says the shifts were read back.

## Decisions and evidence

- 2026-12-07, the Bake reshaping coordinator through the laptop coordinator: file as P3, bake speed/safety (the warm read-back
  worker's finding, fix/warm-read-back).

## Handoff / resume

Updated: 2026-12-11
Commit: none. Git could not lock the read-only worktree index. The changes are in `fix/982-codex`.
Implemented: the per-step branch already joined worker files through `bake/shared/code_ran.py` and had lost the unseen check. The
shared recorder now restarts monitoring in the child and reports Python files outside its recorded roots and keyed runtime through the
same spool. The story cache refuses those results and the nested window record yields no reusable code set. The story key includes
Pillow's version and the active Python import hooks' file hashes alongside the Python and NumPy versions.
Validation: `tests.test_story_cache`, `tests.test_code_ran`, `tests.test_solve_regions`, and `tests.test_bake_folders` passed one file at
a time (74 tests). The story tests exercise the fork pool, replay without a pass, invalidation after editing worker code, and refusal
when a child imports an out-of-root module or runs an out-of-root function previously called by the parent.
Next action: commit from a writable worktree index and check that the second identical bake skips both trial passes.
Blockers / unverified: the index is read-only. The ticket stage was saved locally, but the read-only status store refused its event.
No bake or Godot gate ran under this brief.
