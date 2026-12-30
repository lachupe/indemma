---
id: "FIX.2021"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2021 — The piece store accepts Infinity and NaN: give the unset footprint_centre a real value, then refuse them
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

## Note 2026-12-27

Split from FIX.1841. store.canon() (bake/shared/store.py) writes Infinity and NaN, which is not JSON. Refusing them now would stop the next bake: the landed store holds [Infinity x3] in footprint_centre of 31 pieces each in baked_space, land.baked_space and seat.baked_space, written by bake/layout_py/layout_placement.py:893 (gm.INF3). Outcome: an unset centre is stored as absent or null, its readers follow, then canon() refuses nonfinite values (allow_nan=False, as in 221696ca84) with its test. Needs a bake.
