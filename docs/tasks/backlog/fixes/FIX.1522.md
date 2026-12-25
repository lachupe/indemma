---
id: "FIX.1522"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "4602 north shows a door in the rock at the foot of the cliff"}
topic_plan: "self"
fast_check: "test_edges_door_look.py, test_leaf_seat.py"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1522"]
landed: "dc15b13954bd 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "fresh reviewer FIX.1522", "day": "2026-12-24", "sha": "dc15b13954bd", "verdict": "land", "check": ["test_leaf_seat.py", "test_edges_door_look.py"], "source": "storage/topics/bugfixing-1223/review-1522.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "dc15b13954bd 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1522 — A hand's rock door between two rooms of the land has no rock face: 4602 In Front of a Big Cliff
## Goal and scope

Request: the user, 2026-12-05, of 4602 In Front of a Big Cliff (MAPEDIT.1364): "Yes, 4602 it was. Stupid room, but actually specifies that you stand in front of a cliff!" and "And our map has no cliff :(".
The wish that the hidden way north is a door in the rock and not a thicket is MAPEDIT.1364's own reading of the words, not the user's.
Outcome: a hand's `door_looks` "rockdoor" (or "inlay") on a way between two rooms of the land shows a door in the cliff at the cliff's foot, with the cliff closed beside it.
The three rock doors that work (113001, 14967, 15279) all lead into a cave; this is the first between two rooms of the land.
Depends on: MAPEDIT.1364 (the cliff itself, in the 13:00 bake of 2026-12-22 without the rock door).
Constraints: no wall check is loosened (T8 "seat unlaid", FIX.907); one answer about one door.

Fact and owner: none new; the door's look and leaf are `bake/edges/door_look.py`'s.

## Acceptance

- Made-up case: a way between two rooms of the land with a stone side, a door named for growth and a hand's look "rockdoor" has the leaf "rockdoor", not a thicket.
- Made-up case: the front of that way belongs to the lower room, the cliff's foot.
- The side stage finds the rock face as the wall the leaf sits in: no T8, no ordinary wall beside it.
- 4602's `door_looks` row goes back in, and its north shows a door in the rock.

## Validation

Named checks: `test_edges_door_look.py`, `test_leaf_seat.py`, and a test of `building_fronts.fronts_of()` for the foot. The room on a picture from the south after the bake.

## Decisions and evidence

- 2026-12-22, Bake session: found when T8 stopped the 13:00 bake at 7s. Three causes, read in the code and seen in that bake's files:
  1. `door_look.py` `made_of()` reads the door's word ("bushes", growth) before the hand's look where the side is stone, so the leaf stays a thicket;
  2. `building_fronts.fronts_of()` takes the door's `face`, here a = 3431, the top of the cliff, not 4602 at its foot;
  3. no rock face was seated in the land for the way (`mouth_seats.json` names 113001, 14967 and 15279 only), while `beyond()` already calls the way a model's, so the plan lays no wall beside it.
- The row was taken out of `layout_hand.json` for that bake (1bc7c073af); the cliff's height rows stay.
- Evidence: `<storage>/bake-review-1221/checks/red7s/` (`probe1.txt` with the row, `probe2.txt` without).

## Handoff / resume

Updated: 2026-12-22 15:40 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: whether more than these three places need a change

## Note 2026-12-24

Capture rooms: 4602

## Independent review 2026-12-24 · dc15b13954bd · fresh reviewer FIX.1522

- reviewer: fresh reviewer FIX.1522
- day: 2026-12-24
- sha: dc15b13954bd
- verdict: land
- check: test_leaf_seat.py, test_edges_door_look.py
- source: storage/topics/bugfixing-1223/review-1522.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Finished for the next bake: in the joint branch fix/bugfixing-bake-b-1224. After the bake look at 4602 north, and at the three old rock doors 14967, 15279 and 113001, which must look as before.

## Note 2026-12-24

2026-12-24: review of the found tool's mirror, low finding, left open: boundary.stated_side() works the side out again from room == rid, so a side that leads back to its own room with only the opposite side stated would raise KeyError. No such row in the data.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
