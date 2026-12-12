---
id: "FIX.829"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "c06568b7c648 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.829 — Items lying in a room (loot, a corpse's contents) float above the ground
## Goal and scope

The user, 2026-12-03 (exact words): "One more thing that I noticed - loot in the room was floating above the ground".
Seen live on main 932113188 around 00:50-00:53 (Idwar killed something, examined the corpse at 00:50:56, then looted;
the room also held a board and a chessboard; the room's name is not in the play log). Items and objects a room's
contents list draws (RoomContents, the room items drawn on the floor) stand above the floor instead of on it.

Find the owner of "where a lying thing stands" (`tools/facts.py who` for room contents / ground items; GroundHeight.in_room
is the floor's owner) and whether the item's model is seated by its own bounds' bottom on the floor height of its spot
(a model whose origin is not at its base floats by its offset; a floor taken from the room's flat level, not the cave or
relief surface, floats over a lower floor). Fix at the source: every lying thing seats its lowest point on the drawn
floor under it, the same way props do (FIX.792's hanging rule for kit seats); a smoke over many items and floor kinds
(flat, relief, cave shell) checks the gap.

Fact and owner: to find ("a lying thing's height"); add the row if none.

## Acceptance

- Lying items and corpses stand on the floor (gap under a few cm) in flat rooms, on relief and in caves.

## Validation

A smoke placing every item model the catalogue has on flat, relief and cave floors; an off-screen picture of a room
with loot; the user's look online.

## Decisions and evidence

- Live, 2026-12-03 00:50-00:53, play log <storage>/crash-1203/ (the session of FIX.818).

## Live evidence 2026-12-03

Not live-tested (no cave on the live walk). The fix landed in package n1203a: fix/loot-floating-829 @ 6e8d228d7 (cave rooms' ground read from the drawn shell, GroundHeight.in_room(); 36 markers in 18 rooms within 0.002 m, tests/ground_items_ground_smoke.gd). Rooms to look at with loot on the floor: Troll Lair #8513 (was +0.47 m), Cavern under the Cairn #13038 (+0.40 m), Bumpy Grotto #118630 (+0.11 m).

## Handoff / resume

Updated 2026-12-11 on `fix/829-items-on-ground`.

The earlier landing in package n1203a (`6e8d228d7`) covered the heap and herb patch. `ContainerView` still read the
room's local height directly and placed the model by its origin once. Spawned containers and corpses, and matched
container props moved into view, now seat their mesh bottoms using the figures' `GroundField.stand_y()`. A shaped-room
version change re-seats the existing objects and moves their selection rings. The fact `lying_thing.height` guards
against the old query returning.

`lying_items_footing_smoke` checks the loose loot marker, a corpse, and a matched chest with an offset mesh on a
made-up room's drawn floor before and after a rebuild. The fact-owner and tier Python tests, GDScript lint, and
task-index check passed. The headless smoke and quick gate are pending with the coordinator. Follow those with an
eye-level capture of the whole loot setup in #8513 and #118630.

The worktree changes are uncommitted because Git could not lock its read-only index.

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 8513 13038 118630 (the Handoff's rooms for lying loot: close, play eye height)
Capture set-up: #ground a corpse, a board, a chessboard

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the loot still floats. In 8513-up and 13038-up the chessboard and the corpse hang at about the player's waist height above the cave floor, although they lie south of the player, nearer the camera. Only the tan board sits on the floor. Three pictures are missing: 118630-up, 118630-overview and 118630-close.

Look at: rooms 8513 and 118630 with the corpse, board and chessboard on the ground: an eye-level side view (camera about 0.5 m high, looking across the items) showing the gap between each item and the floor

Pictures:
- <storage>/ticket-shots/shots1207-r0/FIX.829/8513-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/8513-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/8513-up.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/8513-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/8513-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/13038-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/13038-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/13038-up.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/13038-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/13038-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/118630-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/118630-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/118630-up.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/118630-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.829/118630-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (c06568b7c6 2026-12-11 Lying items stand on the drawn ground: corpses and containers seat on ); not re-verified by picture.
