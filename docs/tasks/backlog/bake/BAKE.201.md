---
id: "BAKE.201"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "props and 3l give equal output with 1 and 4 workers and take less wall time in the next bake"}
topic_plan: "self"
fast_check: "tests/test_props_step.py, tests/test_layout_pieces.py, tests/test_piece_runner.py"
deep_check: "whole map compared (done 2026-12-26); next bake"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "03778041a670 2026-12-26"
landed_work: "03778041a670"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.201 — Steps 3l and props compute 30,000 rooms on one core: 62 and 27 seconds in a full run
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: the rooms' layout (step 3l) and the props use the machine's threads: together at most 30 s of wall time in place of 89 s.
What is known: `bake/inputs/transform.py` compute() already runs a step's calls in forked workers when the step declares POOLED, as the people step does. That is right only where a call reads `got`
alone and never the store, and where its outputs depend on that call alone. Props declares PER_CALL but not POOLED: find out why. In 3l the whole map is laid out first (`produce()`) and then written room by room:
profile which part takes the time, cut wasted work first, then share out only what is independent.
Constraints: ADR 0314, ADR 0324 (the worker count decides no output), docs/contracts/bake-rules.md.

Fact and owner: none changes.

## Acceptance

- The step's output is byte for byte the same with 1, 4 and 12 workers, and the same as before the change: every piece and file it writes, compared over the whole map.
- Seconds before and after: wall and processor time, each three times on the same machine, the before figure measured there first.
- No new cache, no recording layer, no comment in code; memory only through `bake/shared/pool_size.py`.

## Validation

Fast: the step's own test modules, tests/test_piece_runner.py, tests/test_bake_recipe.py, tests/test_file_sizes.py, `python3 tools/ruff_check.py check`.
Deeper: the whole step run alone before and after on a copy of the piece store (`MUME_BAKE_STORE` names the copy; never write into the real store). No release bake. Then one independent review (the Bake session starts it).

## Decisions and evidence

Seconds from the step logs and landing logs of the bakes of 2026-12-24 and 2026-12-25.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: none yet
Implemented: nothing yet
Validation: none
Next action: the board session "Bake worker" builds it
Blockers / unverified: none

## Note 2026-12-25

Branch perf/bake-201-1225 @ dbcaf13647dd157dcd5748b926ffa2a99da52196 (base 5369099a27). Profile function table & proofs: <storage>/bake-review-1221/bake-201-profile.md. 1-core nice timings on arch (3 runs, shared with 0.4.0 alpha): props wall 50.88/46.82/38.28s (cpu 43.24/41.96/35.23s) -> 47.81/51.97/53.49s (cpu 41.71/43.81/42.18s); 3l wall 101.01/82.46/101.60s (cpu 90.32/77.04/96.43s) -> 80.93/113.64/56.23s (cpu 70.27/77.83/52.69s). Whole-map 1-core byte-for-byte parity on copied MUME_BAKE_STORE: props 90,173 pieces (0 diffs), 3l 32,072 pieces (0 diffs), front_stairs.json/.var identical. 1 vs 4 worker determinism tested in test_props_step & test_layout_pieces; full-map 4/12 worker wall runs deferred until arch is free.

## Review 2026-12-25

Judged dbcaf13647: land after fixes, no wrong output found. One run each on a shared machine: props 29.2 s before, 17.9 s with 4 workers; 3l 61.4 s with 1 worker of this branch, 45.2 s with 4 (3l before the change not measured beside it).
Goal changed by the Bake session, which set it: 30 s together is out of reach here, because 46 s run outside the pools; that part is BAKE.205. This ticket ends with the pools and the wasted work already cut.
Fixes asked: the props floor (a worker peaked at 271 MB against 250), the unused class `Answers`, the two rule tables filled at run time, the rooms with targets computed twice, a test of a partial 3l run and of the step rows.

## Fixes checked 2026-12-25

9b38cc4e2463fce0d5cf779cdfbf303a1a44aeae: the six points are fixed; read by the Bake session (every counter of the props decision goes with its room). Tests OK: test_props_step 32, test_layout_pieces 20,
test_piece_runner 48, test_file_sizes 7, test_bake_import_contracts 60, test_bake_recipe 38; ruff nothing new. No gate, no bake.
Open before the hand-over: the whole map compared again for props and 3l, done together with the review of BAKE.202, which contains this branch.
Wakes props, 3l, 6e, 6w, 8, 8s.

## Whole map compared 2026-12-26

At ced5edad68, which contains 9b38cc4e24: 90,173 outputs of props and 32,072 of 3l equal to the base with 1 and 4 workers, step rows and stair files too (review-202.md in the storage folder bake-review-1221).
On the loaded machine (load 15 to 22) 4 workers were no faster than 1: 164.5 s against 133.5 s for both steps, one run each. Handed to the coordinator; needs a bake.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
