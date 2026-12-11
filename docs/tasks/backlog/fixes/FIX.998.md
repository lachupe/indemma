---
id: "FIX.998"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.998 — 113197 (a camp of tents and a ruined shed): the room group is drawn as flat olive rectangles cut sharply from the land, with dark blue squares under the tents and the shed (floors missing or in a water or void colour)
## Goal and scope

The user, 2026-12-08, on the FIX.969 redo picture `<storage>/fix969/redo/marked-113197-top.png` (24 m top view): "ground is broken". Room 113197: the group of rooms is drawn as flat olive rectangles sharply cut from the land around them, with four DARK BLUE squares (under both tents, under the ruined shed, one empty one on the east side): floors missing or drawn in a water or void colour.

First check (the Bake coordinator's word): is it only the laptop's capture checkout (a stale world, no native core), or the shipped world? One view of 113197 on the test machine settles it; the test machine is busy with the PERF.38 GPU proof, so it waits for the proof's end. If it is the shipped world: find which floor kind or plate is drawn blue and fix its owner; if it is the capture checkout: say so here and close.

Fact and owner: the floors of a room group (`RoomGround`, the plates); to be named by the diagnosis.

## Acceptance

- 113197 and the rooms beside it are drawn with floors in land or ground colour, no blue squares, edges blending with the land.
- The same check holds for the other room groups of this kind (a rule on the world, not on this room).

## Validation

A view of 113197 on the test machine (the shipped world), then the fix's own rule test; pictures by the verifier.

## Covers

| request | room | the user's words | picture |
|---|---|---|---|
| c4a630448ffc72babc4c5b0b47c6e246 (2026-12-10, the user's install 86c4c606) | Old East Road 5942 | "terrain under the model is missing" | `<keep>/finds/request-pictures/c4a630448ffc72babc4c5b0b47c6e246.webp` |
| 63fa2b3d0611567a8ebb38ea1e6986c7 (2026-12-10, the user's install 86c4c606) | Olly's Tavern 3906 | "broken walls, ground and space to the west" | `<keep>/finds/request-pictures/63fa2b3d0611567a8ebb38ea1e6986c7.webp` |

5942: the half-timbered house north of the Old East Road stands on a flat dark-blue rectangle (four cell squares, dashed seams)
cut sharply from the grass, no land drawn under or around the model: the same class as 113197's dark-blue squares under the tents
and the shed (a room group's floor missing or drawn in a void colour where a model stands).

## Decisions and evidence

- Picture: `<storage>/fix969/redo/marked-113197-top.png` (development, laptop checkout, main 44a01ac9f). Related: FIX.969.
