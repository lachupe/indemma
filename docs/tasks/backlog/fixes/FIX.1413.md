---
id: "FIX.1413"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1413 — Hazel and juniper shrubs fall apart into loose shards in the far distance: the automatic outline level draws a hull through a see-through leaf sheet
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

## Note 2026-12-22

2026-12-22: seen in <storage>/topics/fix1395/laptop/pairs.jpg, level 3 of hazel (about 55 triangles) and juniper (65), same on main 9bb3d5e71c and on daf4739484. Shows under 25 px of screen height, about 83 m and more for a 1.4 m shrub on Balanced and Full. Read from code: NatureMeshes._far_level() adds _outline_far() after an authored last level of over 300 triangles; its hull takes the leaf sheet's UVs, so most of it is cut away. Direction: an authored far card for both, as bilberry and heather have, and no automatic hull behind authored levels.
