---
id: "FIX.902"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5d978f221a22 2026-12-04"
stage: "shots"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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
