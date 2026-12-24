---
id: "FIX.1621"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"visual": "110627 south shows grass, fence, trees and cliffs"}
topic_plan: "self"
fast_check: "a smoke of the rule found"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing"]
stage: "in-progress"
branch: "fix/1621-pasture-from-house-1224"
worktree: "mume3d-bf-1621"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1621", "branch": "fix/1621-pasture-from-house-1224", "started": "2026-12-24T09:59:58Z"}
---

# FIX.1621 — Seen from a house the pasture outside is an empty plain: no grass, fence, trees or cliffs (110627 south to 110430)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: Seen from the house 110627, the pasture 110430 outside shows what it shows from within.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From 110627 looking south, 110430 shows its grass, fence, trees and cliffs.

## Validation

Capture rooms: 110627, 110430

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

Seen 2026-12-23 in the FIX.1485 pictures (laptop storage/topics/stabilize-1223/pictures-1485, before.png and after.png; standing-outside.png shows 110430 with tall grass, fence, trees, cliffs). 12:30, clear, Enhanced, both before and after FIX.1485. Cause not looked for.
