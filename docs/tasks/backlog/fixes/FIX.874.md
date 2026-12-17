---
id: "FIX.874"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "4b4316f8f65c 2026-12-04"
stage: "user"
stage_note: "verified by shots 2026-12-07: yes: 3926-close.png. 3926 is the middle yard of the Crown of Arnor Inn, with ways north and east and no doors. Its Innkeeper stands against the west wall beside"
---

# FIX.874 — A keeper's last fallback spot skips the floor rule and may stand in a doorway (RoomLayout.keeper_spot, after FIX.806)
## Goal and scope

Found in Fable's review of lane 7 (2026-12-04, storage/coordinator/FABLE-lane7.md): after FIX.806 (one floor rule,
src/runtime/world/figure_floor.gd:allows), the live keeper's spot (RoomLayout.keeper_spot) still has a last fallback that skips the floor
rule, so where every spot at his counter and at the far side fails, a keeper may stand in a doorway again (FIX.364's bug).

Fact and owner: figure.spot (figure_floor.gd:allows + RoomLayout.counter_spot)

## Acceptance

- Every spot a keeper takes, the fallback included, passes FigureFloor.allows(); where none does, he stands at the nearest spot that does,
  and the case is reported, never in a doorway.

## Validation

keeper_in_view_smoke: a room where every counter spot fails keeps the keeper off its only exit; quick_gate.

## Decisions and evidence

- Fable's review note, 2026-12-04; agreed by the Blue Mountains session.

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: none
Implemented: nothing
Validation: none
Next action: read keeper_spot()'s fallback after fix/lane7-figures lands and route it through allows()
Blockers / unverified: FIX.806 (fix/lane7-figures) lands first

Slice 2026-12-04 (wide2/blue-mountains): RoomLayout.keeper_spot() looks again out of view where no spot in view stands (the floor rule,
FigureFloor.allows(), wins over being seen); the far side as it is only where no spot of the floor passes it. tests/notables_smoke.gd: a
room whose seen half is all doorway keeps the keeper off it (the old last fallback stood him at the far spot, in the doorway). The live
look at 3926's right yard (an Innkeeper hard against its east wall, the lane 7 retake) after landing.

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 3926 (the right yard: the Innkeeper off the east wall and the doorway)

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.874/2026-12-07-3926-play-north.png
- <keep>/finds/after-pictures/FIX.874/2026-12-07-3926-play-south.png
- <keep>/finds/after-pictures/FIX.874/2026-12-07-3926-overview.png
- <keep>/finds/after-pictures/FIX.874/2026-12-07-3926-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (4b4316f8f6 2026-12-04 A keeper's last spot keeps the floor rule: out of view before a doorwa); not re-verified by picture.
