---
id: "FIX.1587"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1587 — The way up in an elven hall is a mossy boulder stair that covers a window (1496 north, Rivendell-style kit room)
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

## Pictures of 2026-12-23

Seen on bake a7fb8319e3 in <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second/elven-frieze.png. Outcome: a way inside a built elven room is a stair of its own kit, and the window rule leaves out the bay a stair covers.

## Note 2026-12-23

Not the cause of FIX.1590. 1496 up is the room's own way: RoomWaysBuilder.pick_model takes stair_flight_mossy_walled because its tag 'ancient' stands in the room's words, and elven kits have no stair parts (facts way.pick, way.kit_stair). The covered window is the bake's choice of spot and window, so that half needs a bake.

## Rooms to look at

Capture rooms: 1496

## Reserved 2026-12-24

House kit takes this ticket (agreed with Laptop Stabilization and Mapedits on the board, 2026-12-24). Work starts after the cities package feat/house-kit-all-1223 has landed; please do not start it elsewhere.

## Note 2026-12-24

Width and the window (bake rule, left open): the flight in 1496 is the bake's way record (placed_by default, slot ne, size 1.8 x 4.15; bake/ways/placed_ways.py, room_slots.place_in_slot); the game only draws it. To take the space (user, FIX.1590 words) the bake must place a way up of a hall against a wall stretch without a window, wall to far newel with no gap behind, and state that stretch's width in the record's size. It needs the side pieces' wall spans when ways are placed, tests on made-up data for room_slots, and a bake to be seen. Not done here; FIX.1590 covers only the passages FarWays draws in openings.
