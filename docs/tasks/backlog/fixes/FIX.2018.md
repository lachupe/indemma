---
id: "FIX.2018"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in a test and in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "aa77b4583273", "verdict": "land", "check": ["crest_ground_smoke"], "remaining": "Landing. Minor: tools/face_report.gd misses the crest rows; terrain_floor_cut has no f=15 warm line.", "source": "storage/topics/bugfixing-1224b/review-independent-91.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1228b@71279686b1"
worktree: "mume3d-bf-2017"
stage_note: "Own commits squashed onto main; gate red only on face_rows_smoke 15333 (red on main, FIX.2007); review 91 LAND; handed to the coordinator."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2017", "branch": "fix/bugfixing-nobake-1228b@71279686b1", "started": "2026-12-28T00:24:13Z"}
---

# FIX.2018 — Flat grey facets without a ground texture between the street and a house front (117664 east)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No untextured grey faces between a street and a house front: 117664 east, and every place counted over the map.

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

## Evidence

Picture of main c7a5ea6b09: storage/topics/bugfixing-1224b/seen-main-c7a5/t1814-117664-90.png, close-up in zoom.png: large plain grey triangles between the gravel road and the wall, beside textured rock on both sides. Find what draws them and how many places have it.

## Decisions and evidence

Pictures of 27 Dec (storage/topics/bugfixing-1224b/seen-2018-sheet.png): the earlier counts (779 sides, 333 rooms) came from step data; at three of the four places no grey is drawn. Neither trial taken: without the piece a slot opens, with land rock it looks foreign. Next: count the built faces, then a trial where the hump wears the street's own ground like the banks beside it.

## Decisions and evidence

Variant C approved from pictures on 27 Dec (storage/topics/bugfixing-1224b/2018-C-e.png, 2018-C-o.png): on a crested drop side of a CITY or ROAD room the crest rows wear that side's ground, the face below stays rock. Census: 236 such sides in 137 rooms.

## Independent review 2026-12-28 · aa77b4583273 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: aa77b4583273
- verdict: land
- check: crest_ground_smoke
- remaining: Landing. Minor: tools/face_report.gd misses the crest rows; terrain_floor_cut has no f=15 warm line.
- source: storage/topics/bugfixing-1224b/review-independent-91.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
