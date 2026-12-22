---
id: "FIX.206"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.206"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.206 — A town wall along Cobble Street's east side (117082) facing the Tidy Hobbit Hole's vacated cell: check what is drawn and whether it should stand
## Goal and scope

Split out of FIX.86 by night-camera, 2026-10-15. After the hobbit homes outside the Shire became small models
(ae165641, 2026-10-07) a town wall may stand along Cobble Street's east side (117082, CITY, Bree,
patch:mume:15286448). Read from the map: 117082 has exits north (117083), south (117086) and west (117081), none
east; the cell east of it (247,-110) is 117659 "Tidy Hobbit Hole", a member of cave:mume:5262204 entered from
117087 Tranquil Grassy Park, so its cell is vacated in Bree's frame and the street's closed east side faces the
hole's square. A closed CITY side is drawn as the town's side (a wall or a house front), so a wall there is what
the rules give; whether it should stand between the street and the home's square (a hedge, a fence, or open
ground towards the hobbit hole) is the user's call.

## Acceptance

- What 117082's east side draws, read headless (its side kind and pieces).
- The user's word on what stands there; then the side as decided, as a hand entry with provenance if it differs
  from the rule.

## Validation

A headless read of the side (tools/room_fingerprint.gd --around=117082 or town_sides_smoke's reading); a look by
the user at Cobble Street from 117081.

## Decisions and evidence

Needs the user's look: the rule's wall may be right (a street is walled from a yard), or not.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: none (record only)
Implemented: nothing
Validation: none
Next action: read the side headless, then ask the user
Blockers / unverified: the user's decision
Proposed TODO / changelog text: none yet

## Decision 2026-12-11: closed, the rule's wall stays

The user, 2026-12-11 (trackc-decide-1211): close; the wall is fine. A street is walled from a yard; the closed CITY side of 117082 stays as the rules draw it. If it looks wrong in play, it comes as a MAPEDIT with a screenshot.
