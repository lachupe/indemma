---
id: "FIX.1473"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"scenario": "From Among Long Grass 1378, stored request camera, no pale torn shard on the south-east bank and no live tree trunk without its crown to the north-west"}
topic_plan: "self"
fast_check: "rule test of the cause, unrun while runs are closed"
deep_check: "not needed beyond the picture from the stored camera"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1473-shards-trunks-1224"
worktree: "mume3d-refix-h"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-h", "branch": "fix/1473-shards-trunks-1224", "started": "2026-12-24T18:12:57Z"}
---

# FIX.1473 — 1378: pale torn shards at the south-east bank and two dark trunks without crowns to the north-west
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From the stored camera of request 8374f7f73ebadac0319322d008e30b8e (room 1378) no pale torn shard stands on the south-east bank.
- From the same camera no trunk without a crown stands to the north-west unless it is a tree meant to be dead.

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
