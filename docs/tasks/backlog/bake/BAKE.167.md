---
id: "BAKE.167"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.170"]
owner: "unassigned"
verification: {"measurement": "The next bake runs its steps with numpy's wish for huge pages off, and the system seconds of steps 5 and 7 stand in their records"}
topic_plan: "self"
fast_check: "A step started through the runner answers that the wish is off, and its user and system seconds are written"
deep_check: "The next bake: user and system seconds of steps 5 and 7, every file the same"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
landed: "ab09a0b14442 2026-12-22"
landed_work: "ab09a0b14442"
review: {"reviewer": "a fresh review agent (REVIEW-170)", "day": "2026-12-22", "sha": "ab09a0b144", "verdict": "land", "check": ["test_step_folders.py"], "measured": "one pass over the land: 77.7 s before, 28.6 s after", "remaining": "the gain of a whole step 5 and 7, read from the step seconds of the next bake", "source": "<storage>/bake-review-1221/checks/review/REVIEW-170.md", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1", "landed": "ab09a0b14442 2026-12-22"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.167 — The bake's large arrays fight for huge pages: a pass over the land spends 67 of its 77 seconds getting memory
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Where are the bottlenecks and how to speed them up, resolve radically?"
Outcome: whole-grid work in the bake's Python steps spends its time calculating, not getting memory. One environment setting where the steps are started
(`NUMPY_MADVISE_HUGEPAGE=0` beside the hash seed's pin in `bake/shared/step_record.py`), and each step's user and system seconds as the last line of
its log, so the next such loss is seen.

Cause: numpy asks the kernel for huge pages for every array of 4 MB or more. The kernel's `defrag` is `madvise`, so each such request tries to join
free memory into large pieces at once, inside the page fault. After days of running the memory is in small pieces and the attempt fails: 36.4 of
38.5 million attempts since the start (94 %), 94 million faults that fell back to small pages. Every new large array pays again, and the land's passes
make a new array for every expression. Without the wish the kernel still gives a huge page where one is free (`enabled` is `always`).

Scope: `bake/shared/step_record.py`, for the setting and for the seconds. Not in scope: the machine's own settings (they need root and
change every program), and the C library's allocator, see the evidence.
Depends on: none. Related: BAKE.166 (the pass that was measured), BAKE.108, BAKE.164 (the land's whole-map passes), BAKE.118.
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
| the same write after BAKE.166, whole program | 2.4 (1.6) | 1.0 (0.4) |
| six whole-grid expressions, repeated | 15.4 (10.6); 8.2 and 6.0 in calmer minutes | 2.7 (1.7) |
| bands of 512 rows copied and compared | 9.8 (7.3); 4.1 and 4.7 | 1.9 (1.5) |

- Where the setting stands (corrected 2026-12-22; the record first named `bake/release.sh`): `bake/release.sh` does not start every step, since
  `python3 -m bake.step_folders try` (the edges preview, the baseline, a step tried by hand) starts them without it. The launcher
  `bake/shared/step_record.py` runs every step with a Python entry (all but 11 place and 12 store push), however the bake was started, and it sets the
  variable before anything imports numpy; workers and child processes inherit it. The short checks `bake/release.sh` makes between the steps do not get it.
  The world bake run directly (`bake/baseline.sh`, `tools/height_quick_world.sh`) does not pass through the launcher and is no release.
- Where the seconds stand: a step's wall seconds are `ran_s` in its `done.json`, written by `bake/step_folders.py`. That file is in the code
  record of step 9 (the manifest), so a change to it runs step 9 again. The launcher is in no step's record, so the seconds go to the step's log,
  which is kept with the last five bakes. A child counts once its parent has waited for it; the bake's pools are waited for before a step ends.
- Memory stays the same (1,133 MB). Scripts: `<storage>/bake-review-1221/checks/borders_write.py`, `allocator.py`.
- Not known: how much of a whole step 5 or 7 this is. Only a bake with the seconds logged can say; no estimate is offered.
- A second stage, not proposed yet: `MALLOC_MMAP_MAX_=0` with a high `MALLOC_TRIM_THRESHOLD_` keeps freed arrays in the process and took the grid work to
  1.1 s and the bands to 0.7 s, but a process then holds its largest moment (1,346 MB instead of 1,134 here), and a pool has twelve of them.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: `perf/bake-memory-setting-1222` @ ab09a0b144
Implemented: the setting and the seconds line in `bake/shared/step_record.py`; not landed
Validation: landing gate passed on that commit (170 s, no bake needed); `tests/test_step_folders.py` (the step, its forked worker and its child answer that the
wish is off; the log's seconds hold the workers'). A fresh reviewer: land, four small remarks, none needed before (`<storage>/bake-review-1221/checks/review/REVIEW-170.md`).
No bake run.
Next action: land; after the next bake that runs steps 5 and 7, read the seconds in their logs. A step taken over from an earlier run has none.
Blockers / unverified: the gain in a whole step. On a freshly started machine, where huge pages are free, steps 5 and 7 could lose a little by it: compare their user seconds
Left for the next change of these files: the sentence in `docs/current/bake-pipeline.md` says "every step" where it means a Python step that ran, and the second
new test would not notice one of two workers missing from the seconds.

## Independent review 2026-12-22 · ab09a0b144 · a fresh review agent (REVIEW-170)

- reviewer: a fresh review agent (REVIEW-170)
- day: 2026-12-22
- sha: ab09a0b144
- verdict: land
- check: test_step_folders.py
- measured: one pass over the land: 77.7 s before, 28.6 s after
- remaining: the gain of a whole step 5 and 7, read from the step seconds of the next bake
- source: <storage>/bake-review-1221/checks/review/REVIEW-170.md
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
