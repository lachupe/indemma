---
id: "FEAT.752"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the baked village in the game: ring, gate by the door's state, log houses, street, fountain"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_vale_parts tests.test_log_houses tests.test_gate_assembly"
deep_check: "the landing package's bake and the town pictures of Ingrove"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "Ingrove"]
landed: "d990cef4e063 2026-12-26"
landed_work: "80659811b51f"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.752 — The Beorning walled village in the Vale of Anduin on the house kit: green wall, gate, houses
## Goal and scope

Request: the user, 2026-12-24 (below), and the same day for all houses: "If you have everything ready, go on and reshape all houses, forts, villages out there"; "keep performance in mind. We need LODs, we need looks"; "Never put a single archway anywhere. Never"; "The window are quite nice, nut often face in the direction of a wall, other building or in the instance into the rock"; "Draw everything non secret the player can see."
Outcome: Ingrove (rooms 9548 to 9573, 103304, 113527 and its gate 104493) as one Beorning village: a closed living wall of thorn and vine with a gate that cannot be told from it when shut, log houses with thatch, the guardroom 9549 with its watch platform 9550 up a tree, a round-stone street with the bear picture at 9572, the bear fountain, the cage, the training yard, the park with its spring, the cave mouth of 113527 and the green lanterns of 9556 at night. Outside, at cell 499,-75, today's village icon stays: the village in small with its own gate comes with the city miniatures (feat/city-miniatures-1224; hand-off in the topic's folder feat-633/review-43/claude-1221/vale-small-village-handoff.md). Bree, Tharbad, Fornost and the elven places stay as they are. The trees' crowns are not part of this ticket.
Depends on: none
Constraints: ADR 0504 (hidden ways stay hidden), ADR 0212 (one owner per fact), docs/current/house-parts.md; a door's state is MUME's own, nothing invented for day and night.

Fact and owner: no new fact; the ring is `ring_course` (layout), the gate `data/props/gate_assembly.json`, the houses' look `data/house_kit/log_houses.json`.

## Acceptance

- The village is closed all round by the living wall; from before the wall with the door shut, the gate cannot be picked out.
- With the door open in MUME, the two leaves stand open at 9548; with it shut they are shut.
- Each house of Ingrove, the smithy 9552/103304 and the guardroom 9549 too, is of round logs under thatch, has its door on the side of its exit, and no window looks at the wall or at a house that touches it.
- 9572 shows a black bear in the stones, looking west with its head raised; 9570 a granite bear in a round basin; 9573 an iron cage at the chieftain's wall.
- 9550 is a platform up a tree with a ladder beside the guardroom, not a tower; 9556 has a green light at night and none by day.
- No arch stands anywhere in the village.
- No hidden way (9548 west, 9553 east, 9554 west, 9573 west) can be seen from outside.
- The files of Bree, Tharbad, Fornost and the elven places are the same before and after.

## Validation

Fast: tests/test_vale_parts.py, tests/test_log_houses.py, tests/test_gate_assembly.py, tests/test_house_lab.py.
Deep: the package's bake with the ring round `space:homestead-road`, then the pictures of the village in the game.
Visual: pictures of the lab scene in the topic's folder feat-633/review-43/claude-1221/vale-pics.

## Request, 2026-12-24

The user, 2026-12-24, to House kit: "Start 2 parallel sessions on lorien city and vale city (near beorn) / Oh and one more session on the dol guldurs settlement!" Place: rooms 9548 to 9573 and 103304. Branch feat/vale-village-1224.

## State 2026-12-24 evening

Built whole on feat/vale-village-1224 @ 1efe648775; pictures vale-pics/village-*.png. Lands with the bake after tonight's. The tree cure in RoomTrees.model_material reaches every lone room up a tree: picture one elsewhere first.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
