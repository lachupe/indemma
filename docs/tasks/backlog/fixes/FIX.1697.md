---
id: "FIX.1697"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit track"
verification: {"scenario": "Every wall bay foot of sentry house 93651 reaches the ground with no water or sky showing under south wall west end"}
topic_plan: "self"
fast_check: "foot height check on 93651 bays"
deep_check: "rented picture of 93651 from user camera"
landed: "d2a5fd5b6dd5 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "3c50e5ac8308", "verdict": "land", "check": ["test_side_kits.py"], "remaining": "Needs its bake (5, 7, 7s and followers), then pictures of 93651.", "source": "storage/topics/bugfixing-1224b/review-independent-1697.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "d2a5fd5b6dd5 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1697"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1697 — Sentry house 93651: the south wall's west bay has a short foot and water shows under it
## Goal and scope

Request: the user's words in the game on room 93651: "terrain is drawing through the ground". Found while checking the cure of FIX.1685.
Outcome: at the west end of the south wall of room 93651 (Inside a Small Stone Building, sentry house before the north gate of Tharbad), the wall bay's foot ends higher than its neighbours' and the river water shows under it as a dark triangle. The land under the floor used to hide it; since FIX.1685 the land is cut there.
Depends on: FIX.1685.
Constraints: no archway; hidden ways stay hidden; check the ceiling in the picture too.

Fact and owner: no new fact; likely owner RoomGroundFrame.foot_at and RoomGroundFrame.reach_to_ground (src/runtime/rooms/room_ground_frame.gd).

## Acceptance

- The foot of every wall bay of 93651 reaches the ground below it, so no water or sky shows under the south wall's west end (pixel 600,632 of the picture f-93651-user.png of run 051438 shows the triangle).
- Bree and the Prancing Pony load no slower.

## Validation

Read the foot heights of the bays of 93651 against the ground they stand on; one rented picture run from the user's camera of 93651, opened and described, and the room's ceiling checked.

## Decisions and evidence

The triangle is absent on the base 93b368f368 and present on the cure runs of fix/sentry-floor-1685-1225. The cause (short foot, not the cut) is the coordinator's reading of the picture and is not proved.

## Handoff / resume

Updated: 2026-12-25
Commit: none
Implemented: nothing yet
Validation: none
Next action: Find the foot height of that bay with the owner above, then fix it.
Blockers / unverified: cause unproved

## Independent review 2026-12-26 · 3c50e5ac8308 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 3c50e5ac8308
- verdict: land
- check: test_side_kits.py
- remaining: Needs its bake (5, 7, 7s and followers), then pictures of 93651.
- source: storage/topics/bugfixing-1224b/review-independent-1697.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
