---
id: "FEAT.743"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.743 — Walls inside rooms wear scanned stone, plaster and wood with real relief, as the new houses do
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

## Request and first findings 2026-12-23

The user: "Why are the textures and walls so plain - will this be improved?" Measured: the dwarven and elven_house wall pieces (assets/wallkits, 4 x 4.2 units) and Ruined_Stone_Cottage have one 1024 x 1024 colour picture for the whole piece, front, back and top together, and no normal and no roughness picture. The plain elven bay's plaster lies at about 41 texels a unit (FIX.1575). The game adds a relief from the colour alone (Palette.with_relief). The houses built in FEAT.633 wear scanned materials with height, normals and roughness (data/house_kit/materials.json, house_relief.gdshader). Outcome: the wall kits' surfaces take those scanned materials (more layers where a culture needs its own stone), the models keep their shape, carving and colour; long walls do not repeat piece by piece; no worse frame time on the laptop. Order: a trial on the dwarven and the elven house kit, same views before and after in the game, the user looks; then the other kits (numenorean, mannish, ruined, orcish, troll, timber), gates and columns, then old one-picture ruins and houses.
