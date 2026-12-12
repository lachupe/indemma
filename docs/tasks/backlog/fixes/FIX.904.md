---
id: "FIX.904"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "2c7f3677f828 2026-12-04"
stage: "fixing"
stage_note: "acceptance 2026-12-08: broken, see the record"
---

# FIX.904 — A mouth under a bridge or behind water: a dark opening in the abutment (the user: "Dark opening in the abutment")
## Goal and scope

A mouth under a bridge or behind water (the night plan's Tharbad 11595 N, the crack into A Dark Tunnel). The user, 2026-12-04 (taste calls of the 12-03 night plan, relayed by the coordinator; storage/coordinator/DECISIONS.md): "Dark opening in the abutment". This overturns Fable's water_rock default: a dark opening is cut into the bridge's stone abutment.

Fact and owner: wayin.drawn (bake/mouth_choice.py drawn_table) and the mouth's seat (wayin.seat, bake/mouth_land.py)

## Acceptance

- A way in under a bridge or behind water draws a dark opening in the abutment, not water_rock.
- The decisions record says the user overturned Fable's water_rock default.

## Validation

test_wayin_drawn; one look at 11595 N after the bake.

## Decisions and evidence

Night plan 12-03 Q4; the user's words above. The user overturned Fable's `water_rock` default for this case (a way under a bridge only;
a way at water with no bridge keeps `water_rock`): ADR 0249.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: see the branch wide3/caves (the commit carrying `Fixes: FIX.904`)
Implemented: the word `abutment_opening` (bake/mouth_choice.py drawn_table() via under_decks(): the river a world bridge spans,
heights.json `fixed`, or a framed room of water with a dry room of its frame straight over it, or the land stage's reason "under a
bridge"); the game draws it (CaveMouth.build_abutment_opening(): OpeningDark.arch_fan(), the upright dark fan moved out of
Waterfalls.opening_mesh() so both use one drawer, on a block of the abutment's stone from BridgeAbutment.DEPTH back to the side line).
The user overturned Fable's water_rock default for this case (ADR 0249). Census (2026-12-04 world): 12 water_rock rows, 2 under a deck:
11595 N (Tharbad) and 7349 S; both become abutment_opening at the next bake.
Validation: test_wayin_drawn, test_mouth_relief, facts check; cave_mouths_smoke (made-up abutment_opening_rule) alone; with the two rows
patched by hand into the world's mouth_seats.json (restored after): cave_mouths_smoke and rules_build_smoke.
Next action: land with a bake; one look at 11595 N and 7349 S after it.
Blockers / unverified: no picture; where BridgeAbutment draws its wall too, the block's face stands ABUT_RECESS behind it; a deck lower
than the opening (ABUT_OPENING 1.9 high) is not read.

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 11595 7349 (Tharbad's north side and the other's south side: the opening in the abutment)
Capture set-up: #hour 12.5

## 2026-12-07: the tests no longer judge the abutment opening as a land door

entrances_smoke counted 7349 S (drawn `abutment_opening`, unlaid "under a bridge") as a door under the land (front's ground 23.94 over
its base 16.15), on main since v0.0.1; it stopped package nb1206z after its bake. The user: "Fix test like rules_build". One rule,
CaveMouth.at_water() (a mouth whose sill is the water: the bake's `bank` mouth, the BANK and ABUTMENT looks), read by rules_build_smoke
(its on-water check) and entrances_smoke (its buried check). The one look at 7349 S stays open here: nothing judges that opening now.

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.904/2026-12-07-11595-play-north.png
- <keep>/finds/after-pictures/FIX.904/2026-12-07-11595-play-south.png
- <keep>/finds/after-pictures/FIX.904/2026-12-07-11595-overview.png
- <keep>/finds/after-pictures/FIX.904/2026-12-07-11595-close.png
- <keep>/finds/after-pictures/FIX.904/2026-12-07-7349-play-north.png
- <keep>/finds/after-pictures/FIX.904/2026-12-07-7349-play-south.png
- <keep>/finds/after-pictures/FIX.904/2026-12-07-7349-overview.png
- <keep>/finds/after-pictures/FIX.904/2026-12-07-7349-close.png

## Acceptance 2026-12-08: broken

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Missing room number for acceptance

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (2c7f3677f8 2026-12-04 FIX.904: a cave way under a bridge is a dark opening in the abutment (); not re-verified by picture.
