---
id: "FIX.1919"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit"
verification: {"measurement": "items with n over 1 that place one piece are 0 or named"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate and a picture"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
landed: "7b7655312a93 2026-12-27"
landed_work: "6ede0de0ab97"
review: {"reviewer": "indemma-reviewer subagent", "model": "opus", "day": "2026-12-27", "sha": "31537ff5a1b5", "verdict": "land", "check": ["prop_amounts_smoke"], "remaining": "placed sets stay short of their stated number, as on main (FIX.2054); wrong readings not corrected (FIX.2052, FIX.2053)", "source": "subagent re-review 2026-12-27 after the lead's HOLD at de7f2b8c51; storage/bugfix-1226/1919-findings.md", "topic": {}, "recorded_by": "5e341e68-4e1d-42c8-b985-b59ab043149b", "landed": "7b7655312a93 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1919 — A stated number of benches, shelves or tables draws one when the words do not set them along the walls
## Goal and scope

Request: the House kit lead (session 01a2af8d, board message 09f931ec788d, 2026-12-26): "Yes open separate ticket for lost n with concrete repro, no global fix on town branch."
Outcome: a stated number of an arranged kind is placed also where its words do not set it along the walls. No change to which kinds arrange, or to what counts as along the walls.
Depends on: none
Constraints: the number of pieces is decided in one place (PropAmounts); no per-room exception.

Fact and owner: the number of pieces an item stands as, PropAmounts (src/runtime/rooms/prop_amounts.gd); check `tools/facts.py who prop_amounts` for its row before the fix.

## Finding and repro 2026-12-26

Found by the House kit review of Tharbad's rooms (FEAT.633), read from the code, not run in Godot.

Cause: PropAmounts.expand() (src/runtime/rooms/prop_amounts.gd) makes no copies of an item whose kind has an `arranged` row in data/props/rules.json (banner, bench, column, lamp, shelf, statue, table, torch). It leaves the number to MapProps.arrange_along() (src/runtime/rooms/map_props.gd), which returns -1 unless the words name the kind in the plural and set it along the walls. PropAmounts.arranged_count() then returns 0 for a COUNTED amount. So `n` is lost and one piece stands.

Repro: room 11601 Warehouse. Its baked `shelf@south` has n 2 (evidence 'two solid oak desks') and one shelf is placed. A hand line {prop: bench, n: 2} in 93832 Austere Lodgings ('a long table runs between them, with sturdy wooden benches to either side') also places one bench; the town branch works round it with one line for each piece.

Reach: 295 baked items of the 14:13 bake of 2026-12-26 have n over 1 on these kinds. That is the upper bound, not the number wrong: those whose words do set them along the walls are right.

## Acceptance

- An item with n over 1 of an arranged kind places n pieces (up to the kind's cap and the free floor) when arranging declines, from the bake's reading and from a hand line alike.
- Rooms whose words set the kind along the walls keep their arrangement and are not doubled.
- A room that states one, or no number, does not change.
- No per-room or per-kind exception; the number is decided in one place.
- Failure case: a hand line {prop: bench, n: 2} in a room whose words do not mention walls draws one.

## Validation

Set by tools/task_index.py route.

## Note 2026-12-27

Cured on fix/prop-numbers-1227 @ 7b7655312a9345427ba62573a0df951791b75d84: a counted item gets its copies for every kind, copies past a placed set take own places and stand in no way. 285 of 294 pairs stand their number (89 before), 7 lack floor, 2 hold fewer items. Seen and not cured here: reread answers matched by list position (11601 and 6 more rooms, bake/props/decide.py:745), merge_count adds two mentions of one thing, 37518 counts 24 pulled-down statues. Findings storage/bugfix-1226/1919-findings.md.

## Note 2026-12-27

After review HOLD at 7b7655312a: a placed set is all that stands, arranged kinds stand at most 12, the way rule covers arranged kinds only and has a wiring test. 171 pairs gain 402 pieces; 30 placed sets stay short of their number as on main (37818 columns 6 of 20), a follow-up if the set should grow.

## Note 2026-12-27

Judged tip de7f2b8c51f0579ac63eb19151e873b3582f1e99 (supersedes 7b7655312a): 171 pairs gain 402 pieces, 1438 to 1836; gate --landing passed. The 37818 after picture in storage is from the held version.

## Independent review 2026-12-27 · de7f2b8c51f0 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: opus
- day: 2026-12-27
- sha: de7f2b8c51f0
- verdict: land
- check: prop_amounts_smoke
- remaining: 30 placed sets stay short of their stated number, as on main; wrong readings (37518, rotated reread answers, double mentions) not corrected
- source: subagent review, 2026-12-27, HOLD at 7b7655312a then LAND; storage/bugfix-1226/1919-findings.md
- recorded_by: 5e341e68-4e1d-42c8-b985-b59ab043149b

## Independent review 2026-12-27 · 31537ff5a1b5 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: opus
- day: 2026-12-27
- sha: 31537ff5a1b5
- verdict: land
- check: prop_amounts_smoke
- remaining: placed sets stay short of their stated number, as on main (FIX.2054); wrong readings not corrected (FIX.2052, FIX.2053)
- source: subagent re-review 2026-12-27 after the lead's HOLD at de7f2b8c51; storage/bugfix-1226/1919-findings.md
- recorded_by: 5e341e68-4e1d-42c8-b985-b59ab043149b

## Note 2026-12-27

Judged tip 31537ff5a1b5eccd2246d9af941f8a3dd6c8dc5d, supersedes the de7f2b8c51 note: that tip was held because the copies took floor first and 35 pieces of main went missing (hearths, chairs, rubble); 402 was a wrong net figure. Now further pieces are built last. Every kind, 277 rooms against main: 1438 to 1862, 424 added in 181 room and kind pairs, none lost or moved. New test red on the held code; gate --landing --no-cache passed; review LAND.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
