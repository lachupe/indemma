---
id: "FIX.1652"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
worker_size: "small"
verification: {"visual": "3852 shows a pond at the cliff's foot with the stream falling into it, and its ways stay dry"}
topic_plan: "self"
fast_check: "a unit test of pool_shape() for a town room named a pond"
deep_check: "pictures of 3852 after the bake"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1652-refix-1224"
worktree: "mume3d-refix-i"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-i", "branch": "fix/1652-refix-1224", "started": "2026-12-24T18:30:22Z"}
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
