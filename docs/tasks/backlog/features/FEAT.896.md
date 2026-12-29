---
id: "FEAT.896"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.896 — A house is one building: rooms of one house share walls and one fitted roof, ruins get a broken body instead of nothing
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

## Request and measure

The user, 29 December 2026: "The buildings not really being a building was the issue, sort of. That roofs are separate, walls used are old kits. Rooms not proofread against their size and layout, prison cell looks exactly as town hall hearby or so." and "Not just this 3 places, this were general bugs, apparently applied everywhere". Census (storage/topics/old-kits-1229/BUILDINGS-summary.md): of 329 buildings above ground 66 have one planned roof, 62 one old cover pieced per cell, 97 a roof per room, 45 several, 20 part roofed, 29 none. Causes: map_buildings.joined() groups only stacked rooms inside an instance; no design for a cluster means the old cover (house_drawers.split, map_roof.gd); named ruins get nothing. Named places: the castle at Neni bridge (13 rooms, 12 roofs), the priest's fortress 5615-5625 (one old cover), 75954-75960.
