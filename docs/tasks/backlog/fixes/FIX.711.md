---
id: "FIX.711"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.711 — Ost-in-Edhil, a few rooms south of the bridge: closed west side to rooms on higher land, nothing drawn in the west rooms seen from the lower level
## Goal and scope

The user, 2026-11-29: "going in Ost-in-Edhil from that bridge, a few rooms south there is a wall to the west and one exit up, I think.
Rooms to the west are lower parts of the higher terrain, but when standing on the lower level there is nothing in the rooms west."
Room ids not yet found: start at the bridge into Ost-in-Edhil, walk south a few rooms to the room whose west side is closed and that has an
exit up. Likely block B5 (a closed side drawn as nothing) or B7 (the land of rooms on another level not drawn from below): check which.

## Acceptance

- From the lower room, the rooms to the west show their land (the higher terrain's lower parts) and the closed west side shows as a face.

## Validation

A before/after capture from the lower room looking west.

Named checks: a new test: test_lower_level_land_seen_from_below.py (to be written by the fix: land of rooms on a higher level is drawn when seen from the lower room, and a closed side shows a face).

## Decisions and evidence

Reported in chat; no capture yet.

## Handoff / resume

Updated: 2026-11-29 (+01:00)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet (filed).
Validation: none.
Next action: find the room ids on the map.
Blockers / unverified: room ids

## Capture

Room: unknown, ask the ticket's owner (the room a few south of the bridge into Ost-in-Edhil; look from it to the west).
