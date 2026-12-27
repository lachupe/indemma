---
id: "FIX.2027"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in a test and at the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "6c146792429f", "verdict": "land", "check": ["elevation_frames_smoke"], "remaining": "none", "source": "storage/topics/bugfixing-1224b/review-independent-70.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227t@d67747a9cbe6af6470b9b60647c147a63f7257da"
worktree: "mume3d-bf-2035"
stage_note: "Third bake batch, handed to Bake maintenance."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2035", "branch": "fix/bugfixing-joint-1227t@d67747a9cbe6af6470b9b60647c147a63f7257da", "started": "2026-12-27T19:05:16Z"}
---

# FIX.2027 — Other places subtract the raises of two rooms that stand on different grounds (a lifted house beside a street), as FIX.1978 did
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No place in bake or client compares the raises of two rooms that stand on different grounds; the wrong results are counted over the map before and after.
- Places without a wrong result stay as they are.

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

## Finding

Review 58 of FIX.1978 names places alike in kind, their effect not counted: map_buildings.over() (line 514), path_rules.py:223, rect_index.gd:210, room_floor.gd:700, instance_surround.gd:464; map_elevation.continuous() (line 137) has no effect on today's map; the old copy in tools/found_gd still reports the old step to face_report and terrain_faults_probe. Count each over the map first (where either room is lifted), then one function that gives the step between two rooms for all of them.

## Independent review 2026-12-27 · 6c146792429f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 6c146792429f
- verdict: land
- check: elevation_frames_smoke
- remaining: none
- source: storage/topics/bugfixing-1224b/review-independent-70.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
