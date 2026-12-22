---
id: "FIX.493"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-14"
---

# FIX.493 — Deathtrap exits drawn as whole rooms (white snow plates) at 38005 Upon the Peak of Zirakzigil; a deathtrap is an exit: the side is a drop/mountain face; Durin's Tower missing
## Goal and scope

The user, 2026-11-13 ~22:30, at 38005 Upon the Peak of Zirakzigil (Celebdil): "This needs to be reverted and fixed. The death trap is just an EXIT, no need to draw stuff as a whole room behind it. If there is a DROP in height right after room edge in that direction - this is enough! So all deathtrap exits S N and E need to be normal drops and mountain sides." (Exits north, east, west are deadly, shown red; south leads to Durin's Tower.)

Seen: the summit shows a cross of flat white snow plates, one per deathtrap exit, laid like rooms beside the peak room; Durin's Tower ("a simple stone edifice" to the south) is Missing.

Likely a regression from today's ridges landing 4cdc28f26 (FEAT.227: "Celebdil with Durin's Tower's seat", horn summits): check what it changed for 38005 and its deathtrap neighbours and REVERT that part first (the user's word: "needs to be reverted"), then fix the class.

Standing rule (memory, the user): a deathtrap is not drawn as a room; what matters is that the exit reads deadly (a drop, a cliff, a mountain side).

## Acceptance

- No deathtrap room draws ground, a plate, a floor or a room piece anywhere (class, any map).
- The side of a room toward a deathtrap exit is a drop: the land falls away right after the room's edge (mountain side / cliff), nothing walkable beyond.
- 38005: north, east, west drop away as mountain sides; Durin's Tower drawn to the south (its own ticket if large).
- Count: deathtrap rooms with drawn ground/plates before -> 0; a test for any map.

## Validation

quick_gate; count on a preview world; capture of 38005 only when the user asks.

## Decisions and evidence

User screenshot 2026-11-13 evening. Memory "mume3d-deathtraps-as-deadly-exits". Ridges package r2 (feat/ridges-b, landed 4cdc28f26).

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed by the ThinkPad lead)
Implemented: nothing yet
Next action: diff 38005's neighbours before/after 4cdc28f26; revert the deathtrap-room drawing; then the drop rule
Blockers / unverified: regression not yet confirmed
