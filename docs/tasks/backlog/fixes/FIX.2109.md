---
id: "FIX.2109"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2109 — Raised rooms whose words describe walls and windows stand open behind a rail: treehouses, halls in trees, a bedroom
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

## Rooms and cause

Found while FIX.2048 was checked (2026-12-27). The roof rule (bake/side_pieces/battlements.py roof_room(), edge_named()) closes a raised room's sides with a rail, kerb or parapet; it has no answer for a raised room whose words give it walls. Candidates by their texts: 17201 The Treehouse (leaf-walls), 17221 Lethorien's Tree House (large windows in the east and west walls), 111024 Tree-top Outpost (windows of this little shack), 111030 A Cosy Flet (warm and dry in the fiercest storms), 17805 A Small Alcove, 22528 Flet of the Bards, 22020 The Great Library, 22021 Hall of Celeborn, 97483 Orodreth's Private Bedroom, 111169 House of Gold and Silver (two walls), 113327, 1809 Before the Watchtower, 111431 and 111432 (webbed tunnels). Full word-match list of 31 in storage/bugfix-1226/2048-findings.md, fortifications and views included. Not established: which of these are roofed or how they look in the game. See FEAT.170, MAPEDIT.206 and MAPEDIT.207 for tree-top outposts already made instances. Wait for FIX.2048 to land; same code.
