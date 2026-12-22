---
id: "FIX.207"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
legacy_id: "FIX.207"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.207 — Archet: the cottage row north of the Wishing Well seen without roofs (235..237,-90)
## Goal and scope

Split out of FIX.86 by night-camera, 2026-10-15. Seen in one capture on 2026-10-07: the cottage row north of
Archet's Wishing Well (8378599, 236,-91) without roofs, at 235..237,-90. Read from the map: those cells hold
1017900 "Thatched-roof Cottage" and 604175 "Modest Study" (INDOORS, NO_SUNDEATH: house:mume:9115934, a 2-room
hut nested in patch:mume:15234926 "Dirt Road", depth 2) and 15403720 "The Crooked Crocus" (INDOORS, NO_SUNDEATH,
a room of the patch itself, counted roofed in its skies: roofed 2 of 14). By the sky rule all three are roofed;
whether the lids are drawn in the patch's frame (the nested hut's miniature lid, the Crocus's roof) and whether the
capture showed them faded by the camera's lid rule (they lift when they stand in the camera's way) is not known.
Town roofs have been re-applied since (FIX.50, FIX.57, tools/town_roofs.py).

## Acceptance

- Headless, in the patch's frame at 8378599: each of the three rooms has a roof or lid drawn, not faded with the
  camera at rest at the default view.
- If one is missing: the cause named and fixed, or a hand entry.

## Validation

A headless probe in patch:mume:15234926 (MapWindow.roofs / LocalSpaceRoot.roofs for the three rooms); a look by
the user at Archet only on request.

## Decisions and evidence

May no longer reproduce; not looked at again since the one capture.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: none (record only)
Implemented: nothing
Validation: none
Next action: the headless lid read at 8378599
Blockers / unverified: whether it still shows
Proposed TODO / changelog text: none yet

## Track C triage 2026-12-11

The record says it may no longer reproduce; town roofs were reapplied (FIX.50, FIX.57). A picture of the town roofs and lids is left.

## Superseded 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): a rewrite replaced the cause. Evidence: Record: "May no longer reproduce"; town roofs reapplied (FIX.50, FIX.57); one capture 2026-10-07.
