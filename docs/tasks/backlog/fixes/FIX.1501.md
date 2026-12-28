---
id: "FIX.1501"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No gable in Bree or Fornost passes into a neighbour's room one storey up"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Rooms to look at not decided"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "b999788368f0 2026-12-25"
landed_work: "103a4ca85370"
review: {"reviewer": "claude-1221", "day": "2026-12-25", "sha": "75eaca60e2", "verdict": "land", "check": ["test_past_walls.py"], "source": "storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "landed": "b999788368f0 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1501 — Gables in Bree and Fornost pass into a neighbour's room one storey up
## Goal and scope

Request: Title of the ticket; no further notes.
Outcome: A gable in Bree and in Fornost no longer passes into a neighbour's room one storey up. Which rooms, and whether the gable is cut or the roof moved: not decided.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In Bree and Fornost no gable stands inside the neighbouring room one storey up; rooms to look at: not decided.

## Validation

Tests: not named, not decided. Capture rooms: not decided in the ticket.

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

## Independent review 2026-12-25 · 75eaca60e2 · claude-1221

- reviewer: claude-1221
- day: 2026-12-25
- sha: 75eaca60e2
- verdict: land
- check: test_past_walls.py
- source: storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
