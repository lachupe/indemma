---
id: "FIX.1211"
kind: "fix"
status: "parked"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["House kit worker"]
review: {"reviewer": "fresh reviewer, 24 Dec", "day": "2026-12-24", "sha": "63065fc2d7d2", "verdict": "land", "check": ["test_unfound_secret_way_wall.py"], "source": "storage/topics/feat-633/review-43/claude-1221/review-house-tickets-1224.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
track: "House kit track"
---

# FIX.1211 — A kit wall over an unfound secret way: decide between the doorway arch with a cut cover and the plain wall until found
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

Named checks: a new test: test_unfound_secret_way_wall.py (to be written by the fix: a secret way not yet found shows the plain wall, or the arch with a cut cover, as decided, never both).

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

## Capture

Room: unknown, ask the ticket's owner (a room with a kit wall over a secret way not yet found).

## Independent review 2026-12-24 · 63065fc2d7d2 · fresh reviewer, 24 Dec

- reviewer: fresh reviewer, 24 Dec
- day: 2026-12-24
- sha: 63065fc2d7d2
- verdict: land
- check: test_unfound_secret_way_wall.py
- source: storage/topics/feat-633/review-43/claude-1221/review-house-tickets-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Decision 2026-12-30 (the user)

Asked: 'Should an unfound secret door in halls and city walls show plain wall, without its arch, until it is found?' (1 plain wall everywhere, 2 leave the arch with its filled opening in walls that are no houses). The user: 'Keep it simple, at least for now.' Read as 2: nothing changes; houses keep their plain wall (test_unfound_secret_way_wall.py). Parked, not closed, because of 'for now'.
