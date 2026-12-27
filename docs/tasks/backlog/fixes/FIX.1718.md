---
id: "FIX.1718"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "4d368e9b8a99 2026-12-25"
implementers: ["Bugfixing"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "4d368e9b8a99", "verdict": "land", "check": ["face_opening_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-1718.md", "landed": "4d368e9b8a99 2026-12-25", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-27"
---

# FIX.1718 — 37927 north: the room's own rock face fills the lower two thirds of its doorway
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

## Origin, 2026-12-25

Split from FIX.1669. At 37927 north the doorway stands, but a brown face fills its lower two thirds (storage/rented/results/tmp-1669-box-1225-1225-085959-2047648/pics/b.png). By the box probe it is MapRoom_37927/Ground/Side1/Face/Rock: the room's own north face, 16 wide, with no neighbour room beside it, so the cure of FIX.1669 (faces of rooms next to a way) does not reach it. Acceptance: 37927 north shows a clear opening; the ways with an own face in their opening are counted over the whole map and drawn clear too.

## Independent review 2026-12-25 · 4d368e9b8a99 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4d368e9b8a99
- verdict: land
- check: face_opening_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1718.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 4d368e9b8a99 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4d368e9b8a99
- verdict: land
- check: face_opening_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1718.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
