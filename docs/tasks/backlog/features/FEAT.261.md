---
id: "FEAT.261"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Slice 1a (UI Fixes, 2026-12-04, wide2/ui-fixes; plan: <storage>/instance-land-1203/PLAN.md)

Game only (src/runtime/world/frame_land.gd): the skirt is gone (add_skirt() and skirt_quad(): each border point carried 3000 out, the
slab and the stripes at the horizon). The land's own points within EDGE_CELLS (2) cells of its border, at most a quarter of its narrower
side, fall to the far level (FAR_UNDER under the band's lowest point) along a wandering line, drawn as slopes; past the border a far plane
at that level reaches FAR; a side where a sea body reaches the border carries the sea's sheet on to the horizon. The taper only lowers a
point and never touches a room's. tests/frame_land_made_up_smoke.gd check_edge() holds it. Development pictures (the laptop): 1618,
1732, 11530, 7989, 13246 wide, for the far level. Next: slice 1b (sector intents, bake), then slice 2 (rivers).

## Dependency taken from this record's own text, whole ticket (2026-12-25)

Depends on: FEAT.260

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
