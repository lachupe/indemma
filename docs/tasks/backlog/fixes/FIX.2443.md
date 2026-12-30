---
id: "FIX.2443"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2443 — Over the opening from a cave into a hall the rock lip's head stops short of the cave's ceiling
## Goal and scope

Request: found 2026-12-30 by the map-wide check of FIX.2408, not asked by the user. The architect of the Ost-in-Edhil topic (board
9e6b42ec6f0d): "File pre-existing unrelated groove and unexplained old misses separately, keep out of this scope."
Over a way from a cave into a hall the bake hangs a rounded lip of rock. Its back edge is meant to go past the cave's ceiling, but at 12 of the
57 openings measured it ends under it: by 0.02 to 0.15 at nine, 0.45 at 116174 (Beginning of a Dike), 1.11 at 37400 and 3.17 at 120093
(old mine). Whether a player can look through the slit into the rock is not proved; at the last two the cave is much taller than the hall
and the face over the lip may close it.
Outcome: the lip's head meets the cave's ceiling, or the rock over it, at every opening.
Not in it: the floor and the wall's cut end at the jamb (FIX.2408), the rock's top (FIX.2425).
Depends on: none.
Constraints: no opening into a built room gets lower or narrower (MAPEDIT.1218).

Fact and owner: `shell.hollow_closed` (bake/cave_shell/mesh.py:build); the lip is made by joins.lip().

## Acceptance

- First a look from the cave's side at the 12 openings tells whether a slit is seen; if none is, the ticket is closed with that proof.
- storage/topics/edhil-1230/f2408_lip.py, run on faces built anew by f2408_faces.py, finds no lip ending under the ceiling with nothing over it.
- Loose edges and folds stay as they were in every frame.

## Validation

Not routed yet. A test on made-up rooms, a cave with an uneven ceiling beside a hall, then the comparison over every frame.

## Decisions and evidence

- Measured 2026-12-30 at the 57 openings where FIX.2408 had looks to explain, not at all 418: f2408_lip.txt there. The section of 116174 is in
  f2408_upright.png (top row). At 8 of the 57 no lip point was found, so they say nothing.
- FIX.2408 changes the lip at banks only (how far it stands proud of the side), not its head.
- 98606 (Steep Gravel Passageway) draws no ceiling over 8 of its 15 lip points; that is not explained.

## Handoff / resume

Updated: 2026-12-30
Commit: none
Implemented: nothing
Validation: none
Next action: the look from the cave's side at the 12 openings
Blockers / unverified: whether it is seen
