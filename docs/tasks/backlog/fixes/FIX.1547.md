---
id: "FIX.1547"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Laptop Stabilization"
verification: {"scenario": "8552 east keeps its hand-lined pieces"}
topic_plan: "self"
fast_check: "test_side_hand.py"
deep_check: "landing gate"
stage: "handed-over"
branch: "fix/1547-hand-sides-lay-1223@fc231f8afc"
worktree: "mume3d"
stage_note: "PLEASE LAND sent; needs a bake"
assignment: {"session": "144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "name": "Laptop Stabilization", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/1547-hand-sides-lay-1223@fc231f8afc", "started": "2026-12-23T20:09:26Z"}
implementers: ["144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "Laptop Stabilization"]
review: {"reviewer": "fresh review subagent of 2026-12-23, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "fc231f8afc64", "verdict": "land", "check": ["test_side_hand.py"], "source": "storage/topics/stabilize-1223/review-1547-1548.md, started by the session that built it", "topic": {}, "recorded_by": "unregistered"}
---

# FIX.1547 — A hand-lined side becomes the twin of a held bridge side and loses its pieces (8552 east, 10 pieces to 0)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 8552 east shows the pieces its hand line names although it is the twin of a held bridge side.
- The other hand-lined sides of the same kind keep theirs after the bake.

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

Regression from 114119614f (HS.1017, MAPEDIT.1336): the river rose to the bridge deck's line, so side_compose.compose() makes the hand face of MAPEDIT.1305 same_as a side held 'bridge' and nothing is laid. Same on prep/bake2-all-1223. Done when a face with a hand line is never a twin and 8552 east lays its cliff again. No picture taken.

## Independent review 2026-12-23 · fc231f8afc64 · fresh review subagent of 2026-12-23, wrote none of it

- reviewer: fresh review subagent of 2026-12-23, wrote none of it
- model: opus
- day: 2026-12-23
- sha: fc231f8afc64
- verdict: land
- check: test_side_hand.py
- source: storage/topics/stabilize-1223/review-1547-1548.md, started by the session that built it
- recorded_by: unregistered
