---
id: "FIX.2294"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "The acceptance bullets hold in the named test"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2310-2294-smials-hung-1229"
worktree: "mume3d-bf-2273"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2273", "branch": "fix/2310-2294-smials-hung-1229", "started": "2026-12-29T12:02:11Z"}
---

# FIX.2294 — Hung things such as cobwebs drop to the floor or shift when their model loads late
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P2E-4 and P2E-5, storage/topics/house-kit-proofread-1229/findings.md); by reading, not seen in the game.
Outcome: a hung prop keeps its place when MapProps.redress() swaps in its real model.
Depends on: none
Constraints: client only, no bake

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A cobweb hung by exact numbers stands at the same place before and after the swap (red before).
- A thing hung on rock is seated at the swap by the same catalogue as at the first build.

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
