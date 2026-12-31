---
id: "BAKE.190"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "the next bake that runs 8t takes about a third of 327 s for the room tiles"}
topic_plan: "self"
fast_check: "tests/room_tiles_smoke.gd, tests/land_hang_measure_smoke.gd"
deep_check: "every room, foot and dial equal to before over the whole map (done 2026-12-25); next bake"
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97", "Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.190 — Room tiles: one global change makes all 70,810 room families again, 327 of the 1,807 seconds of the bake of 12-25
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: step 8t, 265-438 s in each of the four last bakes, costs a third of its processor time and uses more of the machine. The tiles stay the same, byte for byte.
Depends on: none for the first part; the narrower key (second part) needs BAKE.184.
Constraints: ADR 0256, 0362.

Fact and owner: none changes.

## Acceptance

- Every room's families, stamps, asks, reads, numbers, the footprints, the dial and the table parts read are equal before and after.
- The processor seconds of a full run fall to at most half.

## Validation

Fast: tests/test_room_tiles.py, tests/test_room_tiles_stamps.py, tests/test_bake_recipe.py, land_hang_measure_smoke, room_tiles_smoke, fill_facts_wait_smoke.
Deeper: a full run before and after, compared room by room.

## Decisions and evidence

Function profile of 300 rooms, 2026-12-25: half of the time read the land's height under each plant (33 points each, 1.9 million points through four small functions), a sixth looked up the same plant kinds 800,000 times, a tenth prepared the trees' facts, twice per room.
First part: heights of a batch from one window of the land, each kind looked up once per process, one prepared site for both kits, shards that claim blocks of 128 rooms, at most 5 in place of 3.
Full run on the rented machine, 3 shards each: 1056 processor seconds before, 368 after; 29,864 rooms equal in every field.
Second full run, on the step's final code, 5 shards against 3 old ones, on a loaded machine: 187 s in place of 400 s; every room, the feet and the dial equal. Two of the five shards got a slot only when no block was left, and ended at once.
Second part, open: a changed table row or world file makes only the families that read it.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: perf/190-room-tiles-1225 @ 8aa3603c73e941db358e1cb9bf59b6d82bbe78c7
Implemented: the first part
Validation: Python tests of the step; both full comparisons; land_hang_measure_smoke and room_tiles_smoke on this commit
Review: independent, 2026-12-25, land after fixes; fixed. Open and low: no Godot test of the blocks the shards claim, only the full runs
Next action: the coordinator lands it with a bake; then the second part, after BAKE.184
Blockers / unverified: not baked; the time with 5 shards on arch is not measured

## Note 2026-12-25

Measured in nb1225 (<storage>/bake-logs/20261225-081519-world/step8t.log): 'producer, tables or global world input changed (global)', 70,810 families seen, 70,810 made, 0 stamps kept, 324 s in 3 Godot shards. It was the longest step of that bake. BAKE.149 stopped the needless repeat after a bake that kept the tiles; it did not split the global key (bake/room_tiles/produce.py, global_key over code, data and files). Outcome: a changed table row or world file makes only the families that read it. Compare the tiles byte for byte with a full run. Do BAKE.184 (a tree's stamp samples the land too coarsely) first, or a narrower key can keep a stale tree.

## Note 2026-12-27

Part 2 measured 2026-12-27, not built: producer code is the dominant cause of the global run. 9 of 14 release-bake pairs changed the 8t GDScript closure (all 5 since 12-24); none changed a step table without code, and a code change drops every stamp. World files alone already keep stamps. Part 1: 95 and 102 s against 327 s. Evidence: <storage>/topics/bake-190b-1227/findings.md

## Closing reason 2026-12-31

On main: 13c41e777c and 8aa3603c73. Step 8t took 97 s on 31 December, 327 s on 25 December. The narrower key was measured on 27 December and is not worth building.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
