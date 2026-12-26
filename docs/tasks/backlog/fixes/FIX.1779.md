---
id: "FIX.1779"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "whole-map count of rooms that name a lying tree and draw none"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "prop_footprint_smoke"
stage: "in-progress"
branch: "fix/1779-lying-trees-1226"
worktree: "mume3d-bf-1779"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1779", "branch": "fix/1779-lying-trees-1226", "started": "2026-12-26T06:16:26Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "393b447b98ed", "verdict": "land", "check": ["test_desolation.py"], "remaining": "landing; bake (props, then 7c); look at 11741 106343 106600 17143 21229 and the four burned rooms", "source": "storage/topics/bugfixing-1224b/review-independent-1779.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1779 — 58 rooms outside burned land name a lying tree in their words and draw none
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Each room whose words lay a fallen tree or log on the ground draws one; a denial ('no fallen trees') draws none.
- No lying tree across a way or under the figure.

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

## Decisions and evidence

2026-12-26, found while curing FIX.1473 by its lying-tree pattern over the whole map; the rooms' words were read by the worker, not by me. The list of 63 with 5 wrong hits (110793, 110794, 13876, 17125, 121308) is in storage/topics/bugfixing-1224b/1473-findings.md. The pattern has no handling of 'no fallen trees'; that must come first.

## Independent review 2026-12-26 · 393b447b98ed · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 393b447b98ed
- verdict: land
- check: test_desolation.py
- remaining: landing; bake (props, then 7c); look at 11741 106343 106600 17143 21229 and the four burned rooms
- source: storage/topics/bugfixing-1224b/review-independent-1779.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
