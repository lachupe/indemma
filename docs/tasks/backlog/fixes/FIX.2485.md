---
id: "FIX.2485"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
requests: ["FIX.2240"]
verification: {"test": "Covering smokes pass and pictures show no panel in a dug passage"}
topic_plan: "self"
fast_check: "face_opening_smoke"
deep_check: "stairs_in_sight_smoke, hidden_flight_smoke, one picture run"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "fix/2485-stair-dark-0101"
worktree: "mume3d-bf-2426"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2426", "branch": "fix/2485-stair-dark-0101", "started": "2026-12-31T18:27:39Z"}
---

# FIX.2485 — A dark panel stands across a stair's doorway in a dug passage
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No dark panel stands where the cave shell digs a stair passage through to the next room.
- No new hole to the outside, to nothing or into another room; ways not found stay closed.

## Validation

Test-only checks: `face_opening_smoke` (no dark in a dug passage), `stairs_in_sight_smoke` and `hidden_flight_smoke` (the other side). One picture run of dug and built stairs.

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

## Note 2026-12-31

Seen by Bugfixing on 31 Dec in room 5426 looking east: the dark that stands behind an opened stair (FIX.2240) stands free across the doorway where the cave shell digs the passage on to the next room. No user report. Client only, no bake. Accept: no such panel in a dug passage, no hole opened elsewhere, unfound ways stay closed.
