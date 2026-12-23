---
id: "BAKE.185"
kind: "bake"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.185 — Room tiles: a run killed by a signal after a table edit, with the edit then put back, can leave stale rooms accepted
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Note 2026-12-23

Second case (review of BAKE.149, 2026-12-23, REVIEW-149.md T1, measured): after a FINISHED run with a table edit put back inside it, the recorded sums equal the present ones and do not wake 8t (bake/room_tiles/produce.py:297-298); the stale rooms stay until something else wakes the step. Cure, untried: end such a run as failed, or record a sum nothing equals.
