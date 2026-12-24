---
id: "FIX.1455"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"scenario": "At 11781 west and 2162 east the room's floor holds its level up to the side's line"}
topic_plan: "self"
fast_check: "A made-up rule test of the land rule that lowers the land inside the room"
deep_check: "11781 west and 2162 east after a bake and on pictures"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1455-refix-1224"
worktree: "mume3d-refix-j"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-j", "branch": "fix/1455-refix-1224", "started": "2026-12-24T18:39:38Z"}
---

# FIX.1455 — The land falls away inside the room before the side's line at 11781 west and 2162 east
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 11781 west and 2162 east the room's floor holds its level up to the side's line, so a course on the rim can show.
- The drop beyond the side stays: the rooms across keep their lower level.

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

## Found 2026-12-22 (Big Stabilization)

Found with FIX.1350: the drop starts inside the room, so no course can stand on its rim. Owner: the land stage.
