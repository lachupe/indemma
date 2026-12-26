---
id: "FIX.1777"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "way_models_walk_smoke judges the front and the walk ends at the leaf"}
topic_plan: "self"
fast_check: "way_models_walk_smoke"
deep_check: "test_way_window_gates.py"
stage: "in-progress"
branch: "fix/1776-walk-to-the-drawn-door-1226"
worktree: "mume3d-bf-1776"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1776", "branch": "fix/1776-walk-to-the-drawn-door-1226", "started": "2026-12-26T05:32:11Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "525868097611", "verdict": "land", "check": ["way_models_walk_smoke"], "remaining": "landing; after nb1226 check 105226, 8020 and 8344; see one walk in the game", "source": "storage/topics/bugfixing-1224b/review-independent-1776.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1777 — House front 8344 west: the figure enters at the edge of the door, because the walk takes the middle of the model's box and not of its door leaf
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 8344 west and at every model whose leaf is off the middle of its box, the figure enters through the middle of the door leaf.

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

2026-12-26, from FIX.1748: after the bake the walk ends 0.81 off the leaf's middle, just inside the jamb. Other models with a leaf off the middle of their box are not counted. Owner of the rule: BuildingFront / SidePieces.window_spot. Notes: storage/topics/bugfixing-1224b/1748-findings.md, review-independent-1748b.md.

## Independent review 2026-12-26 · 525868097611 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 525868097611
- verdict: land
- check: way_models_walk_smoke
- remaining: landing; after nb1226 check 105226, 8020 and 8344; see one walk in the game
- source: storage/topics/bugfixing-1224b/review-independent-1776.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
