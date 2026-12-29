---
id: "FIX.1652"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "3852 shows a pond at the cliff's foot with the stream falling into it, and its ways stay dry"}
topic_plan: "self"
fast_check: "a unit test of pool_shape() for a town room named a pond"
deep_check: "pictures of 3852 after the bake"
worker_size: "large"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Tickets Verification", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1652 — 3852 Small Pond under the Cliff (Fornost) draws no pond: its floor is dry paving with a puddle under the stream
## Goal and scope

Request: the room's own words, 3852: "This pond lies just below the base of the cliff ... gently plunges down into the pond." Found under FIX.1614.
Outcome: 3852 shows a small pond at the cliff's foot under the stream; the ways through the room stay dry ground.
Depends on: FIX.1614 (the cliff, the stream and its hole).
Constraints: the cells, the stream, its hole and the climb of FIX.1614 stay.

## Acceptance

- 3852 shows a pond with an irregular bank on its west side, under the stream.
- The ways to 3851, 3861 and the stable 119734 stay dry.
- Every other room the rule changes is listed first.

## Validation

A unit test of pool_shape() for a town room named a pond; pictures of 3852 after the bake.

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

## Request and finding 2026-12-24

Found while building FIX.1614 (the user, 24 Dec, of the sewer over this place: "you are allowed to fix such things, report though"); its own ticket by the coordinator of FIX.1614. The room, 3852 Small Pond under the Cliff: "This pond lies just below the base of the cliff. A small, decorative stream of water flows through a hole in the side of the cliff a dozen or so feet above the surface, and gently plunges down into the pond." Its contents: "A placid pond is here, inviting you to take a refreshing drink." Now: the room is CITY on the map, so its floor is town paving. No pond is drawn. The only water is the small pool of the wall fall that FIX.1614 adds under the stream (about 2.5 m wide). Cause: bake/room_rules/room_facts/water.py pool_shape() gives a pond floor only where the ground type is one of water or shallow; a CITY room is refused before its name is read, although the name matches POND_WORDS. Wanted: a small pond at the foot of the cliff, on the west side where the stream falls, with an irregular bank and paving or grass round it; a player still walks through from 3851, 3861 and the stable 119734, so it is a pond in a part of the room, not a room of water. Take the cause generally: list first which other rooms of a dry terrain are named a pond or a pool and would change with the rule. The stream, its hole and the climb beside it (FIX.1614) stay.

## Pictures

Capture rooms: 3852

## Finding 2026-12-24: pool_shape() alone cannot fix it; nothing changed

Read on main 95d38da78b, nothing run. The stated cause is only half. pool_shape() (bake/room_rules/room_facts/water.py) does return zero for CITY, but only the water floor draws a pool: terrain_body.gdshaderinc calls pool_margin() under WATER_FLOOR, and 3852 is laid with the land floor (RoomFloor.lay(), terrain type below WATER). A nonzero pool on a CITY room would draw nothing, while GroundField.water_margin() would read it and call the middle of the room shallow water: invisible wading water. So no rule change was made. The pool variant is also centred and round (4.3 to 5.9 of the room's 16), so it gives neither the west side nor dry ways. Needed: a part pond drawn by the land floor (shader), its twin in GroundField (wading, sound), the fact in pool_shape() and tools/found_gd/ground/water_rooms.gd, and a bake. The shader needs compile and picture proof, so it waits for runs. FIX.1614 (cliff, stream, hole) is not on main yet (feat/fornost-cliff-1224). Rooms the town rule would change (map source, terrain CITY, name matches POND_WORDS): 3852; 3915 In the Pool (Fornost, open sky, a warm spring pool one slides into, so it needs its own shape); 13389 Pool of Light (underground, light not water: the rule must leave it out). The same words match 167 rooms of terrain other than WATER, RAPIDS, UNDERWATER (FIELD 50, CAVERN 34, SHALLOW 29, FOREST 18, INDOORS 9, TUNNEL 8, HILLS 7, BRUSH 5, CITY 3, MOUNTAINS 3, ROAD 1; SHALLOW ones may already have a pool); a rule wider than town rooms is a much larger change and was not judged. Next action: with runs open and FIX.1614 landed, give it to a large worker for the land-floor part pond.

## Finding 2026-12-25 (Bugfixing)

No code changed, nothing rendered. No existing part pond on a land floor gives drawing, wading and sound from one fact, so this is the same choice as FIX.692 (real pools in dry rooms). Proposal: decide both together, then one ticket: a part pond in pool_shape(), land.frag and ground_field.gd, the fall's fan dropped where the floor has a pond, a bake. A town rule by name would reach 12 rooms, and most of them want another shape than a round pond. Details: storage/topics/bugfixing-1224b/1652-findings.md. Waits for the user.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Real pools on land floors, with FIX.692. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
