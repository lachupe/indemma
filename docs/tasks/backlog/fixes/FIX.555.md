---
id: "FIX.555"
kind: "fix"
status: "open"
priority: "P1"
area: "bake/mouths"
renamed_from: []
owner: "unassigned"
---

# FIX.555 — A cave mouth a hand placed elsewhere in the room: the bake lays its pocket at the side's middle, not at the hand place (5706 west)
## Goal and scope

A cave mouth whose model the game stands at a hand's room place (data/overlays/layout_hand.json `place` "exit:<side>" with `at`;
src/runtime/world/local_space_root.gd side_door_stand(), which also turns it to face the room's middle) has its pocket laid by the bake
(bake/mouth_land.py) at its side's middle, the seat mouth_seats.json gives: the plate the player sees stands away from the land cut for
it. Owned: bake/mouth_land.py (mouths_of(), lay_once()), and the edge bake's portal `hand_front` (src/shared/map/space_entries.gd) if
option 2 is taken.

The hand's words (layout_hand.json, mume:9260672, Forest under the Ridge 5706): "add cave like or pathway to the N W corner of the room
5706, so that it appears like the western exit leads into the castle." ... "The cave mouth of its way west stands in its north-west
corner (exit:west)" (the user, 2026-10-07).

## Acceptance

- The pocket (threshold, floor, walls, the land whole behind the plate) is laid where the game stands the plate and as it is turned, for
  every seated mouth a hand placed in its room; tests/entrances_smoke.gd's two pocket checks judge such a mouth again (its
  `hand_away()` exemption and its list line, "N seated mouths stand at a hand place away from their bake seat", are dropped).
- The user's placements stand: the model stays where the hand put it.

## Validation

A preview of the mouths' land (only when the user allows previews again), entrances_smoke and tools/entrance_report.py --census on it;
quick_gate once.

## Decisions and evidence

Measured on the kept m1118h world (land/m1118h 78ba9f9ed with the store's world-944b180a; fix/mouth-hollow): the seat is [0.0, 0.0] (a
lip on the side line, frame way_cave_mouth_narrow), the bake's land there is right for that seat (threshold at the floor, 4.6 over it
just past the side line over the opening); the game's model stands at (-5.25, 5.25) round the room's middle, 5.9 units from the seat's
front, turned 45 degrees (facing 135, the side's 90). Read behind the plate in the model's frame, the ground lies at the floor for 0 to 1
units and 4.6 from 2 units: "its face 0.00 over it (3.3 needed)", "the ground behind its plate 2.89 under the plate's top". Main has the
same mismatch; its smoke read 2.7 deep (the old POCKET_DEPTH) and reached the hill.

Every way in the same state on the kept world: 1 (5706 west). layout_hand.json holds 2 room places of ways with an `at`; 1 is on a seated
mouth. 116953 west also stands by hand (a Portal's hand_at, hand_facing), but it carries a `hand_front` and the bake lays its pocket
there, so it is judged as any.

Options (the coordinator, 2026-11-18, not decided):
1. The bake lays the pocket at the hand place, turned as the game turns the model (lay_once() on a turned frame).
2. The hand place becomes a `hand_front` site of the portal (the edge bake), which the bake already seats at (MAPEDIT.606 hand_seats());
   the game then turns nothing, or the turn is carried too.

Until then tests/entrances_smoke.gd hand_away() and tools/entrance_report.py hand_away() list such a mouth apart (2.0 units, 1 degree).

## Handoff / resume

Updated: 2026-11-18 (Europe/Berlin)
Commit: fix/mouth-hollow (the smoke's and the census's exemption)
Implemented: nothing of the fix; the exemption only
Validation: entrances_smoke green on the kept m1118h world with 5706 west listed apart
Next action: choose option 1 or 2
Blockers / unverified: no bakes or previews allowed (the user, 2026-11-17)
