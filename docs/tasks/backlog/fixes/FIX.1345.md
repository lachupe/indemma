---
id: "FIX.1345"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "A package whose gate got no slot says so, keeps its branches and holds the queue"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms in play or a real package"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1345-no-slot-package-1222"
worktree: "mume3d-f1310"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1310", "branch": "fix/1345-no-slot-package-1222", "started": "2026-12-22T01:33:46Z"}
---

# FIX.1345 — land.sh reports a gate that found no slot (exit 75) as failed tests, so a package can drop good branches for lack of memory
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A package whose gate ends with 75 stops as "no slot", names the reason the slot gave, keeps every branch and its bake, and can be resumed. It is never reported as failed tests.
- The next queued package does not start into the same shortage: the queue holds until a slot can be had, and says so once.
- A real test failure is reported and handled as today.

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

By reading only (the FIX.1310 worker). AGENTS.md Verify: exit 75 is neither pass nor failure. tools/land.sh treats a gate's 75 as failed tests, and a package answers a gate red by dropping branches. FIX.1310 gives a package's job a 600 s limit when other programs hold the memory, after which it exits 75 with its reason, so this path becomes likelier. Wanted: a landing or package that got no slot stops with that reason, keeps every branch, and can be resumed. Check on the merged state of FIX.1212 and FIX.1310.

## Correction 2026-12-21

The final review of the batch (REVIEW-7.md in <storage>/topics/stabilize-1221) read the path on the merged scripts: no good branch is dropped, against this ticket's title. A gate's exit 75 fails the package as 'tests failed'; it keeps its branches and its bake and can be resumed. The real faults: (1) the reason is wrong, no slot is reported as failed tests; (2) the next queued package starts at once into the same shortage, so a whole queue can drain in one memory squeeze. Wanted: say no slot, and hold the queue until memory is back. Should land soon after FIX.1310.
