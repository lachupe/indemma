---
id: "FIX.2082"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["MAPEDIT.1565"]
verification: {"measurement": "the listed water rooms are laid as water or are named with a reason"}
topic_plan: "self"
fast_check: "rule test of the floor terrain"
deep_check: "landing gate and a picture after the bake"
landed: "70cbfd784cc6 2026-12-28"
landed_work: "70cbfd784cc6"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
review: {"reviewer": "fresh Opus subagent", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["test_rock_floor.py"], "source": "bugfix-1226/landed-five-review.md", "landed": "70cbfd784cc6 2026-12-28", "topic": {}, "recorded_by": "9a7686a1-03f3-4834-8fb2-e72fd2753a33"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2082 — Water rooms with natural rock walls are drawn with a dry cave floor, so underground lakes and rivers have no water
## Goal and scope

Request: the user on 100528 (MAPEDIT.1565): 'This is not a city-walls tunnel, this is a natural passage for the river'.
Outcome: a water room with natural rock walls is laid as water, on every map where the floor rule is used; rooms stated dry stay dry.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Rooms of water terrain with natural rock walls (100528, 15310, 121052, 117975 and the listed ones that hold after layer precedence) get their water terrain and a water sheet.
- The count of changed rooms is stated over the whole map, with every listed room that stays dry named with its reason.
- A rule test is red before and green after.
- Rooms stated dry stay dry, and cave rooms that are not water keep their rock floor.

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

## Cause and rooms, 2026-12-27

Cause: bake/room_rules/room_facts/floor.py floor_terrain returns CAVERN for every room in rock_floors (masonry 'natural') before it looks at the room's own terrain, so a WATER, SHALLOW, RAPIDS or UNDERWATER room with natural walls is laid as a dry cave floor and map_terrain builds no water sheet. Mirrors to check: tools/found_gd/rooms/place_floor.gd. Example: MAPEDIT.1565 (100528, the user: 'This is not a city-walls tunnel, this is a natural passage for the river'). Seen dry today on integration/rivendell-finish-1227 @ af5d8bb0da: 100528, 15310 An Underground Lake, 121052 Underground River, 117975 Subterranean River. Rooms (267: water terrain with masonry natural in any overlay layer; not yet checked against layer precedence or rooms stated dry): 785, 1124, 1398, 3156, 3167, 4016, 4017, 5129, 5130, 8160, 8161, 8162, 8339, 8340, 8341, 9182, 9183, 9184, 9185, 9186, 9213, 9214, 9352, 9353, 9354, 9355, 9383, 9419, 9446, 9447, 9448, 9449, 10338, 10339, 11090, 11798, 11799, 12546, 12547, 12548, 12931, 12932, 12933, 13377, 13378, 13379, 13381, 13382, 13386, 14192, 15310, 15603, 15604, 16165, 16245, 17155, 17156, 17157, 17158, 17278, 17667, 17668, 17669, 17670, 17671, 17672, 17673, 17674, 17691, 17693, 17917, 17919, 18156, 18157, 18158, 18159, 18779, 18780, 18781, 18782, 18786, 18787, 18788, 18789, 18790, 21960, 21961, 37329, 37330, 37362, 37363, 37364, 37377, 37561, 37562, 37566, 37569, 37570, 37571, 37572, 37573, 37929, 37930, 37931, 37932, 37933, 37972, 37973, 37974, 38158, 38209, 38210, 38211, 38945, 41067, 41068, 41069, 41070, 41071, 41072, 41073, 41074, 41076, 41077, 41078, 41079, 41080, 41082, 41083, 41084, 41085, 60183, 60184, 60185, 60186, 60187, 60189, 60844, 60846, 60847, 60848, 60849, 60850, 61019, 61020, 61021, 61022, 95029, 95030, 95034, 95051, 95052, 95053, 95054, 95055, 95056, 95077, 95078, 95079, 95080, 95081, 95233, 96432, 96433, 96769, 97961, 97964, 97965, 97966, 98609, 100528, 102318, 103988, 103989, 105432, 105433, 105434, 105435, 105440, 105918, 109292, 109514, 109515, 109519, 110035, 111249, 112311, 112313, 112397, 112621, 113126, 113653, 113654, 113655, 113659, 113790, 115873, 115883, 115884, 115885, 115886, 115892, 115893, 115894, 115991, 115996, 116029, 116030, 116031, 116035, 116036, 116040, 116041, 116042, 116048, 116113, 116198, 116199, 116334, 116348, 116556, 117164, 117165, 117975, 117976, 117977, 117978, 117979, 117980, 117981, 117982, 117983, 118958, 118959, 119131, 119132, 119147, 119150, 119152, 119328, 119358, 119477, 119788, 119833, 120017, 120020, 120025, 120026, 121041, 121042, 121043, 121051, 121052, 121054, 121057, 121058, 121059, 121071, 121072, 121073, 122331, 122347, 122363, 122379, 122443, 122730, 122731. Done looks like: these rooms show their water after a bake, rooms stated dry stay dry, and a test on the floor rule holds it.

## Independent review 2026-12-27 · 4c0443b1483d · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4c0443b1483d
- verdict: land
- check: test_rock_floor.py
- remaining: the water on the listed rooms after the next bake, with a picture
- source: bugfix-1226/2082-review.md
- recorded_by: a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0

## Note 2026-12-27

2026-12-27: fix/cave-water-1227 @ 4c0443b1483d840d50830ec89d26d3c625b1ca05. Over the whole map 82 water rooms were laid CAVERN (43 WATER, 34 UNDERWATER, 3 SHALLOW, 2 RAPIDS); all 82 keep their water with the cure, none of them is stated dry. The other 185 listed rooms are not natural after layer precedence and are already laid as water, 100528 among them on main. 93 joins change whether they cross water. Tests and landing gate passed; needs a bake (3r and what reads it). Not landed; no Fixes line until a bake shows the water. Details: laptop bugfix-1226/2082-findings.md.

## Checked after bake nb4 (2026-12-28)

Pictures a15310, n15310, a121052, a117975 in bugfix-1226/after-nb4-pics: water in all three rooms. 100528 was not pictured.

## Independent review 2026-12-28 · 6bd69ee95379 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_rock_floor.py
- remaining: picture of 100528
- source: bugfix-1226/landed-five-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## 100528 looked at (2026-12-28)

Pictures a100528 and n100528 in bugfix-1226/slope-pics: the same water over a pebble bed as 15310, natural rock round it. rooms.json: floor_terrain WATER, water_kind swim.

## Independent review 2026-12-28 · 6bd69ee95379 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_rock_floor.py
- source: bugfix-1226/landed-five-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
