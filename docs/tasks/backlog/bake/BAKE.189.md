---
id: "BAKE.189"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.189 — Decouple tests from the bake: candidates tested on entry, the machine held from bake to landing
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

## The user's plan, 2026-12-24

'Run pre-bake tests for candidates, when they enter the candidates list. May be batched. Bake once, fix fast, resume fast. Machine is free for this step. Post-bake, as we did last time. Machine is free, run all, fix failed, rerun them. When they succeed, land. This requires implementing hold of the machine'. Brief: storage/bake-review-1221/BRIEF-bake189-hold.md; branch tools/bake-hold-1224; lands after tonight's bake.

## State 2026-12-25

Built and independently reviewed (HOLD, every finding repaired with tests: storage/bake-review-1221/bake189-review.md). Decision: ADR 0550. Main 75eaca60e2 merged into tools/bake-hold-1224, landing gate running. Lands alone, no bake.
