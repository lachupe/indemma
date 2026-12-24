---
id: "FIX.1592"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["House kit worker"]
review: {"reviewer": "fresh reviewer, 24 Dec", "day": "2026-12-24", "sha": "63065fc2d7d2", "verdict": "land", "check": ["test_town_roads.py"], "source": "storage/topics/feat-633/review-43/claude-1221/review-house-tickets-1224.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
track: "House kit track"
---

# FIX.1592 — Tharbad: the road north of 11603 stops short of the town, because the map does not flag that way as a road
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

## Found, 2026-12-23

Found by FIX.1591 (Bree's roads run into the town). 11603 north into Tharbad has no ROAD flag on the map; only a hand's 'trodden' marks it, and the road paint does not read that, so the rule of FIX.1591 does not reach it. Details: storage/topics/bree-finish/1223/road-into-bree.md and road-into-bree-review.md.

## Independent review 2026-12-24 · 63065fc2d7d2 · fresh reviewer, 24 Dec

- reviewer: fresh reviewer, 24 Dec
- day: 2026-12-24
- sha: 63065fc2d7d2
- verdict: land
- check: test_town_roads.py
- source: storage/topics/feat-633/review-43/claude-1221/review-house-tickets-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Capture rooms (House kit, 2026-12-24)

Capture rooms: 11603
