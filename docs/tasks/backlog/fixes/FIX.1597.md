---
id: "FIX.1597"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "a room stale for its side and for a second reason is still built again after the side is no longer wanted"}
topic_plan: "self"
fast_check: "room_ladder_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer b6-small", "day": "2026-12-24", "sha": "194178507df7", "verdict": "land", "check": ["room_ladder_smoke"], "source": "storage/topics/bugfixing-1223/review-b6-small.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.1597"]
stage: "handed-over"
branch: "fix/bugfixing-batch6-b-1224@9c6abc1de00a4f1160aa4babaf4b34dd613cb743"
worktree: "mume3d-bf-1597"
stage_note: "In the joint branch of five (1597 1616 1612 1127 1611), landing gate green 2026-12-24 on the rented machine, no bake needed."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1597", "branch": "fix/bugfixing-batch6-b-1224@9c6abc1de00a4f1160aa4babaf4b34dd613cb743", "started": "2026-12-24T10:34:33Z"}
---

# FIX.1597 — A room rebuild owed for another reason is lost when its changed side is no longer wanted
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: The room keeps its rebuild when _stale stands for a second reason and its changed side is no longer wanted.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A room marked stale for its side and for a second reason is still built again after the side is no longer wanted.
- A room marked for its side alone is still not built again once the side is not wanted.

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

## Note 2026-12-23

From the review of FIX.1498, by reading, not seen in play; older than FIX.1498. wants_build() in src/runtime/world/map_window.gd (about lines 1575-1578 at 30c69bac44): when _side_stale holds the room and the side is no longer wanted, it erases both _side_stale and _stale. _stale may stand for another reason as well, and that rebuild is then lost: the room keeps an old look until something else marks it. Needs: which writers of _stale can meet a side mark, a failing test, then erase _stale only when the side was its only reason.

## Independent review 2026-12-24 · 194178507df7 · fresh reviewer b6-small

- reviewer: fresh reviewer b6-small
- day: 2026-12-24
- sha: 194178507df7
- verdict: land
- check: room_ladder_smoke
- source: storage/topics/bugfixing-1223/review-b6-small.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
