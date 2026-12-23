---
id: "FIX.1459"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Laptop Stabilization"
verification: {"scenario": "A run whose import got no slot is reported as not run"}
topic_plan: "self"
fast_check: "test_land_package.py"
deep_check: "landing gate"
stage: "handed-over"
branch: "fix/1459-no-slot-import-1223@eea6670e32c12dfb36868a6970fd5ee8f05779b0"
worktree: "mume3d"
stage_note: "PLEASE LAND sent, for the bake after tonight"
assignment: {"session": "144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "name": "Laptop Stabilization", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/1459-no-slot-import-1223@eea6670e32c12dfb36868a6970fd5ee8f05779b0", "started": "2026-12-23T23:05:09Z"}
implementers: ["144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "Laptop Stabilization"]
review: {"reviewer": "fresh review subagent of 2026-12-23, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "eea6670e32c1", "verdict": "land", "check": ["test_no_slot_outcome.py"], "source": "storage/topics/stabilize-1223/review-1459.md, started by the session that built it", "held_by": ["fresh review subagent of 2026-12-23, wrote none of it"], "answers": "All blocking findings cured in 5ed0b6210e and 251a43ca5e; the same reviewer confirmed each and the final SHA", "topic": {}, "recorded_by": "unregistered"}
---

# FIX.1459 — A Godot test whose own import gets no slot still shows as a red test
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A Godot test whose own import gets no slot is reported as not run, never as a red test.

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

## Found 2026-12-22 (Big Stabilization)

Left over from FIX.1345: run.sh's own import (test_step_folders_godot) and a place_by_hand probe in the preflight report red when the machine has no room.

## Independent review 2026-12-23 · 640fc192d9d1 · fresh review subagent of 2026-12-23, wrote none of it

- reviewer: fresh review subagent of 2026-12-23, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 640fc192d9d1
- verdict: hold
- source: storage/topics/stabilize-1223/review-1459.md, started by the session that built it
- holders: fresh review subagent of 2026-12-23, wrote none of it
- recorded_by: unregistered

## Independent review 2026-12-24 · eea6670e32c1 · fresh review subagent of 2026-12-23, wrote none of it

- reviewer: fresh review subagent of 2026-12-23, wrote none of it
- model: opus
- day: 2026-12-24
- sha: eea6670e32c1
- verdict: land
- check: test_no_slot_outcome.py
- source: storage/topics/stabilize-1223/review-1459.md, started by the session that built it
- held_by: fresh review subagent of 2026-12-23, wrote none of it
- answers: All blocking findings cured in 5ed0b6210e and 251a43ca5e; the same reviewer confirmed each and the final SHA
- recorded_by: unregistered
