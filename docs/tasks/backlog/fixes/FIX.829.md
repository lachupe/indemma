---
id: "FIX.829"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6e8d228d7af9 2026-12-03"
stage: "shots"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: find the owner of a lying thing's height and the cause; a client slice
Blockers / unverified: the room; a live repro if the smoke does not show it
