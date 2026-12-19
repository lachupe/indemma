---
id: "FIX.432"
kind: "fix"
status: "open"
priority: "P1"
area: "rooms/exits"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "main"
stage_note: "Laptop stabilization round 2, 2026-12-19"
assignment: {"session": "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T10:03:22Z"}
---

# FIX.432 — The exit out of 5532 is unrecognisable: only some rock on the ground
## Goal and scope

The exit out of 5532 isn't recognisable: just some rock on the ground.

## Acceptance

- The way out of 5532 reads as a way (an opening, a path or a mouth per the edge record), not loose rock.

## Validation

a picture before/after; the smoke of whatever rule it turns out to be.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md).

## Handoff / resume

Updated: 2026-11-10 CET (re-check on main ea7b20319, branch fix/429-432-relook)
The drawers: inside, 5532:east is the bake's side (SideDraw: kit_a cave, doorway cavekit/gate-rock, leaf heap "looserocks"): a cave arch
with a heap of rock in it, opening to the field; it reads as a way (storage/captures/relook-1110/before/b432-east.png, storage/captures/relook-1110/before-open/b432-open-east.png).
Outside, 5533:west is the Portal's front (edge 5532:east|5533:west: kind drawn, way_kind portal, portal {face b, icon cave, look model,
natural, space space:shallow-cave-2}): PortalIcon -> CaveHole, a hole on flat ground in a boulder ring, under the hidden door's cover
(doors["5533:west"]: leaf heap, cover rocks, found_leaf boulder). That is the "rock on the ground" (storage/captures/relook-1110/before/b432-5533-west.png;
opened, storage/captures/relook-1110/before-open/b432-open-5533-west.png, identical: the cover does not part in the capture).
For P2.2: the words of 5533 ("A high cliff wall blocks the way to the west") and 5532 ("stones fell on top of the cave mouth to the
east") put the mouth in a cliff face; CaveHole stands where no face stands behind the way (CaveMouth.natural()/ModelFooting.inset()).
The fix is the land's: a face (cliff/bank) on 5533's west for the mouth to be set in (bake relief/cliff for the words' cliff wall), or
the portal's look a mouth in its own rock (portal look/model of space:shallow-cave-2), with the rock heap in the mouth, not a hole in
the field. No client change made.
Next action: P2.2 / bake.

(Older handoff below, history.)


Updated: 2026-11-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find which drawer owns that side first
Blockers / unverified: none

Capture rooms: 5532

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Inside 5532 the east exit is only a 'looserocks' label over a thin dark slot in the cave rim; no cave arch or rock heap that reads as a way. The outside side (5533 west, the hole in a boulder ring) was not captured.

Look at: 5532 east from inside at ground level, and 5533 west outside: a cave mouth set in the cliff with the rock heap in it

Pictures:

## State (2026-12-17, old bugs batch 6)

Outside, solved another way: on main 1a36bd05f7 (release bake 2026-12-17) data/world/mouth_seats.json has 5533:west `drawn` pocket,
land `raised` round it and frame p1_natural_rock_arch: FIX.1173 (landed 8cfaff737d44) sets a cave mouth on flat land into a hill
where the cell beyond is free, which is the "face for the mouth to be set in" this ticket asked. The hole in a boulder ring on flat
ground is gone. Inside: the edge record of 5532:east is a heap leaf "in the cave's own arch", label looserocks; the 12-01 verifier saw
"a thin dark slot in the cave rim". Not confirmable without a picture (no captures in this pass). Next: the picture verifier with
FIX.1173's shots: 5532 east from inside at ground level, 5533 west from the road.

Capture rooms: 5532, 5533
