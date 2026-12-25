---
id: "FIX.945"
kind: "fix"
status: "done"
priority: "P3"
area: "look/doors"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.945 — A forest door's leaf drawn as a flat untextured slab with no frame (111448 S)
## Goal and scope

Found judging the FIX.922 development pictures (storage verify new-1205b, 111448 S, main 5d85bc93e). A forest room's DELAYED door
(111448:south|111647:north, kind door, square opening 1.2 x 2.2, no wall kit) is drawn as a flat brown slab with no texture and no frame,
standing alone between rocks. Its form fits (square in square, door_fit passes); the look does not read as a door.

Fact and owner: way.side_drawn (src/runtime/rooms/way_object.gd:filling, what fills the window; the leaf node and its material are WayObject.leaf_node()).

## Acceptance

- A leaf with no wall kit in a natural place reads as a door: a material with a texture and a frame or posts (the plank door between posts
  WayObject draws elsewhere), one rule for every such leaf.

## Validation

A view of 111448 facing south after the bake; door_fit unchanged.

Named checks: a new test: test_leaf_reads_as_door.py (to be written by the fix: a leaf with no wall kit in a natural place gets a textured material and a frame or posts).

## Decisions and evidence

Picture: <storage>/verify/new-1205b/pics/FIX_922_door_form__111448S-eyes.png. P3 (the Coordinator, 2026-12-05).

## Handoff / resume

Updated: 2026-12-05
Commit: none
Implemented: nothing yet
Validation: none
Next action: read why this leaf gets no texture or posts (WayObject's leaf for a door with no kit wall) and whether it is the same for every forest door.
Blockers / unverified: none

## Capture

Capture rooms: 111448
Look from the south at the door.
## State 2026-12-17 (old bugs batch 21)

The way has changed since the 12-05 picture: today's ways.json row 111448:south|111647:north stands in a cliff face's
course (both faces `wall: course:cliff_face`, flanks 2.99 and 5.21), so it no longer stands alone and takes no free frame
(way_records.free_frame() draws posts only where no course stands either side). Its leaf is `plank`, material `iron`, look
`rock`; FIX.794 and FIX.1199 (12-16, 12-17) changed how a leaf is seated and covered. Whether it now reads as a door needs
a picture.
Picture wanted on today's main: 111448 eyes facing south (the door in the cliff face, closed).

## Reconciled 2026-12-18 (Stabilize)

Verification. No fix of its own: since the 12-05 picture the way stands in a cliff face's course (111448:south|111647:north) and
FIX.794 and FIX.1199 changed how a leaf is seated and covered; bakes have run since (release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53)). A picture decides whether it is still real.
Look at: 111448 eyes facing south, the closed door reads as a framed door in the cliff, not a flat untextured slab. No `landed:`:
capture by id.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
