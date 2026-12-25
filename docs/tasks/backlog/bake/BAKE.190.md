---
id: "BAKE.190"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.190 — Room tiles: one global change makes all 70,810 room families again, 327 of the 1,807 seconds of the bake of 12-25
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

Measured in nb1225 (<storage>/bake-logs/20261225-081519-world/step8t.log): 'producer, tables or global world input changed (global)', 70,810 families seen, 70,810 made, 0 stamps kept, 324 s in 3 Godot shards. It was the longest step of that bake. BAKE.149 stopped the needless repeat after a bake that kept the tiles; it did not split the global key (bake/room_tiles/produce.py, global_key over code, data and files). Outcome: a changed table row or world file makes only the families that read it. Compare the tiles byte for byte with a full run. Do BAKE.184 (a tree's stamp samples the land too coarsely) first, or a narrower key can keep a stale tree.
