---
id: "FIX.1526"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["House kit"]
review: {"reviewer": "claude-1221", "day": "2026-12-25", "sha": "75eaca60e2", "verdict": "land", "check": ["test_broken_roofs.py"], "source": "storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1526 — A house whose text says its roof has fallen in stands under a whole roof (Fornost 18841, 3858, 3859)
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

## Note 2026-12-22

On the package after tonight's since 2026-12-22: 18841 loses its whole roof; 118615 keeps its (caved in slightly). Still open: 3858 and 3859 (nothing stands over them today), and rooms with a lid whose words are not caught: 9168 entire ceiling collapsed, 14410 roof having fallen away, 825 half of the roof is missing, 106417 partly collapsed.

## Rooms to look at

Capture rooms: 3858, 3859, 9168, 14410, 825, 106417

## Reserved 2026-12-24

House kit takes this ticket (agreed with Laptop Stabilization and Mapedits on the board, 2026-12-24). Work starts after the cities package feat/house-kit-all-1223 has landed; please do not start it elsewhere.

## Independent review 2026-12-24 · b0bf5cc589 · agent a669954669be1d1bd

- reviewer: agent a669954669be1d1bd
- day: 2026-12-24
- sha: b0bf5cc589
- verdict: land
- check: test_broken_roofs.py
- remaining: 106417 remains of the ceiling: FIX.1670
- source: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Independent review 2026-12-25 · 75eaca60e2 · claude-1221

- reviewer: claude-1221
- day: 2026-12-25
- sha: 75eaca60e2
- verdict: land
- check: test_broken_roofs.py
- source: storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
