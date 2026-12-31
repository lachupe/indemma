---
id: "BAKE.183"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["worker of Bake session, repair agent ae355d75"]
review: {"reviewer": "review agent aeb8cdf4; repair by ad986c13", "model": "Opus", "day": "2026-12-23", "sha": "035a4d331c", "verdict": "land", "check": ["test_way_trace.py", "test_way_seat.py"], "measured": "6w+8s 625 s in the kept bake; about 150 s by the author outside a bake with 2 workers, not in a bake", "remaining": "narrowing on a code change is not built; seconds in a real bake", "source": "<storage>/bake-review-1221/checks/morning/REVIEW-183.md", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04"}
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.183 — Way ends are decided only for the rooms an edit or a code change touches: steps 6w and 8s decided all 30,057 rooms twice in bake2, 627 s, 0 changed
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Acceptance as built, branch perf/bake-183-way-ends-1223

1. The way ends of steps 6w and 8s are still decided for every room the step wakes for (all 30,057 rooms after a code change); only the speed changed. 2. A layout holds each land height it was asked, and the points the kept reads name are sampled together (LandLayout.sample()). 3. The rooms to decide run on the bake's pool, pool name way_ends, 700 MB a worker. 4. A whole run does not read the kept reads (way_trace.kept_of), so kept reads of an older shape cannot stop it; a partial run over a malformed record still fails loudly. 5. The pool lines go through the caller's say. 6. NOT BUILT: narrowing on a code change. The title's 'only for the rooms an edit or a code change touches' is not true of a code change: all 30,057 rooms are still decided, only faster. The title could not be changed with task_index.py (no retitle command), so it stands here as written and this note corrects it. A record of the code a room ran, by function, and a record of the deciding apart from the layout's are described in the author's notes as not built (about 150 lines and a proof per field; gain about 25 to 30 s a step after a layout code change). Steps 3l, 6e and 8 also wake once on the first bake after this branch because land_layout.py is in their code records (with 6w and 8s): 3l (70.6 s in the kept run), 6e (39.4 s) and 8 (101.5 s) run once more (review finding 2). pool_size.py is in no step's record and wakes nothing.

## Validation as done, branch perf/bake-183-way-ends-1223

Tests, no bake and no Godot: tests.test_way_trace, tests.test_way_seat (a whole run over kept reads without checked, or with a token land_at:1.0;2.0, equals a fresh run, in 6w and in 8s; seen failing on the earlier code; a partial run over a malformed record still raises KeyError; sample taken out of units or of kept_of, the batching taken out of LandLayout._heights_at, and the pool taken out of way_trace.units each fail a test by counting calls), plus tests.test_ground_ways, test_bake_folders, test_bake_recipe, test_step_folders, test_fact_owners. Measured by the author, not repeated: on the kept run 20261223-105723-world, all 30,057 rooms decided, the two steps together took about 150 s outside a bake with 2 workers (6w 321 s and 8s 306 s before, 627 s together); about 75 s together when no room or a few are decided. That is the author's measurement, not a measurement of a bake, and the reviewer did not repeat it. Equal bytes: on the same store the old and new code put the same pieces (6w 34,469 the same, 8s 34,383 the same, 0 changed). Not checked: the speed in a bake, peak memory in a bake, the gate. Still open: more than one worker is not guarded by a test; the tests count calls to the pool, and that the pool forks is guarded only by the existing test that 1 and 3 workers put equal pieces.

## Name change

The helper way_trace.units() was renamed way_trace.decided_on_pool(): the registry's room.transform row names any function called units in a copy (tests.test_fact_owners).

## Independent review 2026-12-23 · 035a4d331c · review agent aeb8cdf4; repair by ad986c13

- reviewer: review agent aeb8cdf4; repair by ad986c13
- model: Opus
- day: 2026-12-23
- sha: 035a4d331c
- verdict: land
- check: test_way_trace.py, test_way_seat.py
- measured: 6w+8s 625 s in the kept bake; about 150 s by the author outside a bake with 2 workers, not in a bake
- remaining: narrowing on a code change is not built; seconds in a real bake
- source: <storage>/bake-review-1221/checks/morning/REVIEW-183.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Audit 2026-12-30

Edits are met: 6w and 8s decided 24 of 30057 rooms in the kept wide1230 bake. Not built: after a change of the layout code all 30057 rooms are decided, about 19 s wall per step on 12 workers. Recommended to close without that part, since a room wrongly left out would keep an old way in silence.

## Closing reason 2026-12-31

Met for edits: 24 of 30,057 rooms decided after an edit (audit of wide1230). Narrowing after a code change is dropped: a room wrongly left out would keep an old way unnoticed.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
