---
id: "FIX.1602"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1602 — Rooms of the map without an area have no region and are drawn in ordinary country colours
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

## Finding 2026-12-23

Found in the review of the plant colours (FIX.1554). 1156 of 30057 rooms have no area line in the map, so MapOverlay.region_of() returns nothing and their trees, plants and ground take ordinary country colours. 70 of them lie beside a Mirkwood or Dol Guldur room; seen in the pictures from 116267, where the trees of rooms 111352, 112278, 112361 and 112375 stay yellow-green among dark Mirkwood trees. Wanted: each such room gets the region it stands in, by its own region entry in data/overlays or by a rule from its neighbours; rooms that belong to ordinary country keep it. Not looked at: whether the missing region also changes music, land or other region rules in these rooms, and whether a bake is needed. Details: storage/topics/bree-finish/1223/plant-review-3.md.
