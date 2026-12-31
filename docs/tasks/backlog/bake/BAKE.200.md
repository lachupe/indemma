---
id: "BAKE.200"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "a trial bake with 1 and with 2 steps at once gives equal files and pieces and the 2 run is about 260 s shorter"}
topic_plan: "self"
fast_check: "tests/test_step_schedule.py, tests/test_step_folders.py, tests/test_bake_recipe.py"
deep_check: "a full trial bake with 1 and with 2 on a free machine, outputs compared"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "5ba03c43a5f5 2026-12-26"
landed_work: "33cf65ad5fd2"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.200 — The bake runs its 45 steps one after another: two at once, by their declared inputs, save about 260 seconds
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: the release bake starts a step as soon as every step whose files or pieces it reads is done, at most two steps at once. The output is byte for byte the same.
Out of scope: splitting a step, a new cache, a finer key.
Depends on: none.
Constraints: ADR 0314 and 0355 (a step's folder, its declared reads and writes, its done record), ADR 0324 (counts decide no output), the memory rule (`pool_size`, the slot ledger).

Fact and owner: the order of the steps stays in `bake/recipe.py`; what a step waits for is derived from `Code.reads` and `Code.writes`, never written a second time.

## Acceptance

- One function returns, for each step, the earlier steps it waits for: the producers of the files it reads and the writers of the piece kinds it reads, of the kinds it writes too (two writers of one kind never overlap). Steps 9, 10, 11 and 12 keep their places after all they stand on.
- The number of steps at once is a machine.conf value, 2 on arch, 1 gives today's bake.
- The folder rule stays as strict as it can: what a step running at the same time changes in its own folder, and the kinds that one declares, are no fault of this step and do not enter its `done.json`. A step's own undeclared writes are still found.
- A failed step stops the bake as today: no new step starts, the running one is stopped, the failure's report names the right step, and a resumed bake keeps what is done.
- `--from`, `--manual`, `--dry-run`, `--no-verify`, `--cold`, the look-ahead run of a merge and the package's progress lines work as before. A step's lines are never mixed with another's.
- The same map gives equal files and pieces with 1 and with 2.

## Validation

Fast: tests on a made-up recipe (order, overlap, a failure while another runs, an undeclared write beside a running step, resume), tests/test_step_folders.py, tests/test_bake_recipe.py.
Deeper: a full trial bake with 1 and with 2 on a free machine, all outputs compared; peak memory of the two pools together.

## Decisions and evidence

Simulated from the wall and processor seconds of real bakes and today's declarations (<storage>/bake-review-1221/checks/step-dag.py; steps share 12 threads):

| Bake | One after another | 2 at once | 3 at once |
|---|---|---|---|
| nb1225 | 1,799 s | 1,532 s | 1,532 s |
| nb1225 with BAKE.190's faster room tiles (assumed 110 s) | 1,582 s | 1,321 s | 1,315 s |
| nb1233 with the same | 875 s | 621 s | 622 s |

The gain comes from the verify steps, 6w beside 7, 8f beside 8t, 8tp beside 8u and other steps that use one core for long.
The simulation knows nothing of memory: a second pool may get fewer workers than it has alone.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: perf/200-steps-at-once-1225 @ dfef0e5a7b2a6e079b0f026b6cb2b3d3f9aa8e97 (holds BAKE.198, BAKE.199 and main of 19:25)
Implemented: the scheduler, the folder rule beside a running step, one lock around pool sizing; `BAKE_STEPS`, 1 by default
Validation: fast tests on this commit; no real bake with 1 or 2
Review: independent, 2026-12-25 (<storage>/bake-review-1221/review-200.md): land with 1; with 2 after fixes. Fixed: the look-ahead runs an earlier step the red one overtook; pools are sized under the lock that decides a Godot start. Accepted: a write by shell, C or Godot code into the neighbour's folder goes unseen with 2; two Godot steps cannot be told apart in a slot refusal
Wakes: nearly every step once, for bake/shared/piece_runner.py changed; so it goes into a bake that is a full one anyway
Next action: the coordinator lands it with BAKE_STEPS unset (1); a full trial bake with 1 and with 2 on a free machine, compared; only then BAKE_STEPS=2 in the machine.conf of arch
Blockers / unverified: the full comparison needs a free machine

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

## Note 2026-12-31

31 December: BAKE_STEPS=2 is set in arch's machine.conf without the trial this ticket asked for. The user, 2026-12-31: "No trials, do and see how it performs in the next bake." The scheduler's tests pass on main 7905a77fa8 (188 with the folder and recipe tests). To look at after the next full bake: wall time against 2,252 s (bake1231b), the peak memory, every verify step. Back to one step at once: remove the line BAKE_STEPS=2.
