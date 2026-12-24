---
id: "FIX.1454"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"measurement": "heights of 21924, 106065 and the four stacked rooms, before and after"}
topic_plan: "self"
fast_check: "test_ground_model"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
stage: "in-progress"
branch: "fix/1454-storey-with-nothing-under-1224"
worktree: "mume3d-bf-1454"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1454", "branch": "fix/1454-storey-with-nothing-under-1224", "started": "2026-12-24T18:35:50Z"}
---

# FIX.1454 — Rope bridge 21924 ignores its storey, and 106065 with four more stacked rooms has nothing under it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: a hanging bridge or stacked room with no room under it takes its height by the same rule as its like, from its storey or its banks.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Rope bridge 21924 hangs at the height its storey and its banks give it.
- 106065 and the four other stacked rooms with nothing under them are named, each with its height before and after or the reason it stays.
- Every room whose height changes is counted.

## Validation

- `test_ground_model`: a made-up bridge a storey up with no room under it takes the height of its storey.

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

Left out of FIX.1354 on purpose (no room under them to measure from). From ADVICE2.md.
