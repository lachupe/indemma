---
id: "FIX.1548"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Laptop Stabilization"
verification: {"scenario": "5047 north shows its hand-lined pieces"}
topic_plan: "self"
fast_check: "test_side_hand.py"
deep_check: "landing gate"
stage: "handed-over"
branch: "fix/1547-hand-sides-lay-1223@fc231f8afc"
worktree: "mume3d"
stage_note: "PLEASE LAND sent; needs a bake"
assignment: {"session": "144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "name": "Laptop Stabilization", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/1547-hand-sides-lay-1223@fc231f8afc", "started": "2026-12-23T20:09:38Z"}
implementers: ["144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "Laptop Stabilization"]
review: {"reviewer": "fresh review subagent of 2026-12-23, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "fc231f8afc64", "verdict": "land", "check": ["test_side_pieces.py"], "source": "storage/topics/stabilize-1223/review-1547-1548.md, started by the session that built it", "topic": {}, "recorded_by": "unregistered"}
---

# FIX.1548 — A hand-lined side near a town footprint is left bare by the interface rule (5047 north, the old castle's ruined wall)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 5047 north shows its hand-lined pieces near the town footprint after the bake.
- Sides without a hand line there stay bare as before.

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

## Found 2026-12-23 (Stabilize, comparison after bake1300)

Never laid (MAPEDIT.728): side_city.interface_keys() keeps the doorless way side, side_pieces.py treats it as the city's. Done when a side a hand line names is no interface side and 5047 north lays its ruined flanks beside the arch. No picture taken.

## Independent review 2026-12-23 · fc231f8afc64 · fresh review subagent of 2026-12-23, wrote none of it

- reviewer: fresh review subagent of 2026-12-23, wrote none of it
- model: opus
- day: 2026-12-23
- sha: fc231f8afc64
- verdict: land
- check: test_side_pieces.py
- source: storage/topics/stabilize-1223/review-1547-1548.md, started by the session that built it
- recorded_by: unregistered
