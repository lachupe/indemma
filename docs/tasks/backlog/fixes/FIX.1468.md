---
id: "FIX.1468"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1468 — An overlay edit in the editor leaves the room's kept wall facts as they were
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

## Found 2026-12-22, by the review of PERF.167's merge (by reading, not reproduced)

src/runtime/editor/props/overlay_editor.gd apply() writes the overlay and rebuilds the room, but RoomFill.settle_knowledge (src/runtime/rooms/room_fill.gd) drops kept facts only for new knowledge or a new layout version. With prepare_wall_facts on, the floor, the own wear, the side kits and the deck arms (deck_ways) of the edited room and its neighbours stay as they were until the next start: a deck added or removed keeps its old arms. Already so on main before PERF.167. Cause to change: an overlay change must unmake the rows of the room and the rooms beside it, by the one rule finds use (forget_closures). Acceptance: after an overlay edit the kept facts of the room and its neighbours equal ShellFacts.of. Related: FIX.1021.
