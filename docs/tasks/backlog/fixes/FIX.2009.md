---
id: "FIX.2009"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "cliff_face_smoke passes on the landed tree"}
topic_plan: "self"
fast_check: "tests/cliff_face_smoke.gd"
deep_check: "tests/cliff_face_smoke.gd"
landed: "e98516c1f13c 2026-12-28"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["cliff_face_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-102.md", "landed": "e98516c1f13c 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2009 — cliff_face_smoke red on main: two rooms build different cliffs for one shared face
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- cliff_face_smoke passes on main: two rooms that share a cliff build the same face, point for point, and its rock ends against rock or its own rib.
- The cause is named with the commit that brought it, and the count of shared cliffs on the map that differ is 0.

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

Red on main afe17b05de and 27155dae67 (2026-12-27): 'Both rooms build the same cliff, point for point and shade for shade: 2367 and 2229 points' and '123.31 of steep edges unmet'. The log also says the edge table holds 30057 rooms, the made-up map 34.

## Independent review 2026-12-27 · 93fff61f1315 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 93fff61f1315
- verdict: land
- check: cliff_face_smoke
- remaining: the four real faces are FIX.2030
- source: storage/topics/bugfixing-1224b/review-independent-61.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 6bd69ee95379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: cliff_face_smoke
- source: storage/topics/bugfixing-1224b/review-independent-102.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
