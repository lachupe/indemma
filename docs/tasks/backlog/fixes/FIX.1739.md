---
id: "FIX.1739"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "set_arrow writes shape units as every other way offset"}
topic_plan: "self"
fast_check: "test_way_records_contract.py"
deep_check: "landing gate; pictures where a room is named"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "4aa81ade6cd9", "verdict": "land", "check": ["way_models_walk_smoke", "knob_seat_smoke"], "remaining": "lands with its bake; fronts left alone are FIX.1748 and FIX.1749", "source": "storage/topics/bugfixing-1224b/review-independent-1740b.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1225i@9d3116e874"
worktree: "mume3d-bf-1740"
stage_note: "In the joint branch; with Bake maintenance for landing and bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1740", "branch": "fix/bugfixing-joint-1225i@9d3116e874", "started": "2026-12-26T04:32:43Z"}
---

# FIX.1739 — way_records.set_arrow writes room units where every other way offset is in shape units (next bake)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- way_records.set_arrow writes shape units as every other way offset; the ways whose arrow moves are listed.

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

## Independent review 2026-12-25 · f75cd7288906 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: f75cd7288906
- verdict: land
- check: test_way_records_contract.py
- remaining: none
- source: storage/topics/bugfixing-1224b/review-independent-1740.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 5211388e6403 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 5211388e6403
- verdict: land
- check: way_models_walk_smoke, knob_seat_smoke
- remaining: lands with its bake; fronts placed by footprint left to a new ticket
- source: storage/topics/bugfixing-1224b/review-independent-1740b.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 4aa81ade6cd9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4aa81ade6cd9
- verdict: land
- check: way_models_walk_smoke, knob_seat_smoke
- remaining: lands with its bake; fronts left alone are FIX.1748 and FIX.1749
- source: storage/topics/bugfixing-1224b/review-independent-1740b.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
