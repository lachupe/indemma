---
id: "FIX.829"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6e8d228d7af9 2026-12-03"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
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

Updated: 2026-12-03 CET
Commit: fix/loot-floating-829 @ 6e8d228d7 (landed in package n1203a)
Implemented: GroundField.surface()/level_room() read GroundHeight.in_room() for a cave's room (the drawn shell); the heap
  and herb patch re-settle when the ground rebuilds; navigator's shaped-only surface_at callable deleted; facts row
  lying_thing.height
Validation: ground_items_ground_smoke (18 rooms, 36 markers within 0.002 m), figures_ground_smoke, ground_field_smoke
Next action: a picture of loot lying in Troll Lair #8513 (or #13038, #118630), close, play eye height
Blockers / unverified: the user's own room is unknown (the log shows the Dwarven Halls being built, not the room)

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
