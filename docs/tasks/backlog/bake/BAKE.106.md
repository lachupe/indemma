---
id: "BAKE.106"
kind: "bake"
status: "done"
priority: "P2"
area: "perf"
renamed_from: ["PERF.171"]
owner: "unassigned"
topic_plan: "self"
deep_check: "The pools' lines in the logs of the next bake that computes the land, against worker-peaks.json before it"
verification: {"measurement": "In the next release bakes edges gets two workers where about 10 GB are available, no listed pool is planned beyond free memory less the reserve, and each forked pool's line names items, workers, seconds and a worker's peak"}
fast_check: "test_piece_runner: a step without a run starts with two workers or one, the largest of the last three full runs counts, a small run lowers nothing, parts never fall, own swapped pages count, a damaged entry stops nothing; test_runner_reads"
implementers: ["agent adec6f9f"]
review: {"reviewer": "review agent aed3f3b9, second look", "model": "Opus", "day": "2026-12-23", "sha": "544d8b45af", "verdict": "land", "check": ["test_piece_runner.py"], "measured": "edges workers at 12 GB free 1 before, 2 after, by calculation; no bake measured", "remaining": "pools in a step's own process print no line; seconds in a real bake", "source": "<storage>/bake-review-1221/checks/morning/REVIEW-106.md", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04"}
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.106 — The bake pools' memory record only grows and counts memory that is not the worker's own: a pool that got one worker keeps one
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Where are the bottlenecks and how to speed them up, resolve radically?" and "Code spaghetti
and rewrites, bugs - what do we have to fix?" Found by the review of BAKE.165 (pool memory) and by the reading of step 3.
Outcome: the number that sizes a bake pool is what one worker really needs, and it falls again when the code needs less. Today `bake-pools/worker-peaks.json`
keeps the largest number ever noted, and `pool_size.workers_for()` divides the free memory by it (times 1.15). Three faults:

1. *It never falls.* side_land stands at 5,737 MB from before PERF.165, so it gets one worker: in the three bakes of 2026-12-21 that graded all ways its clock
   says x1.1 cores. The planes tiles fork from the same process and need 973 MB. edges stands at 4,465 MB and gets 4 workers.
2. *Pages swapped out count as the worker's own.* They leave the Shared_* lines of `smaps_rollup` but stay in the high-water mark. A bake on this machine does
   swap. Tried: 150 of 150 MB noted though nobody wrote anything; with `Shared_* + Swap - SwapPss` 39 MB in the same run.
3. *A pool of one worker counts what its parent wrote since the fork*, because nobody else holds the old pages: 202 MB for 200. True for that one worker, wrong
   as the price of each further one. It meets the `isolate` pools and every pool the memory rule cuts to one.

Nothing prints a pool's number but step 3 (edges), so nobody sees any of this in a bake's log.

Scope: `bake/shared/pool_size.py` and its tests. Not in scope: `bake/shared/piece_runner.py` (in the code key of most steps: a change wakes them all); the vote on
the wall style that makes a worker of edges large (`<storage>/bake-review-1221/steps/3.md`).
Depends on: BAKE.165. Related: PERF.2 (the slot ledger holds the pools' promises).
Constraints: ADR 0324 (the runner decides no output), ADR 0140 (workers do not bake). Too small a number is the dangerous side: this machine ran out of memory on
2026-11-07 and 2026-12-01. No entry is deleted by hand; edges, frame_storeys and rooms stand three to five times over their floors.

Fact and owner: none decided; the memory rule stays `pool_size.workers_for()`.

## Acceptance

- A pool's number holds neither swapped-out shared pages nor pages the parent wrote, for any number of workers.
- An entry falls when full runs of the pool need less, and never below what the largest of its recent full runs needed. A run with few items does not lower it.
- Each pool's line in the step's log says items, workers, seconds and a worker's peak.
- Values are the same for any worker count, and no step is redone because of the change.

## Validation

`test_piece_runner`, `test_runner_reads`. Scripts that show each fault: `<storage>/bake-review-1221/checks/review/` `swapped.py`, `one_block.py`, `parent_wrote.py`.

## Decisions and evidence

- Measured by the reviewer on 2026-12-21 and 22, scripts and numbers in `<storage>/bake-review-1221/checks/review/REVIEW-165-166.md` (R1, R2) and `steps/3.md`.
- Proposal, not decided: an entry keeps the numbers of its last full runs with their item counts, and the largest of them counts; a one-worker pool notes nothing.
- Gain, an estimate: about 30 s of the 40 s the grading of all ways still takes after BAKE.165, and 36 s in step 3 once its vote is repaired too.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, a fresh reviewer checks the record (ADR 0371), then fix after BAKE.165 has landed
Blockers / unverified: whether the 5,737 MB hold swap as well is a guess

## Second version 2026-12-23

On perf/bake-106-pool-record-1223 @ 544d8b45af, pushed, not gated and not landed. It replaces the first version (868f8abe06), which its review rejected. - Rule: a pool of real items with a name of its own (FALLING in bake/shared/pool_size.py) is charged the largest worker peak since its third last full run, times 1.15, never under its floor. Full means at least half the items of the largest kept run. Old numbers do not count for these steps. Without a run near the asked size the pool gets at most two workers, and one where two do not fit with the reserve kept. - Every other step keeps the largest number ever: it counts parts or batches, shares its name between passes, or gives no count. frame_storeys is one of them (two passes under one name) and stays at 2,745 MB. - A worker's own swapped pages count. Edges' floor is 3,100 MB (3,048 measured on 4 workers). A damaged entry counts as no record and prints a line. - side_land has no pool any more: since 266fd6a66c it runs in its step's own process, and nothing reads its row of 5,737 MB. The measurement asked for side_land workers and was changed for that reason. - Acceptance line 1 is met on the safe side only: up to one part in n + 1 of the swapped shared pages still counts, and an own page swapped out and read back can count twice. - Acceptance line 3 is met in part: a pool that runs in the step's own process prints no line. Only piece_runner.py could print it, and that file is out of scope. - Simulated at a steady 8, 12, 16 and 20 GB available, edges gets 1; 2; 2 then 3, 3, 3, 4 in turn; 2 then 4 workers, never over the reserve at the measured needs. The swing of one worker at 16 GB remains. - Open: no bake has run with it. The first bake after landing runs each listed step on at most two workers; its cost in time is not measured. A step held at one worker notes nothing and stays there until a bake with more memory.

## Independent review 2026-12-23 · 544d8b45af · review agent aed3f3b9, second look

- reviewer: review agent aed3f3b9, second look
- model: Opus
- day: 2026-12-23
- sha: 544d8b45af
- verdict: land
- check: test_piece_runner.py
- measured: edges workers at 12 GB free 1 before, 2 after, by calculation; no bake measured
- remaining: pools in a step's own process print no line; seconds in a real bake
- source: <storage>/bake-review-1221/checks/morning/REVIEW-106.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Audit 2026-12-30

Done: 544d8b45af on main, BAKE.198 built on it. Only FALLING entries fall; that was accepted in the second version of this record. <storage>/bake-improve-1230/audit/B.md

## Closing reason 2026-12-31

On main: 544d8b45af. Pool numbers can fall; the edges pool ran on 7 to 12 workers on 30 and 31 December.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
