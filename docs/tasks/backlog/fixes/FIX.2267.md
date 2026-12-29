---
id: "FIX.2267"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "c9f41e44148b 2026-12-29"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2267 — A black panel stands in front of a house whose wall is see-through
## Goal and scope

Request: "The see through is a general problem for some places. Not just the ones i mentioned in the ticketa" (the user, 2026-12-29); found while the see-through walls were measured over the whole map.
Outcome: no black panel in front of a house whose near wall is see-through. The dark behind a doorway stays when you look into it.
Depends on: none
Constraints: client only, no bake

## Acceptance

- Room 111185 from outside (yaw 90, pitch 0.6): no black panel in front of the house.
- The same doorway seen from inside the room still shows its dark.

## Validation

face_opening_smoke (it checks the parameter only); pictures of room 111185 from outside and from inside prove the drawing.

## Handoff / resume

Commit: fix/black-opening-1229 @ c9f41e44148b211d055572bd0251f6202035b0ea (same content as ebae2c6915, with the ticket trailer)
Validation: fresh review 2026-12-29 says land once the pictures are seen; pictures and landing gate are queued
Next action: look at the pictures, then PLEASE LAND
Blockers / unverified: the pictures; a turned-round opening (rise below 0) has no check of its own

## Cause

The dark drawn behind an opening (32a69d4a28, FIX.1985) is also drawn from its back, so it shows through a see-through wall. The fix draws it only from the side that looks into the opening.

## Seen

Room 111185, before and after (storage/topics/house-kit-1228/pictures-black-panel.jpg): the black panel is gone, the doorway shows faintly through the wall. face_opening_smoke passed. The inside picture there has a shut door, so the dark seen from inside is ordered with open doors at 111187 and 111188 (hk-black-inside). Gate hk-black-gate2 waits.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
