---
id: "FIX.2391"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "927ad807-151c-5fc8-8bcf-b5815dc2ebac"
verification: {"test": "way_object_rows, way_models_walk and smial_roofs smokes pass on the fix"}
topic_plan: "self"
fast_check: "the three smokes"
deep_check: "the landing gate"
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac"]
stage: "in-progress"
branch: "fix/2391-map-reds-1230"
worktree: "mume3d-red-2391"
assignment: {"session": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "name": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "machine": "archalpha", "worktree": "mume3d-red-2391", "branch": "fix/2391-map-reds-1230", "started": "2026-12-30T08:06:51Z"}
---

# FIX.2391 — Map test reds after 0.6.0: two owners of a door face, the walk through the Dusty Barn front, the off-centre roof in the Earthen Cottage (way_object_rows, way_models_walk, smial_roofs)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- One owner for each door face (101771 east, 21270 west): way_object_rows_smoke passes.
- No front is walked into at 99313 north: way_models_walk_smoke passes.
- The Earthen Cottage's roof model stands over its rooms: smial_roofs_smoke passes.

## Validation

way_object_rows_smoke, way_models_walk_smoke, smial_roofs_smoke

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
