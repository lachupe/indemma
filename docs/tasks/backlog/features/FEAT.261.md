---
id: "FEAT.261"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.261 — Instance land 4: the frame's edge and far backdrop: no skirt shelf, a wandering fade over a sea plane and a low relief ring
## Goal and scope

Step 7 of the study's order (game+bake, M): remove add_skirt() (the 3000-unit border, the slab edge in every capture); cells 6-16 a plain
taper; the land fades along a wandering line over a far plane; the backdrop from the bake's per-frame sector-intent table: a sea plane to
the horizon on sea sectors, a low muted relief ring per sector (hills, mountains or a forest line, generalised from HorizonView), hand far
shores (Harlond seen from Forlond's lighthouse, 1733 "the one in Harlond, across the Gulf of Lhun"). Discovery is respected: an
undiscovered place is not shown. No other cluster of the same frame floats in fog. Freyja's paintings are not cards (fixed viewpoint and
light, no parallax): they stay the palette and silhouette reference.

## Acceptance

- The skirt code is deleted (a ratchet).
- No hard vertical step at the window's edge.
- Each sector's backdrop matches its intent.
- The fade never dims the rooms.

## Validation

One capture of 1732 and 1618 wide views (the study's) on a preview; a smoke that no frame mesh carries the skirt; quick_gate.

## Decisions and evidence

Source: the instance land study `storage-notes/instance-land-2026-11-12/REPORT.md` (ThinkPad worker, 2026-11-12; design calls by Fable, user asleep), its BEFORE captures
`storage-notes/instance-land-2026-11-12/captures/<room>-play.png` and `-wide.png` (1732, 1618, 1651, 11530, 11595, 7989, 13246, 37364, 37571) and its plan-view mock-ups
`storage-notes/instance-land-2026-11-12/mockups/*.png` (sketches from frame_land.bin, mockups/mockup.py: not bakes; no heights, levels or look).
Reuse: HorizonView, horizon_relief.gdshader, InstanceSurround.views_of(); the sky is procedural (SkyDome), camera far 12000, instance haze
0.0025. Mock-up fault to avoid: the fog outline scalloped (a union of discs).

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: after FEAT.260
Blockers / unverified: none
