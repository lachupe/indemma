---
id: "FIX.2484"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "d0fce6ff33a3 2027-01-01"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "d0fce6ff33a3", "verdict": "land", "check": ["test_land_mask.py"], "source": "<storage>/topics/bugfixing-1230/review-363.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "d0fce6ff33a3 2027-01-01"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2484 — Three bake passes write the land through a raw mask (test_land_mask is red on main)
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

## Note 2026-12-31

Found 31 Dec by Bugfixing: tests.test_land_mask on main a293b5b009 counts raw writes over the ceiling 0 in bake/side_pieces/side_frames.py:233 (since 26 Dec), bake/water/bank_backs.py:187 and :203, bake/water/bridges_under.py:239. The fourth, bake/planes/small_seats.py, is cured on fix/land-bake-b-1231 @ e311c84bb1. Each should go through bake/shared/land_mask.py write(); bake code, so for the next planned bake; the ceiling is not to be raised. Nothing seen by the player is known.

## Note 2026-12-31

Cured on the next-bake branch fix/land-bake-b-1231 @ d0fce6ff33; same land as before on 600 made pieces; review 363 asked.

## Independent review 2026-12-31 · d0fce6ff33a3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: d0fce6ff33a3
- verdict: land
- check: test_land_mask.py
- source: <storage>/topics/bugfixing-1230/review-363.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
