---
id: "BAKE.179"
kind: "bake"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.179 — test_door_fit stays green without the plot_doorways wiring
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

## Cause and acceptance

Cause: bake/side_pieces/side_pieces.py:2227 passes plot_doorways(...) to the house's own window (house_doorway, :2149); with that call replaced by an empty set, tests/test_door_fit.py gives the same result as before, and table.get('plots') or () hides a missing table the same way. Only the real bake's plot check guards it. Acceptance: a test on a made-up table with a plot house whose outside way has no edge doorway fails (red) when the wiring at :2227 is removed and passes with it; a missing plots table is an error. Source: checks/morning/REVIEW-FIVE.md line 85.

## Audit 2026-12-30

The wiring test is built (20dbec19b6). Left: a missing plots table must be an error, bake/side_pieces/side_pieces.py table lookup of plots; after BAKE.240, which changes that file.
