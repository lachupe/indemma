---
id: "FIX.1619"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Places with level doors more than 2.4 m apart fall from 34 of 110, and every one left has a slope its rooms' words or the land name"}
topic_plan: "self"
fast_check: "Unit test: two doors of one place on level ground solve to within the land's slope of each other"
deep_check: "Solve the whole map and count places whose level doors stand more than 2.4 m apart, before and after"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "ff10363427", "verdict": "hold", "check": ["test_door_heights.py", "test_window_problem.py"], "remaining": "acceptance 1-3 measured on whole-map heights", "source": "storage/topics/bugfixing-1224b/review-independent-1619.md", "holders": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1619 — The height solver ties no two doors of one place to each other

## Goal and scope

The height solver gives each door room of a place its height from its own neighbours. Nothing ties two doors of one place to each other, so a
place can have one gate far above the other though its words name no climb. Find the rule in the solver that lets the doors of one place
follow the slope of the land between them. No hand height for single places, no clamp.

## Acceptance

- Of 110 places with several doors on level ground, 34 have doors more than 2.4 m apart today. After the rule each one still over 2.4 m
  has a reason: the slope of the land there, or its rooms' words.
- 14094 and 14095, the two gates of the village at 13964, stand as far apart as the slope between them, about 4 to 5 m, not 8.25.
- The neighbours of a moved door keep steps the player can walk.

## Validation

A unit test of the new solver rule with two doors of one place; the count of the places before and after a whole-map solve.

## Decisions and evidence

- Measured by the review of FIX.976 on the release heights of 2026-12-22. Floors: 14095 is 42.33, 14094 is 34.08.
- The doubtful room is 14094. It stands 2.1 m below the stream 14105 (36.17); its text says "The murmuring sounds of a small stream can be heard
  north of here". 14095 stands 1.8 m above its own stream 14096 (40.55). The row north rises 4.4 m over the same two cells.
- The village is not on level ground. 13964: "The village lies on the very slopes of the Misty Mountains, just beneath the steep rock faces."
- 14093 (32.31) and 14101 (32.29) are the neighbours to watch if 14094 rises.
- 13716 against its place is no fault: 4.92 m between the doors, and the land rises 4.6 there anyway.
- House kit decided, 2026-12-23: no hand height for this one village; it is repaired with the cause.
- Found with FIX.976; it holds the measurements of the sides.

## Note 2026-12-24

Branch fix/1619-refix-1224 @ ff10363427 (pushed, NOT gated, no PLEASE LAND). Cause: the solve related a door room only to its own exit neighbours; exits into the space are dropped, so doors of one place drifted apart (14094 down, 14095 up). Change: door_pairs()/tie_doors() in bake/inputs/way_in.py, used in the first solve (room_heights()): a spring of weight 2 to the rise of the land (prior with terrain lift) between two doors of one space within 16 cells, not joined by an exit, silent rooms left out; no hand height, no clamp. Both constants are untuned estimates. UNRUN: tests (tests/test_door_heights.py new, tests/test_window_problem.py updated), gate, bake, acceptance 1-3 (the 34 places over 2.4 m, the 14094/14095 gap, neighbours' steps), and the later steps (story_enforce, water) may still move doors. Wakes: step 5h height windows (all solve again; code changed), then whatever follows changed floors (step 5 on) - not computed with bake.needs (worktree not set up).

## Note 2026-12-25

Review 2026-12-25 of ff10363427, left out of the bake: HOLD. It moves floors across the map with untuned weights and acceptance lines 1-3 are unmeasured. It needs a whole-map height solve with counts before and after.

## Independent review 2026-12-25 · ff10363427 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: ff10363427
- verdict: hold
- check: test_door_heights.py, test_window_problem.py
- remaining: acceptance 1-3 measured on whole-map heights
- source: storage/topics/bugfixing-1224b/review-independent-1619.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-25

2026-12-25 (Bugfixing): the door tie is DROPPED by measurement (fix/1619-measured-1225 @ 356333e50c, bake/tools/door_heights_census.py, the height solve alone on the rented machine; findings storage/topics/bugfixing-1224b/1619-findings.md). In each of the three forms (2.0 per pair, 2.0 shared, 1.0 per pair) the places whose doors stand more than 2.4 m apart stay 30 of 109, as without it; 14094/14095 only goes from 9.1 to 7.4 m; 14 to 16 more exits go over their limit (11 cured), and 3,300 to 3,400 rooms move, up to 5.1 m (Tharbad 184 to 272, Grey Havens 120 to 127, Fornost 72 to 77). Cause named instead: after the first solve only 5 places are over 2.4 m; 25 more come from the later stages (hill faces, clamps, water, storeys). Do not land fix/1619-refix-1224. Next: find which later stage parts the doors of one place, starting at 14094/14095. Not proven: final baked floors (trial pass without shifts); the ticket's 110/34 are met only roughly (109/30).

## Note 2026-12-25

2026-12-25 (Bugfixing), step 2, fix/1619-measured-1225 @ 0cf5e0ce10 (door_heights_census.py --stages, bake/tools/door_stages.py): where the doors of the 30 places first part by more than 2.4 m: storeys 10, hill faces 8, river 5, first solve 4, water 1, canyons 1 (lair-115162, 7.65 m), channel cut 1. By terrain only, the rooms' words were not read: river, water and channel cut are mostly right; storeys, hill faces and first solve are about half right (a hill door above a cave floor) and half faults; the canyon case is a fault. 14094/14095 are not doors of any of the 30 places. Worker's proposal: in the storey stage (story_enforce) bring the open-land door within 2.4 m of the indoor or cave doors, never the reverse; 10 to 18 places, 40 to 60 lines, may drag hill faces down. Not built: first the rooms' words of the storey and hill groups must say which gaps are right (list in 1619-findings.md).

## Note 2026-12-25

2026-12-25 (Bugfixing), step 3, the rooms' words read for the 30 places (storage/topics/bugfixing-1224b/1619-words.md): in 16 places the words or an up/down exit WANT the difference, 7 are faults, 7 name nothing. Faults: at-a-huge-dead-tree 8.38 m ('its flat surface'), stone-walled-corridor-2 4.70 m, the lair 3.55 m, a-partly-roofless-room 3.51 m ('a flat landscape'), inside-a-small-barn 3.27 m, inside-the-dam 3.19 m (its way down climbs 3 m), and one more in the table; valley-cave is right in kind but 16 m is far too much. No single rule fits: tying doors where no climb is named misses four of the seven and catches the seven unclear ones. Decision (Bugfixing, not the user): no solver rule; the ticket is parked. If wanted, the seven faults are treated one by one as map edits, dead tree first.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: 7 faults left to map edits; census tool unlanded (0cf5e0ce10). A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
