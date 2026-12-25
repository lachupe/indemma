---
id: "FIX.1660"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "98679 south reads a stone wall, east and west hedges"}
topic_plan: "self"
fast_check: "a rule test of side_sentences"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1660"]
landed: "d9f5a107d573 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "fresh reviewer FIX.1660", "day": "2026-12-24", "sha": "d9f5a107d573", "verdict": "land", "check": ["test_coarse_bodies.py", "test_side_hand.py"], "source": "storage/topics/bugfixing-1223/review-1660.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "d9f5a107d573 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1660 — A sentence about two sides without a comma gives each side the other's words: 98679 south gets a hedge where the words say a stone wall
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: Each side of a room gets only the words said about it, also where one sentence speaks of two sides without a comma.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 98679 south gets the stone wall of its words, east and west the hazel hedges.
- Every side of the map whose words change is listed with the sentence, before and after; none loses words that are its own.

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

## Found 2026-12-24 (FIX.1456)

98679: "The way further south is blocked by a grey wall of fine set stones and to the east and west long rows of dense planted hazel bushes form impassable hedges." bake/coarse_plan/plan_world.py side_sentences() splits only at ; and at comma + and/but/while, and at while, so the whole sentence becomes the south's words and the east's and west's; bake/side_pieces/side_compose.py words_of() then gives the south hedge words next to the wall words. Proposed: also split at "and" before a direction ("and to the east"). First count how many rooms' sides change over the whole map, with their words; a list of two directions ("to the east and west") must not be split. Evidence: storage/topics/bugfixing-1223/b6-1456-findings.md.

## Independent review 2026-12-24 · d9f5a107d573 · fresh reviewer FIX.1660

- reviewer: fresh reviewer FIX.1660
- day: 2026-12-24
- sha: d9f5a107d573
- verdict: land
- check: test_coarse_bodies.py, test_side_hand.py
- source: storage/topics/bugfixing-1223/review-1660.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Finished for the next bake, in the joint branch fix/bugfixing-bake-b-1224. Composed over 76816 edges one main piece changes: 98679 south | 98690 north from hedgerow to drystone wall; 225 side word sets in 94 rooms change without a new piece (full list: <storage>/topics/bugfixing-1223/review-1660.md). Red proof: probe e7fb211c59, 71 tests, 2 failures and 1 error with the old code. After the bake look at 98679 south and east, 98690 north. Left as they are: two older splitters with their own rules, bake/planes/barrier_words.py:71 and tools/relief_read.py:400.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
