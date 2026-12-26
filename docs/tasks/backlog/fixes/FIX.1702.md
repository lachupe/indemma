---
id: "FIX.1702"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"visual": "The seven rooms show pale dressed stone overhead"}
topic_plan: "self"
fast_check: "ceilings_smoke"
deep_check: "landing gate; pictures where a room is named"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "bc9ee2dd69b9", "verdict": "land", "check": ["test_readings_materials.py", "ceilings_smoke"], "remaining": "the bake; pictures of 8071 111187 111188 119779 119800 and outside 17480; lay_roof_record removed after the bake", "source": "storage/topics/bugfixing-1224b/review-independent-1702.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1225i@9d3116e874"
worktree: "mume3d-bf-1702"
stage_note: "In the joint branch; with Bake maintenance for landing and bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1702", "branch": "fix/bugfixing-joint-1225i@9d3116e874", "started": "2026-12-26T04:32:48Z"}
---

# FIX.1702 — Seven elven rooms whose words name stone overhead get the plaster ceiling; they should have pale dressed stone
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The seven rooms show pale dressed stone overhead; no other room's ceiling changes, or each one is listed with its words.

Capture rooms: 7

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

Found while curing FIX.1688. Seven elven rooms whose own words name stone overhead take the elven plaster ceiling: 13355, 13343, 110118, 113476, 119841, 17870, 13387. They should have pale dressed stone, the plaster's smooth look cut as stone. The rule is the elven layer in data/house_kit/ceilings.json (stone_picture.layers) read through RoomCeiling.stone_picture. Not in the FIX.1688 branch.

## Independent review 2026-12-25 · 1bbf34fa7b4e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 1bbf34fa7b4e
- verdict: land
- check: ceilings_smoke, test_readings_materials.py
- remaining: bake; 8071 119800 111188 missed, 112049 13378 caught wrongly (in work); lay_roof_record in ceilings_smoke after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1702.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · bc9ee2dd69b9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: bc9ee2dd69b9
- verdict: land
- check: test_readings_materials.py, ceilings_smoke
- remaining: the bake; pictures of 8071 111187 111188 119779 119800 and outside 17480; lay_roof_record removed after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1702.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
