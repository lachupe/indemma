---
id: "FIX.2313"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2313 — Edhil ruin low finds: unweathered trapdoor leaf, course phase on half walls and gates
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

## Note 2026-12-29

Low finds of the third review of feat/missing-house-parts-1229 (old-kits-1229/REVIEW-PARTS-3.md, not stops). (1) Lids hang their leaf without the finish (src/runtime/rooms/way_lid.gd near 404): a trapdoor in an Edhil ruin stays unweathered. (2) Shader kind 10 courses have a 4 m period that meets at full-wall seams; half walls and gates start on another phase. (3) By reading: the modules that fill a narrower concealed doorway are scaled along the wall, so their courses are squeezed. (4) lorien_blades is skipped by the winding test as two-sided; whether the client draws it two-sided is unchecked. All need a look in Godot.
