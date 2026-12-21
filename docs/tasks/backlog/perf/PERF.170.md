---
id: "PERF.170"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Bake"
verification: {"measurement": "The next bake runs its steps with numpy's wish for huge pages off, and the system seconds of steps 5 and 7 stand in their records"}
topic_plan: "self"
fast_check: "A step started through the runner answers that the wish is off, and its user and system seconds are written"
deep_check: "The next bake: user and system seconds of steps 5 and 7, every file the same"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
stage: "in-progress"
branch: "perf/bake-memory-setting-1222"
worktree: "mume3d-bakeslow"
stage_note: "A subsession of the Bake session does it; the Bake session checks"
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bakeslow", "branch": "perf/bake-memory-setting-1222", "started": "2026-12-21T23:56:33Z"}
---

# PERF.170 — The bake's large arrays fight for huge pages: a pass over the land spends 67 of its 77 seconds getting memory
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Where are the bottlenecks and how to speed them up, resolve radically?"
Outcome: whole-grid work in the bake's Python steps spends its time calculating, not getting memory. One environment setting where the steps are started
(`NUMPY_MADVISE_HUGEPAGE=0` beside `PYTHONHASHSEED=0` in `bake/release.sh`), and each step's user and system seconds in its record, so the next such
loss is seen.

Cause: numpy asks the kernel for huge pages for every array of 4 MB or more. The kernel's `defrag` is `madvise`, so each such request tries to join
free memory into large pieces at once, inside the page fault. After days of running the memory is in small pieces and the attempt fails: 36.4 of
38.5 million attempts since the start (94 %), 94 million faults that fell back to small pages. Every new large array pays again, and the land's passes
make a new array for every expression. Without the wish the kernel still gives a huge page where one is free (`enabled` is `always`).

Scope: the environment of the bake's steps, `bake/shared/step_record.py` for the seconds. Not in scope: the machine's own settings (they need root and
change every program), and the C library's allocator, see the evidence.
Depends on: none. Related: PERF.166 (the pass that was measured), PERF.76, PERF.77 (the land's whole-map passes), PERF.151.
Constraints: ADR 0140 (workers do not bake); the same bytes for every file. The setting stays out of `manifest.KNOBS`: it decides no output, so it wakes no step.

Fact and owner: none decided.

## Acceptance

- Every step and worker of a release bake runs with numpy's wish for huge pages off.
- Setting it runs no step again and changes no file.
- The step's log or record names its user and system seconds, workers included.

## Validation

Fast: a test that starts a step through the runner and reads numpy's own answer in it (`numpy._core.multiarray._get_madvise_hugepage()`), and one that the
seconds are written. Deeper: the next bake's user and system seconds of steps 5 and 7.

## Decisions and evidence

Measured 2026-12-21 on the test machine, up for 20 days, load 7 to 15, one process each, on the released land (52.6 million points). Same results and
same bytes in every row.

| Work | as it is: seconds (in the system) | with the setting |
|---|---|---|
| the borders' write of step 5 as it stands on main (`land_mask.write`, 179,690 points) | 77.7 (67.0) | 28.6 (17.5) |
| the same write after PERF.166, whole program | 2.4 (1.6) | 1.0 (0.4) |
| six whole-grid expressions, repeated | 15.4 (10.6); 8.2 and 6.0 in calmer minutes | 2.7 (1.7) |
| bands of 512 rows copied and compared | 9.8 (7.3); 4.1 and 4.7 | 1.9 (1.5) |

- Memory stays the same (1,133 MB). Scripts: `<storage>/bake-review-1221/checks/borders_write.py`, `allocator.py`.
- Not known: how much of a whole step 5 or 7 this is. Only a bake with the seconds logged can say; no estimate is offered.
- A second stage, not proposed yet: `MALLOC_MMAP_MAX_=0` with a high `MALLOC_TRIM_THRESHOLD_` keeps freed arrays in the process and took the grid work to
  1.1 s and the bands to 0.7 s, but a process then holds its largest moment (1,346 MB instead of 1,134 here), and a pool has twelve of them.

## Handoff / resume

Updated: 2026-12-21 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: the measurements above
Next action: refine, then set it; a fresh reviewer checks the record first (ADR 0371)
Blockers / unverified: the gain in a whole step
