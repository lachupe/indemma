---
id: "FIX.1768"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"visual": "34381 east and 34382 west at eye height"}
topic_plan: "self"
fast_check: "tests/test_edges_sides.py"
deep_check: "tests/test_side_compose.py"
stage: "in-progress"
branch: "fix/1778-walls-to-lower-floor-1226"
worktree: "mume3d-bf-1778"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1778", "branch": "fix/1778-walls-to-lower-floor-1226", "started": "2026-12-26T04:22:51Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "accbe42919c3", "verdict": "land", "check": ["warm_kinds_smoke", "ceiling_halls_smoke"], "remaining": "pictures after the bake", "source": "storage/topics/bugfixing-1224b/review-independent-1778.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1768 — Great hall 34381 looking east: the rock wall to the cave 34382 ends far below the hall's ceiling, torn at its top, with black above it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 34381 east has wall or rock up to its ceiling, with no empty black above it.
- 34382 west has no black rectangle over its opening.

Capture rooms: 34381, 34382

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

2026-12-26, Bugfixing, seen at eye height on main d8e79d7a0e (picture /home/aza/mume/storage/rented/results/main-1226-024312-726413/pics/e34381_90.png; from the other side e34382_270.png). The black is empty, not a dark wall: brightened it stays flat and shows no surface. FIX.1701's worker measured a seam of 17.78 units on this side while the jambs rise to 4.5; whether FIX.1701's closing face is missing here or was never laid is not known. Verify: 34381 east has wall or rock up to its ceiling, and 34382 west has no black rectangle over its opening.

## Decisions and evidence

2026-12-26: not FIX.1778's cause. The closing face is there (4.5 to 17.78) but, read from code, faces only towards the cave 34382; from the hall nothing is drawn (room_ceiling.gd add_skirts). Being proven.

## Independent review 2026-12-26 · a9b84aa4111e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: a9b84aa4111e
- verdict: hold
- check: ceiling_halls_smoke
- remaining: warm row for the rock face (format 31)
- source: storage/topics/bugfixing-1224b/review-independent-1778.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · accbe42919c3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: accbe42919c3
- verdict: land
- check: warm_kinds_smoke, ceiling_halls_smoke
- remaining: pictures after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1778.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
