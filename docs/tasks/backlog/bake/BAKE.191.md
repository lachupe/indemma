---
id: "BAKE.191"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.191 — Before a bake branch is handed over, one command runs every step it wakes on a copy of the store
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

## Note 2026-12-25

nb1225, 2026-12-25: seven stops between 05:51 and 08:49 for a bake whose steps took 1,807 s. Four of them were bake steps (3, 5, 7s, 3) that a run on a copy of the store would have named before the hand-over; the look-ahead did not start after 3 and 5, because every later step reads them. Scratch versions exist: <storage>/bake-review-1221/redo.py and redo2.py (which steps a tip wakes), sides_full.py (the whole of 7s). Outcome: one tool that names the woken steps, runs them on a copy, never touches the real store, and prints one verdict for the PLEASE LAND message. The user's limits: a trial on the real map 'Only, if the load on arch is not high' (2026-12-23); the bake itself is not to run on past a fault (BAKE.181, parked).
