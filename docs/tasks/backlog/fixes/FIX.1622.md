---
id: "FIX.1622"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"visual": "104736 east at noon shows no black sky"}
topic_plan: "self"
fast_check: "a smoke of the rule found"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing"]
stage: "in-progress"
branch: "fix/1622-hut-black-sky-1224"
worktree: "mume3d-bf-1622"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1622", "branch": "fix/1622-hut-black-sky-1224", "started": "2026-12-24T10:00:05Z"}
---

# FIX.1622 — Black sky at noon through the open door of the Lumberjack's Hut (104736 east), the wood outside is dark
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: The sky seen through the open door of 104736 is the sky of the room outside at that hour.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At noon the sky through the door of 104736 east is not black.
- A wood the map marks sunless may stay dark.

## Validation

Capture rooms: 104736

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

Seen 2026-12-23 (same folder, other-hut-104736-black-sky.png), 12:30, clear, Enhanced; same before and after FIX.1485. Check first whether the room outside is marked sunless in the map (then dark may be right, a black sky not). The picture also shows tall grass growing on the hut floor. Cause not looked for.

## Note 2026-12-24

Fixed on fix/1622-hut-black-sky-1224 @ a65fb7feaf, in review. The grass on the hut's floor has another cause: FIX.1637.
