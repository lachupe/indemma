---
id: "FIX.1616"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "A knowledge change or closing the map during the faces task leaves no stale face and no task running on freed data"}
topic_plan: "self"
fast_check: "unit test of RoomFill's faces task with a held pool"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer b6-small", "day": "2026-12-24", "sha": "3bd9b8903bdc", "verdict": "land", "check": ["fill_facts_wait_smoke"], "source": "storage/topics/bugfixing-1223/review-b6-small.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.1616"]
stage: "handed-over"
branch: "fix/bugfixing-batch6-b-1224@9c6abc1de00a4f1160aa4babaf4b34dd613cb743"
worktree: "mume3d-bf-1616"
stage_note: "In the joint branch of five (1597 1616 1612 1127 1611), landing gate green 2026-12-24 on the rented machine, no bake needed."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1616", "branch": "fix/bugfixing-batch6-b-1224@9c6abc1de00a4f1160aa4babaf4b34dd613cb743", "started": "2026-12-24T10:34:36Z"}
---

# FIX.1616 — The room fill's faces task reads discovery knowledge while the main loop writes it, and is not waited for at teardown
## Goal and scope

Request: found by the review of FIX.1609 on 2026-12-23, not asked for by the user.
Outcome: RoomFill._start_faces and its task get the same halt and end as the walls' facts batch of FIX.1609.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A knowledge change during the faces task leaves no face drawn from the old knowledge.
- Closing the map waits for the faces task or drops it safely; no task runs on freed data.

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

## Independent review 2026-12-24 · 3bd9b8903bdc · fresh reviewer b6-small

- reviewer: fresh reviewer b6-small
- day: 2026-12-24
- sha: 3bd9b8903bdc
- verdict: land
- check: fill_facts_wait_smoke
- source: storage/topics/bugfixing-1223/review-b6-small.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

The review saw 3bd9b8903b. After it only 9afc29ca0a: four private fields renamed to public names (architecture_smoke forbids a test's reach into private ones), no other change; fill_facts_wait_smoke and architecture_smoke green in the joint gate.
