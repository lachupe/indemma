---
id: "FIX.555"
kind: "fix"
status: "done"
priority: "P1"
area: "bake/mouths"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.555 — A cave mouth a hand placed elsewhere in the room: the bake lays its pocket at the side's middle, not at the hand place (5706 west)
## Goal and scope

A cave mouth whose model the game stands at a hand's room place (data/overlays/layout_hand.json `place` "exit:<side>" with `at`;
src/runtime/world/local_space_root.gd side_door_stand(), which also turns it to face the room's middle) has its pocket laid by the bake
(bake/mouth_land.py) at its side's middle, the seat mouth_seats.json gives: the plate the player sees stands away from the land cut for
it. Owned: bake/mouth_land.py (mouths_of(), lay_once()), and the edge bake's portal `hand_front` (tools/found_gd/layout/space_entries.gd) if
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

Decided (the Caves session, 2026-12-02): option 2, one seating path for hand-placed ways, not a second one. A hand's room place
"exit:<side>" with `at` on a way into a space is that Portal's `hand_front` (`along` = the `at`'s coordinate along the side:
MapOverlay.room_positions() `exits_at`, RoomPositions.hand_exit_at(), SpaceEntries.list_portals()); the bake lays the pocket there
(mouths_of() carries `along`, seats_to_try(hand=) tries the hand's place first, kept in the side's run, then the steps nearest it, for
every hand_front with an `along`, 116953 W too); the game stands the model on the side at that `along`, facing the room square
(LocalSpaceRoot.side_door_stand(): the room-place branch and its 45-degree turn are gone; the portal's front is the one reader). The
model's final place is the bake's seat (ModelFooting.inset() moves the plate there), so game and bake read one place. On a 16-unit side
the pocket reaches 4.2 along at most (POCKET_HALF + POCKET_RIM from the end): 5706 W's mouth stands at the north end of its west side.
The exemptions are dropped (tests/entrances_smoke.gd hand_away() and its list line, tools/entrance_report.py hand_away()/hand_places()).

## Handoff / resume

Updated: 2026-12-02 (Europe/Berlin)
Commit: fix/mouth-hand-front-555
Implemented: option 2 (above): room place -> Portal hand_front; bake seats at its along; game stands the model there, no turn;
  exemptions dropped. Rule tests: tests/space_verbs_smoke.gd (fronts_and_portals: a room place gives the Portal's hand_front along and
  side_door_stand() there, square), tests/test_mouth_land.py test_a_hands_place_along_the_side_is_tried_first.
Validation: quick_gate on the branch (see the hand-over line)
Next action: the package bake; then entrances_smoke and tools/entrance_report.py --census on the baked world judge 5706 W's pocket
Blockers / unverified: entrances_smoke's pocket checks for 5706 W (and 116953 W's moved seat) only judge after the package bake

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/mouth-hand-front-555
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Track C triage 2026-12-11

1e8cfe0553 hand_front: bake and game seat the cave mouth there; 8c6c2bab55 landed to shots; a picture is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: 1e8cfe0553 FIX.555 hand_front: bake and game seat there; 8c6c2bab55 landed to shots.
