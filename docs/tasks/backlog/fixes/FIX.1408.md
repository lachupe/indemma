---
id: "FIX.1408"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "No trodden path is drawn on a laid indoor floor"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms in play or a real package"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1408-ruts-in-halls-1222"
worktree: "mume3d-f1131"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1131", "branch": "fix/1408-ruts-in-halls-1222", "started": "2026-12-22T01:34:02Z"}
---

# FIX.1408 — Muddy cart ruts run across paved indoor halls (37253, Hall of Lore, and the rooms round it): a trodden path is drawn on a laid floor
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Made-up case: a way between two rooms with a laid indoor floor draws no trodden path, and an outdoor path stays.
- 37253 Hall of Lore and the rooms in view of it show no ruts on their flagstones and tiles.
- The list of every room that loses or keeps a trodden path indoors is in the ticket; a hand's trodden line still wins.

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

## Evidence 2026-12-22

Picture <storage>/ticket-shots/stabilize-nobake-1219/laptop/fix1240_37253_vault.png (2026-12-19): brown rutted tracks with earth edges cross flagstones and tiles in every room in view. Found while judging FIX.1240. To find: which rule gives a way inside a hall the trodden earth look instead of none on a laid floor (style of the exit's road, tools/facts.py who trodden). Not a per-room fix.
