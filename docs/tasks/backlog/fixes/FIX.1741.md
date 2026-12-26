---
id: "FIX.1741"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "instance_floors_smoke is green with no limit raised"}
topic_plan: "self"
fast_check: "instance_floors_smoke"
deep_check: "landing gate; pictures where a room is named"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "b2b6441f6299", "verdict": "land", "check": ["town_hillside_smoke", "instance_floors_smoke"], "remaining": "pictures of 18155 and 101329", "source": "storage/topics/bugfixing-1224b/review-independent-1741.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1225i@9d3116e874"
worktree: "mume3d-bf-1741"
stage_note: "In the joint branch; with Bake maintenance for landing and bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1741", "branch": "fix/bugfixing-joint-1225i@9d3116e874", "started": "2026-12-26T04:32:27Z"}
---

# FIX.1741 — Red on main: land lies over the drawn floor in Rivendell 18155 (2 cm) and 101329 (15 cm), instance_floors_smoke
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- instance_floors_smoke is green: no land lies over the drawn floor in 18155 and 101329, and no limit was raised for it.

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

## Origin, 2026-12-25

Seen by Bugfixing while checking FIX.711; main @ 2c724ad95f fails alone (storage/rented/results/main-1225-144214-2713031). Capture rooms are 18155 and 101329. Not taken by Bugfixing.

## Independent review 2026-12-25 · b2b6441f6299 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b2b6441f6299
- verdict: land
- check: town_hillside_smoke, instance_floors_smoke
- remaining: pictures of 18155 and 101329
- source: storage/topics/bugfixing-1224b/review-independent-1741.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
