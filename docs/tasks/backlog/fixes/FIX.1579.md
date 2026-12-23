---
id: "FIX.1579"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1579 — Rope ladder up in Golden Wood room 21570 runs into a tree (stairs_smoke red on main)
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

## Red on main 2026-12-23

Test: tests/stairs_smoke.gd. Main c63e3ed04 (source A: full suite, rented machine, session c330392c, board 398f74604f84) and main 0206afb274 (source B: map tier, arch, coordinator). Failing line: 'Room 21570 (Golden Wood) rope_ladder up FOREST: walls inf props 0.00 spots 6.33 top 4.50 bottom 0.00 into the prop tree'. In game terms: the rope ladder going up in room 21570 runs into a tree. Related: FIX.383 (stairs_smoke pins; says none left).
