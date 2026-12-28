---
id: "BAKE.197"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"test": "warm_kinds_smoke passes in about a third of its former time and the gate still starts it for all it did"}
topic_plan: "self"
fast_check: "tests/warm_kinds_smoke.gd, tests/test_gate_lists.py, tests/test_warm_declared.py"
deep_check: "quick gate at landing"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "476ff28f9e50 2026-12-26"
landed_work: "476ff28f9e50"
proven: "b95a23abeb00 2026-12-26 test_tools_conventions.py"
proof_landing: "476ff28f9e50 2026-12-26"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.197 — warm_kinds_smoke takes 80 seconds and ran 868 times in two weeks, more machine time than any other test
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: warm_kinds_smoke makes its checks in at most 20 s, or is asked only by a change that can move its answer.
Measured: 80 s in .git/test-durations and 868 gate runs in two weeks, about 19 machine hours, more than any other test; red nine times.
It makes the census of every figure, catalogue and owner anew and compares it with data/render/warm_kinds.json. Look first at where the 80 s go (a time per part of
tools/warm_kinds_census.gd), then at which changes pick it (tools/gate_lists.py ASSETS_RE, tools/pick_tests.py).
Constraints: a wrong or stale warm_kinds.json must still be red before it lands: a missed kind is a hitch in the game. A narrower choice of changes needs the
nine reds of the last two weeks as proof: each would still have been asked.

Fact and owner: none changes.

## Acceptance

- Seconds by part before and after, three runs each; the hours it would have cost over the same 868 runs.
- The nine red runs named, and each still caught.
- No check of the test is lost.

## Validation

The changed modules or smokes themselves, tests/test_tools_conventions.py, python3 tools/ruff_check.py check. No bake. Then one independent review (the Bake session starts it).

## Handoff / resume

Filed 2026-12-25 by the Bake session for the board session "bake worker".

## Note 2026-12-25

Branch perf/bake-197-1225 @ e1c5b873fd33c9f9caa18e64187e5ab432188680 (base 7f443584cd). Report & 9 red runs proof: <storage>/bake-review-1221/bake-197-report.md. 3x uncached warm_kinds_smoke on vast-9950x: main 92/116/106s wall (med 106s) -> branch 34/29/33s wall (med 33s, 3.21x faster; census 19.92/16.03/17.65s: figures 1.53/1.40/1.37s, catalogues 5.33/5.04/5.00s, owners 13.03/9.57/11.25s, put_over 0.03/0.02/0.03s, walked 0.00s; 3/3 PASS, 28 checks). Dedicated warm_kinds,shader gate scope catches 9/9 red runs and skips 22.7% of unrelated gate runs (671 vs 868 runs; 868x104.7s=25.24h -> 671x32.0s=5.96h, -76.4%).

## Review 2026-12-25

Judged e1c5b873fd: land after fixes. The faster census loses no kind by reading; the reviewer ran no Godot. The narrower gate scope misses helpers the owners build from and is to be as wide as before
(the Bake session's decision: the faster smoke brings the seconds, a skipped run can hide a red). Also asked: an unloadable model fails, inherited warm_drawn, the logs of the timings.

## Fixes checked 2026-12-25

476ff28f9e50e10b6d2a008b1c1054d77651e9df: the five points are fixed, the gate scope is at least as wide as before. warm_kinds_smoke passed on the rented machine on this SHA in 43 s (one run; the commit before it 34, 29, 33 s; main 92, 116, 106 s).
Handed to the coordinator. No full gate.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
