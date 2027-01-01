---
id: "FIX.2461"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
landed: "71ce84d0715a 2027-01-01"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "3d030a695d", "verdict": "land", "check": ["test_cave_shell_overhead.py"], "source": "<storage>/topics/bugfixing-1230/review-348.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "71ce84d0715a 2027-01-01"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2461 — 9387: a round rock slab stands before the cave wall between two doors, with black strips in the wall behind it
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

31 Dec: found by Bugfixing on a picture of main 2081f0838b taken for FIX.2433 (storage/topics/bugfixing-1230/t2433-zoom.jpg, camera of that ticket). Whether it was there in client 0.6.0 is open: the player's picture shows only the slab's left edge, if at all. Cause being looked for by D4.

## Note 2026-12-31

31 Dec: cause and cure by D4, 7c7f6d72e2 on fix/cave-shell-c-1231: the patches of two closed ways overlap and wall each other off; 49 joint patches in their place, 18 such ways before, 0 after. Needs the bake after today's (7k). Review 348 asked.

## Independent review 2026-12-31 · 3d030a695d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 3d030a695d
- verdict: land
- check: test_cave_shell_overhead.py
- source: <storage>/topics/bugfixing-1230/review-348.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
