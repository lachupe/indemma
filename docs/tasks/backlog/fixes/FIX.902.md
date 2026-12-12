---
id: "FIX.902"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5d978f221a22 2026-12-04"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.902 — Random exits: fog at the exit (the user: "open side, arrow and random exit fog for randoms")
## Goal and scope

A way to a room not across its side (the night plan's 378 forest and maze exits). The user, 2026-12-04 (taste calls of the 12-03 night plan, relayed by the coordinator; storage/coordinator/DECISIONS.md): "open side, arrow and random exit fog for randoms". The built default stays (an open side and an arrow naming the far room); MUME's random exits (the exit flag RANDOM) get fog at the exit. Where another room's wall stands on the same line, it stays and the way is its marker (Cities' reading, accepted by the coordinator). Caves owns the fog; Cities owns the sides.

Fact and owner: way.random_fog (the fog at a random exit), owner MazeMist (src/runtime/world/maze_mist.gd:random_sides), the existing magic mist of random exits (TODO 3.2, FEAT.93); RoomExits.way_marker() draws the arrow only and points to it

## Acceptance

- Every visible exit flagged RANDOM shows fog at its exit; no other exit does.
- The open side and the arrow stay as built.

## Validation

A smoke on a synthetic room with a RANDOM exit; one look on a real room after the bake.

## Decisions and evidence

Night plan 12-03 Q1; the user's words above.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: this branch (wide3/caves), the commit with `Fixes: FIX.902`
Implemented: no second fog. MazeMist already draws its mist along every side whose exit is RANDOM, wherever the way leads (a way to a room not across its side included: the made-up room 7 of tests/maze_mist_smoke.gd); facts row way.random_fog with its drawn check; way_marker() and MazeMist name the owner
Validation: tests/maze_mist_smoke.gd (synthetic part, run alone): FIX.902 checks, a random way to a room not across its side has the mist at its side, the ordinary ones none; tools/facts.py check
Next action: one look on a real random room after the bake (Old Forest, 17328). Open: MUME's 4 random ways up or down (2 up, 2 down in adra.xml) have no fog (MazeMist's rule: a sheet over the room would hide it); a fog at a random up/down's mouth is a coordinator call
Blockers / unverified: none

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 17328 (the Old Forest: fog at a random exit)
Capture set-up: #hour 12.5

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 17328's random sides are open and misty, but no arrow naming the far room is drawn. Its west way leads to 17325, which lies to the south (not across the west side), yet there is no way marker at any side in 17328-close, play-north or play-south. The only cyan is the player's own ring.

Pictures:
- <storage>/verify/shots-1207-arch/FIX.902/17328-play-north.png
- <storage>/verify/shots-1207-arch/FIX.902/17328-play-south.png
- <storage>/verify/shots-1207-arch/FIX.902/17328-overview.png
- <storage>/verify/shots-1207-arch/FIX.902/17328-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (5d978f221a 2026-12-04 FIX.902: random exits' fog is MazeMist's, one owner (fact way.random_f); not re-verified by picture.
