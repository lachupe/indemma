---
id: "FIX.1737"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "No bush, reed or boulder drawn as a model reaches over a roofed floor on the whole map"}
topic_plan: "self"
fast_check: "cover_house_floor_smoke"
deep_check: "landing gate and the whole-map count"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "2df9ff932529", "verdict": "land", "check": ["cover_house_floor_smoke"], "remaining": "gate; close pictures of 17700 and 7576", "source": "storage/topics/bugfixing-1224b/review-independent-1737.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "baking"
branch: "fix/bugfixing-ready-1225i"
worktree: "mume3d-bf-1699"
stage_note: "package nl1745"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1699", "branch": "fix/bugfixing-ready-1225i", "started": "2026-12-25T16:03:04Z"}
---

# FIX.1737 — Bushes, reeds, boulders and other cover drawn as models are kept off house floors by their root only, so they may reach in through the wall
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>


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

The review of FIX.1699 (grass blades on house floors, same cause): FIX.1699 clears every blade clump by its reach; cover drawn as models (bush, reed, boulder, haycock, fallen tree, some bramble and gorse) is still cleared by its root. Not counted yet. Acceptance: none of them stands into a roofed floor anywhere on the map, by one rule with FIX.1699; the count before and after.

## Acceptance

- No bush, reed or boulder drawn as a model reaches over a roofed floor on the whole map.

## Independent review 2026-12-25 · 2df9ff932529 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 2df9ff932529
- verdict: land
- check: cover_house_floor_smoke
- remaining: gate; close pictures of 17700 and 7576
- source: storage/topics/bugfixing-1224b/review-independent-1737.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
