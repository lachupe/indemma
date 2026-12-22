---
id: "FIX.430"
kind: "fix"
status: "done"
priority: "P2"
area: "rooms/doors"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.430 — 12926 darkness and 2426's front wall: grey slab doors; an opened darkness shows no doorway down
## Goal and scope

12926: the door is a grey slab with a lighter side; when "darkness" opens there is no real opening, no doorway downwards. 2426 (beside smial 2431, FIX.401): a front wall across its door, with a grey slab.
The grey slabs are probably FEAT.217's unbaked stand-in (main's edges were never rebaked for the follow-up: FIX.428).

## Acceptance

- After the edge rebake neither door is the unbaked stand-in.
- 12926's opened way shows a doorway going down (the way's climb), not a slab in a wall.
- 2426's door is not walled across.

## Validation

door smokes; off-screen pictures of both.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md).

## Handoff / resume

Updated: 2026-11-10 CET (branch fix/430-way-down)
- The way down of 12926: FIXED (client rule). Cause: in a surfaced room the land is not cut, so a way down's flight lies under
  the land; WayBuilder.build_room() drew its opening (a mouth) only where MapRoomView.buried_way() found the way WHOLLY under the
  land, and a flight's top tread stands at the floor (0.16 over the land at 12926), so it never counted: the opened lid lifted off
  the bare rim of the stairwell on flat ground. (12929 not being straight under played no part: the stairs are drawn in 12926.)
- Rule: a way down whose pieces lie mostly under the land (buried_way(): their middle under it) shows its own opening on the land,
  WayBuilder.throat(): "Mouth" with "Dark" (the hole the way cuts, RoomWays.hole()) and "Way" (the edge's way going into the dark:
  treads for stairs/slope/winding/climb, rails and rungs for a ladder/rope ladder/trapdoor, a rope). The lid lies on it, open or
  shut as the game says. Other mouths (deep built floors, water) keep the stone ring. Checked in tests/door_ways_down_smoke.gd
  (12926 opened, and every surfaced room built round it; red before: 12926, 12638, 12636); ways_ends_smoke's 101262 mouth check
  reads the dark. Pictures: storage/captures/fix430-down/before-12926-open-*.png, after-12926-open-*.png.
Validation: see the commit's gate.
Next action: P2.2's found_of() (another session's file, door_look.gd).

Updated: 2026-11-10 CET (re-check on main ea7b20319, branch fix/429-432-relook)
- Unbaked stand-in: DONE by the landings. Both faces have baked records (edges.json.gz doors["12926:down"]: leaf trapdoor, material
  timber, hidden, found_leaf rock; doors["2426:north"]: leaf plank, material timber, hidden, found_leaf rock, walled false).
- The grey slabs: FIXED (client rule). The game still drew every secret plank door as a grey leaf ("48545a") in a silver-blue frame
  ("91b1b0") (RoomDoors.build_box_doorway()) and every secret lid as a slab of stone with silver-blue rails (RoomExits.build_vertical_door()),
  whatever the record said. Rule: a secret door looks as its record says (FEAT.217): the box door keeps its timber and trim; a lid's
  leaf is of its record's material, or found its found_material (RoomExits.lid_of_stone(), DoorLeafDispatch.state_look()); the secret
  shows only in its label's colour. The old doors_smoke check of the silver-blue/grey colours is deleted; the lid rule is checked in
  tests/door_leaf_dispatch_smoke.gd. Before storage/captures/relook-1110/before/b430-2426-north.png, b430-12926-orbit.png, b430-12926-down.png; opened
  storage/captures/relook-1110/before-open/b430-2426-open-north.png (2426's door opens through: not walled across), b430-12926-open-orbit.png; after
  storage/captures/relook-1110/after/a430-2426-north.png, a430-12926-orbit.png.
- 2426's "front wall across its door": the wall is 2430's house front (the bake's side, closure stone) with the door in its arch; opened
  it is a way through. Nothing changed; reopen with what is wrong if the user still sees a wall across.
- For P2.2: once found, both doors would show the rock's own face (found_leaf "rock", "D4: the rock's own face"): DoorLook.found_of()
  falls through to rock for a secret with no kit wall and no rock or growth family. 2426:north is a plank door in a built house front
  (closure stone, door leaf plank) and 12926:down a timber trapdoor in a field: a built face should find a "stonedoor" slab of its wall
  (or keep its own leaf), a lid in open ground its own lid (or earth), not "rock". Fix in src/shared/rooms/door_look.gd found_of(), rebake edges.
- (Fixed above, branch fix/430-way-down) Was open: the opened "darkness" shows no doorway down. Opened, the lid lifts off two rails on flat ground; no hole or stair is drawn
  (edge 12926:down|12929:up: kind vertical, way {kind stairs, material stone, origin words}; 12929 lies 5 cells away at (312,-170)).
  Cause not found in this job: start at MapRoomView.build_vertical_exit() / WayBuilder.build() for 12926 down.
Validation: quick_gate PASSED.
Next action: P2.2's found_of(); then the way down of 12926.

(Older handoff below, history.)


Updated: 2026-11-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: check both after FIX.428's rebake lands; then the doorway down
Blockers / unverified: none

Kept for now (2026-11-11, the user via the coordinator, "not sure what it is"): the game's own mark on a secret plank door, a grey leaf in a silver-blue frame, is restored (fix/secret-frame-restore). It dates from the first import of the client (6acf872dc, 2026-09-20): before the bake decided door looks, the game marked a door MUME calls secret this way, so the player could tell it from an ordinary one once its way was known. The trapdoor's look stays the bake's. The user decides later whether the mark stays, now that FIX.434's cover hides a secret from the side it is hidden from.

Epic: FEAT.272 (exits down and up), 2026-11-17

Capture rooms: 12926, 2426

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 12926 still shows a dark grey slab door on the ground with no doorway.

Look at: 12926 door with darkness opened; 2426 front wall beside smial 2431

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/FIX.430/12926-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/FIX.430/12926-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/FIX.430/12926-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): 12926 way-down opening landed (31ba4d145, c90fa7858); verified 2026-11-27 failed: 12926 still a dark grey slab door on the ground with no doorway (FEAT.272 epic, FIX.725 related). Owner: other: doors and ways down (FEAT.272). Table: docs/tasks/triage-stale-1130.md.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 7896a22ce6 no grey secret plank; 31ba4d145 landed; verify 11-27 failed
