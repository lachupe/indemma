---
id: "FIX.1919"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit"
---

# FIX.1919 — A stated number of benches, shelves or tables draws one when the words do not set them along the walls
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

## Finding and repro 2026-12-26

Found by the House kit review of Tharbad's rooms (FEAT.633), read from the code, not run in Godot. Cause: PropAmounts.expand() (src/runtime/rooms/prop_amounts.gd) makes no copies of an item whose kind has an `arranged` row in data/props/rules.json (banner, bench, column, lamp, shelf, statue, table, torch). It leaves the number to MapProps.arrange_along() (src/runtime/rooms/map_props.gd), which returns -1 unless the words name the kind in the plural and set it along the walls. PropAmounts.arranged_count() then returns 0 for a COUNTED amount. So `n` is lost and one piece stands. Repro: room 11601 Warehouse. Its baked `shelf@south` has n 2 (evidence 'two solid oak desks') and one shelf is placed. A hand line {prop: bench, n: 2} in 93832 Austere Lodgings ('a long table runs between them, with sturdy wooden benches to either side') also places one bench; the town branch works round it with one line for each piece. Reach: 295 baked items of the 14:13 bake of 2026-12-26 have n over 1 on these kinds. That is the upper bound, not the number wrong: those whose words do set them along the walls are right.

## Acceptance

- An item with n over 1 of an arranged kind places n pieces (up to the kind's cap and the free floor) when arranging declines, from the bake's reading and from a hand line alike. - Rooms whose words set the kind along the walls keep their arrangement and are not doubled. - A room that states one, or no number, does not change. - No per-room or per-kind exception; the number is decided in one place. - Failure case: a hand line {prop: bench, n: 2} in a room whose words do not mention walls draws one.
