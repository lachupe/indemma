---
id: "FIX.1568"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1568 — A border ridge's crest stands as one flat level per map column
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

## Finding 2026-12-23 (Mapedits)

Request: MAPEDIT.502, 2026-11-07, 5370 Abandoned Farm: the hills to the north look "molded". Split from FIX.1374 (part B). Cause, read and proven on released data: each room's strip of a border ridge has its own crest (floor + max(rise_at(), EDGE_HILL_RISE)), rasterised in bake/surface/surface_window.py, so the top is one flat level per map column with a narrow riser between. Wanted: neighbouring strips share their crest heights along the ridge. Acceptance: no flat plate wider than half a cell beside a riser over 1.0. Order agreed with Bake: before/after picture on a trial surface, the user's look, then a bake. Does not hold FIX.1374 back.
