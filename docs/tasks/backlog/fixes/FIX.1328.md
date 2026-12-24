---
id: "FIX.1328"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "a plain regeneration changes nothing"}
topic_plan: "self"
fast_check: "test_readings_ground"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer b6-bake", "day": "2026-12-24", "sha": "531aea15c279", "verdict": "land", "check": ["test_readings_ground.py"], "source": "storage/topics/bugfixing-1223/review-b6-bake.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.1328"]
stage: "handed-over"
branch: "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318"
worktree: "mume3d-bf-1328"
stage_note: "In the joint branch for the next bake with 17 other Bugfixing tickets. Gate on this tip (gate-joint-e.log): 16 of 16 smokes passed; red only test_door_fit (Bree's gate, House kit) and test_gate_lists (red on main too). After the bake: storage/topics/bugfixing-1223/joint-bake-branch.md."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1328", "branch": "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318", "started": "2026-12-24T18:32:00Z"}
---

# FIX.1328 — readings_ground.json is out of step with its tool: a plain regeneration drops the ground cover of four rooms
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: A plain run of tools/readings_ground.py writes the shipped file, and the cause of the four lost rooms is known.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A plain regeneration equals data/overlays/readings_ground.json byte for byte.
- The four rooms mm:105442, mm:116037, mume:15287054, mume:4772178 keep or lose their ground cover for a reason in their words.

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

## Evidence 2026-12-21

Found by the FIX.1131 worker: tools/readings_ground.py run on f8f05de054 no longer writes mm:105442, mm:116037, mume:15287054 and mume:4772178 (ground cover in all four, plus a drips particle in the last), so it would say 3834 rooms against the shipped 3838. FIX.1131 left the four as shipped. Find which input changed and whether the four should keep their cover.

## Independent review 2026-12-24 · 531aea15c279 · fresh reviewer b6-bake

- reviewer: fresh reviewer b6-bake
- day: 2026-12-24
- sha: 531aea15c279
- verdict: land
- check: test_readings_ground.py
- source: storage/topics/bugfixing-1223/review-b6-bake.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
