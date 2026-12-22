---
id: "FIX.614"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.614 — Verifier red portal_icons_smoke: a shrunk building front's row is its padded box less the pad (Cosy Smial 1 unit wide)
## Goal and scope

Found by the verifier at main ef78fe98e (red/ list): portal_icons_smoke `small on its square: (1.0, 0.56, 0.99) on a footprint (16, 16)`: Cosy Smial (space:cosy-smial, anchor 117736 S, in the dirt-road miniature) drawn 1 unit wide. The bake's front row (data/world/mouth_seats.json `buildings` 117736:south) is width 1.0, depth 4.25: bake/building_fronts.seat() shrank the PADDED box (model + 2 x SIDE_PAD, + BACK_PAD) by SHRINK and lay() took the pad off again; since FIX.595 (0158226bf) raised SIDE_PAD to 2.0, a 4-wide house at share 0.625 came out (4 + 4) x 0.625 - 4 = 1.0.

## Acceptance

- No front row narrower than LEAST (or the model's own width, if less) from any share; the pads never shrink.
- portal_icons_smoke green after the landing bake; building_fronts_smoke and its ratchet (tests/building_fronts_ratchet.json, `inside` 23) not raised.

## Validation

`python3 -m unittest tests/test_building_fronts.py` green, with the new rule test test_a_shrunk_front_keeps_its_pads_and_is_never_narrower_than_least (red before). The game test needs the land stage baked: NEEDS A BAKE (building_fronts.py is a bake input); portal_icons_smoke and building_fronts_smoke to be checked after the landing bake.

## Decisions and evidence

seat() takes the model's size and a `pad` and shrinks only the model; no share narrows it under min(LEAST, width) nor leaves the padded box under LEAST deep. The inside path (squeeze-in) also keeps a row at least min(LEAST, width) wide. test_a_gorge_beyond_shrinks_the_footprint_or_lays_nothing now accepts either reason ("cliff of its own" or "falls away"): the tower's smallest share no longer fits in the 6 units before the gorge, so the first reason is the fall; the rule asserted (nothing laid, inside) is unchanged.

## Handoff / resume

Updated: 2026-11-22 (Europe/Berlin)
Commit: branch fix/reds-b
Implemented: seat() shrinks the model, not its pads; LEAST floor on row widths.
Validation: see Validation
Next action: coordinator: land with a bake; then portal_icons_smoke and building_fronts_smoke (ratchet: fronts that took a 0.625 share may now stand inside).
Blockers / unverified: not verified in the game: whether 117736 S now stands a >= 4 row and the smial passes the >3 check; ratchet risk on `inside`

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Cosy Smial is full size now, but it is pushed into the south wall of the large building north of it and stands on the player's own spot (the player is hidden inside it); the two neighbouring buildings are drawn roofless.

Look at: 117736-close: the smial against the north building

Pictures:
- <storage>/tmp/shots-4b17-b2/FIX.614/117736-play-north.png
- <storage>/tmp/shots-4b17-b2/FIX.614/117736-play-south.png
- <storage>/tmp/shots-4b17-b2/FIX.614/117736-overview.png
- <storage>/tmp/shots-4b17-b2/FIX.614/117736-close.png
## 2026-11-22: verifier fail after 4b17906d8, fixed on fix/reds-c

Shots shots-4b17-b2/FIX.614: Cosy Smial full size but pushed into the hamlet's north house and onto the player's spot. Cause: the bake's
row for 117736 S is measured in world units against a whole cell (now 4 x 4, inside), but 117736 is drawn at 0.2 in the dirt-road miniature,
so BuildingFront stood a 4-unit row on a room 3.2 wide. Fix: BuildingFront.stand_front() gives no row to a room drawn smaller than its cell
(MapLayout.scale_of() < 1); the space stands on its own footprint at its frame's scale (PortalIcon.build_home(), as portal_icons_smoke asks).
No bake. portal_icons_smoke and building_fronts_smoke green on main 4b17906d8 and on fix/reds-c (inside 51 reported, ratchet held 23 kept).
Off-screen pictures (the verifier's four views): the cottage on its own square south of the path, clear of both houses and of the player's
spot. The two hamlet houses show no roofs in both the before and after pictures: not changed by this fix.

## 2026-11-22: the roofless houses beside the smial (fix/reds-c)

A fault, not a design fade. Archet's barn (118112) and the Crooked Crocus (118126) are INDOORS rooms ("Overgrown Green Barn", "This small
tavern"); their lids are built (LocalSpaceRoot.add_lid_for()) but stood faded from every camera, close or 600 far: MapRoof.blocks() widened
the lid's box by MARGIN 6 (a room's measure) at full size while the lid is drawn at Archet's 0.2, so the line of sight to the body anywhere
in the hamlet always "crossed" both lids; looms()' CLOSE_REACH likewise. Fix: both measures at the lid's drawn scale. Pictures (off-screen,
the verifier's four views; storage tmp/redsc3-shots): close and play-north show both houses roofed; play-south fades only the tavern's half
between the camera and the body, as any lid in the line of sight. buildings_smoke, space_model_smoke, portal_icons_smoke, space_shell_smoke green.
