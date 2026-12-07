---
id: "FIX.364"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fd895d71ed7d 2026-12-04"
stage: "user"
branch: "fix/lane7-figures"
stage_note: "verified by shots 2026-12-07: yes: in The King's Armoury 3887 the Armourer stands inside the room at the west wall by his chest, clear of the only exit (the south doorway) and mid-frame, wel"
---

# FIX.364 — A standing keeper blocks the room's only exit, at the doorway, behind the action bar
## Goal and scope

The user, 2026-11-03, on the live play test (Idwar in The King's Armoury #3887, one exit: south): "It looks weird when you enter the room and the armourer is standing there blocking the only exit out you came from." The Armourer's figure is placed at the south edge, in the doorway the player came through; at 1280x800 it also sits behind the action bar (the second live visit, pictures storage/play-test/out/shots/30-offer-fixed.png, 31-card.png). The Crown of Arnor Inn's innkeeper did the same (label cut by the action bar, 20-inn.png): FIX.347 moved him off the board but not out of the camera's lower edge.

Rule: a standing keeper or other room occupant that stays put is placed inside the room, away from every exit cell and doorway the player can come through, and inside the camera's visible part (clear of the action bar and panels at the usual window sizes). Related: FIX.347 (keeper vs objects), FIX.186 (two occupants on one spot), and the standing rule that nobody stands behind the player or the camera.

## Acceptance

- In a room with one exit, the keeper does not stand in the doorway or on the exit's cell; the way back out is free.
- The keeper's figure and label are visible above the action bar at 1280x800 and clickable.
- A rule test: no standing occupant's spot lies on an exit's doorway cell, nor in the camera's lower hidden band; not tied to one room's numbers.

## Validation

A live look at the King's Armoury and the Crown of Arnor Inn after the change.

## Handoff / resume

Updated: 2026-11-03 (verify-tickets session)
Commit: none
Implemented: nothing
Validation: seen live twice
Next action: after the ARCH.22b folder split (src/ hold), a worker finds where room_occupants.gd picks the keeper's spot and adds the doorway and camera-band rules
Blockers / unverified: the folder split

Slice 1 (2026-12-04, branch fix/lane7-figures, through FIX.806):
- The live keeper's spot passes the room's one floor rule (NotableMobs.keeper_stands() -> FigureFloor.allows(): its middle
  FigureFloor.DOOR_CLEARANCE off every open side's doorway, out of the wells) at his counter and at the far side
  (RoomLayout.keeper_spot's new `stands`). The theory keeper uses the same rule. The camera band part was already FIX.347's
  (keeper_seen, Hud.free_rect; rule test keeper_in_view_smoke).
- Rule test: keeper_in_view_smoke now gives the inn one exit (south) and checks the drawn innkeeper keeps off its doorway.
- Unverified: the live look at the King's Armoury (no live tests by workers).

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 3887 (The King's Armoury, one exit south: the keeper off the doorway)

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.364/2026-12-07-3887-play-north.png
- <keep>/finds/after-pictures/FIX.364/2026-12-07-3887-play-south.png
- <keep>/finds/after-pictures/FIX.364/2026-12-07-3887-overview.png
- <keep>/finds/after-pictures/FIX.364/2026-12-07-3887-close.png
