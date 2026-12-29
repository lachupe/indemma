---
id: "FIX.2241"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
review: {"reviewer": "indemma-reviewer a0cd3d0ace7452482", "model": "opus", "day": "2026-12-29", "sha": "6d5cfbd46989", "verdict": "land", "check": ["room_steps_smoke"], "remaining": "the user confirms that Shift and W walk on their own machine: the cause is likely, not proven", "source": "<storage>/topics/chasm-light/keys-review.md", "topic": {}, "recorded_by": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"}
---

# FIX.2241 — Shift stepping gives way to a player's own Shift+letter binding and refuses without a word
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

## Request and findings 2026-12-29

The user, 2026-12-29, release 0.5.1, switch on, Observatory in Rivendell (8058): "I enabled it, but it still does not work"; "It says not connected to the mapper"; "I am in a room with only exit D, shift + W doesnt move me"; "But the whole idea was to walk freely, around the room, as in normal fps game or so". Measured: in 8058 the walk itself works, 8.0 units in all eight directions, nothing refused (probe/room-steps-1229). So the press does not reach it. Likely, not proven on the user machine: RoomSteps.takes() gave way to a player binding on Shift+letter, whose line then went out and answered "Not connected to MMapper." Changed: with the switch on Shift with W A S D always walks, and a refusal says why.

## Independent review 2026-12-29 · 6d5cfbd46989 · indemma-reviewer a0cd3d0ace7452482

- reviewer: indemma-reviewer a0cd3d0ace7452482
- model: opus
- day: 2026-12-29
- sha: 6d5cfbd46989
- verdict: land
- check: room_steps_smoke
- remaining: the user confirms that Shift and W walk on their own machine: the cause is likely, not proven
- source: <storage>/topics/chasm-light/keys-review.md
- recorded_by: ecfab2e5-2453-5c19-84f4-d6d3b7ae532a
