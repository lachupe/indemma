---
id: "FIX.1525"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "eave and front windows as on an open side until the neighbour is known; red without the change"}
worker_size: "small"
topic_plan: "self"
fast_check: "joined_walls_smoke, untold_sides_smoke, test_family_parts"
deep_check: "elven_lids_map_smoke; after the export test_house_drawers_ratchet"
requests: ["FEAT.692"]
implementers: ["House kit", "f75f28e2-2317-46df-9c3d-43c53271f2f3"]
landed: "680ce4f1d783 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1525 — A known elven house shows by its missing eave that an unknown room stands beside it
## Goal and scope

Request: House kit, 2026-12-22, from the proposal in the notes of FEAT.692: "'A known elven house shows by its missing eave that an unknown room stands beside it' and do it (eave and front windows as on an open side until the neighbour is known; same answer for roof and wall, one owner; test red without it)".
Outcome: With Discovery on, a known elven room is drawn on a side where only unknown rooms stand as if nothing stood there: an eave (or a gable with its boards where the ridge ran on) and the kit's front bays outside. When a neighbour becomes known, that side is as before, in the same refresh. First case: 1762 with 1777 behind a hidden door.
Not in it: Discovery off, sides whose neighbour is known, sides with a way the player can see, the other kits, the inside of the wall, the walls of a ground room under an upper room's roof.
Depends on: FEAT.692 (its branch), an export of data/house_kit/elven_roofs.json (House kit runs it).
Constraints: ADR 0011 (an unknown room leaves no trace; the outside of an unknown house on its own plot may show), ADR 0504, ADR 0530.

Fact and owner: new: house.untold_side, src/runtime/houses/house_kit_roofs.gd:untold_sides, and house.untold_walls, src/runtime/world/untold_walls.gd:over; the plans: building.elven_roof_plan, tools/house_lab/elven_roofs.py:build.

## Acceptance

- 1762 known, 1777 not: 1762 has an eave to the south and front bays in the wall below; from outside it looks as a house with an open side.
- 1777 known, or the hidden door between them found: that side is as it was before this ticket.
- The same beside every unknown roofed neighbour under an elven roof plan, also where the ridge or a gutter ran on to it.
- With Discovery off nothing changes. With a file without the new fields nothing changes.

## Validation

tests/untold_sides_smoke.gd, tests/test_family_parts.py (UntoldSides), tests/joined_walls_smoke.gd, tests/closed_bays_smoke.gd, tests/elven_lids_map_smoke.gd; after the export tests/test_house_drawers_ratchet.py.

## Decisions and evidence

- Known is: drawn, or the outside stands. Unknown elven houses show nothing outside today.
- A way the player can see keeps the side as it is: the door already tells of the room. A hidden way counts only once found.
- The game cannot add an eave to a plan (hips, slopes and ends change with it), so the tool writes a plan for each set of such sides.
- 44 of 70 planned rooms have such a side (28 Grey Havens, 16 Rivendell), counted on the local map of 2026-12-21.
- Notes: <storage>/house-kit-1222/missing-eave/notes.md

## Handoff / resume

Updated: 2026-12-22
Commit: see the stage line
Implemented: branch fix/elven-eave-tell-1222
Validation: nothing run, written on the edit machine
Next action: independent review, then the export and the tests on the test machine
Blockers / unverified: the look in the game

## Note 2026-12-22

Branch fix/elven-eave-tell-1222 @ c31ba69da6 (on feat/elven-joins-692-1222). Nothing run. Waits for an independent review, then the export and the tests.

## Note 2026-12-22

Tip now 3645d011e8: House kit's points on FIX.1524 and the joins in one commit on top. Nothing run. Reviewed together, then the export and the tests.

## Note 2026-12-22

Last review's points mended on fix/named-openings-1532-1222 @ 680ce4f1d7. Nothing run. Then the export and the tests.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
