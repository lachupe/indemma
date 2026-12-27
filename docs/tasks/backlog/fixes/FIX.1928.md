---
id: "FIX.1928"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
closed: "2026-12-27"
---

# FIX.1928 — Furniture cannot stand by the walls of a room wider than one cell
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

## Cause (study of 2026-12-26)

bake/layout_py/overlay_check.py ROOM_HALF allows floor rows only up to 8 units from the middle; the limit should come from the room's own size. FEAT.776 halls: 112066, 13907, 13908, 13911, 111725, 111726, 111730, 8122, 107801, 20790, 119144, 119278, 119283, 105775, 109581. Study: storage/topics/goblin-shape/round-1226/41-picture-faults-REPORT.md (arch), pictures shots/nb1226.

## Note 2026-12-27

Not a fault (27 Dec, independent review and own check). A room of several cells is drawn by scaling one cell (RectIndex.size_basis on the room view, map_window.gd), so a hand row's at is in the room's one-cell frame: 8 is the wall whatever the room's size. The limit of 8 already reaches every wall; raising it by dims would draw pieces outside the room. fix/room-size-limit-1928-1227 @ 8c1d627e93 must not land. Measured today: the hand pieces of the FEAT.776 halls listed here stand on open floor inside their rooms.
