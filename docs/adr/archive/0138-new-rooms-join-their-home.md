# 0138 — A room added inside an instance or legend home joins that home
Status: superseded by 0502
Date: 2026-11-25   Decided by: the user via the coordinator
Tags: instances, spaces, map-edits, layout   Tickets: FIX.660

## The user's words
> Not recorded. The coordinator's notes of 2026-11-25 carry it as "USER RULE 11-25: new rooms added inside an instance/legend home join it", without the user's own sentence.

## Context
A new map brought 16 hidden places. Fifteen already sat in their home instance. Rooms 123229 (Hidden Corridor), 123230
(A Small House) and 123231 (Emmanuelle's Boudoir), behind Rivendell's picture from the Private Stair (8060), were each
made a loose space of their own (`space:emmanuelle-s-boudoir`) instead of standing with the rooms they hang from.
FIX.660 showed the same fault from the other side: a hand space (Farthing Lane) named a space the rules no longer
found, so it was ignored and its rooms were not in it.

## Decision
- A room that a new map adds inside an existing instance, miniature or legend home (reached only through it, or hung on
  its rooms) joins that home's space. It does not start a space of its own.
- A hand space binds by its rooms, not by a generated space name, so a rule change cannot orphan it (FIX.660).
- The new-map intake checklist checks it: every new room whose only neighbours are in one home is in that home.
- Rivendell: 123229-123231 joined the hand miniature `space:private-stair` (spec `tools/place_by_hand/rivendell_picture_rooms.json`);
  `space:emmanuelle-s-boudoir` is rejected.

## Why
Not recorded.

## Consequences
Refines [0110](0110-a-village-is-one-space.md) (one space per place) and [0044](0044-underground-places-are-instances.md)
to the case of rooms added later. A rooms-based check goes into the new-map checklist (ticket batch C).

## Sources
The coordinator's notes, 2026-11-25; FIX.660.
