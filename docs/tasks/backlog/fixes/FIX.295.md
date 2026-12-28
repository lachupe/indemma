---
id: "FIX.295"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.295"
owner: "unassigned"
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "7609da826a3a 2026-12-26"
landed_work: "0d16753efe5a"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "0d16753efe5a", "verdict": "land", "check": ["test_shores.py"], "remaining": "bake from step 5; ShippedOutline green on it; baked dry specks not over 147; pictures 6757 99833 101579 104365 110836 16465 16466 15265 875 17243 114593 11916 12584 7424 8199 256 116797 16450 and steep water 7006 14680 16426 15142 110843", "source": "storage/topics/bugfixing-1224b/review-independent-295.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "7609da826a3a 2026-12-26"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.295 — Curve in the River 110836: the water's outlines wander like a shore, no cell corners or stacked flat rectangles
## Goal and scope

The user, 2026-10-25, with a screenshot at 110836 Curve in the River (the Silverlode, 396,-158): "And then there are some squares". The
river's water has rectangular, cell-cornered outlines and flat plates at different levels, with square pits cut into the land; the same as
the square pool by the Iron Bridge 238 (900/901), the planes stage's channel cores.

Rule: water outlines wander like a natural shore; no cell corners, no stacked flat rectangles.

## Acceptance

- A room of water's stand is a rounded, wandering shape in its core box (bake/water_shape.py), no core rect in its plate.
- The channel's half width and the fill's reach wander (planes_faces CHANNEL_WANDER_*, FILL_WANDER); land within SHORE_BAND of the level
  near water is broken by SHORE_NOISE; the fill reaches a land room's stand up to its held core only.
- A land room's side on water gives its flat core up as a face side does (planes_region.stand_areas_step()).
- A free land room beside a room of water stands BANK_OVER over it (room_planes, soft, unless the story put it more than 4 under).
- Where the land still stands under a river after the plane solve, the river steps down to lie between its banks (the user's choice at
  110836, 2026-10-25, "your recommendation": the river steps down its slope rather than the banks raised): room_planes.step_rivers(),
  each room of water RIVER_BANK_UNDER under its lowest bank (one under it by RIVER_STEP_MOST or less), never rising downstream (FLOW
  ways, else one flat reach); cascades between rooms where it steps.

## Validation

Proof bake: world_bake.py --from-stage fine_field on the combined trial's land run (bake-runs/20261025-174740-release-land, inputs release-bake.cSrLNP) into storage/tmp/fix294-295h/world; `world_bake.py --verify` clean (30 ok, no fail). Captures, before (main 6daf329da) and after: storage/tmp/page-2026-10-25-water/{before-main-6daf329da,after-h}/png/{mirror16465W,mirror16466W,curve110836,curve110836S}.png. Unit: `PYTHONHASHSEED=0 python3 -m unittest tests.test_shores`.

Named checks: tests/test_water_bake.py and water_shore_smoke assert that a room of water's outline has no run of cell corners and no flat core rectangle.

## Decisions and evidence

Census (water.bin outline off the sea, tools in the scratch: straight runs of 6+ points along a row or column; square 3x3 corners): main
35842 outline points, 35.6% in straight runs, 614 square corners. After: 38313, 28.3%, 218 corners. Land rooms beside water under its
level: 87 pairs on main, 47 after. 110836: rounder pools and a wandering river, but the band of 110839-110841 (33.53) still runs on the
cell's line south where 110760 and 110781 stand 3.9 and 3.2 under it (their story floors 34.8 and 36.7; the plane solve lets them down the
slope to 110761 at 23-28, and the soft bank rule loses there): a level decision for that slope (raise the banks harder, or step the reach).
Straight outlines come from: the water rooms' core boxes (rounded), the channel's one width (wanders), the land planes' straight contours
(shore noise), and land rooms under the water beside it (the bank rule, partly).

The river's step (planes-only proof, world_bake --from-stage planes on the combined trial's release-world run, storage/tmp/fix295-step/
world, verify clean 33 ok): 55 rooms of water stepped (the most 6.09); 110839-110841 at 29.53 (were 33.53) under 110760 at 29.64, 110842
at 22.94; land rooms beside water under its level 87 pairs on main, 13 after. Captures: storage/tmp/page-2026-10-25-water/after-step/png/
{curve110836,curve110836S}.png: the Silverlode in its channel under its banks, cut banks where it steps.

## Handoff / resume

Updated: 2026-10-25
Commit: fix/water-shores-squares
Implemented: see Acceptance.
Validation: proof bake verify clean; censuses; captures; unit tests.
Next action: ride the next trial.
Blockers / unverified: the map tier on a bake.
Proposed TODO / changelog text: River and lake outlines wander like shores; fewer square pools.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): reject. It appears to me on the screenshots there are still some rectangulars and totally straight lines sticking out at the waterfall edge for example

## Capture

Capture rooms: 110836
Capture views: far
Look from the south at the Silverlode's water outline and the banks.

## Map-edit package 2026-12-21

Two rooms for the same class, now that FIX.246 is superseded:
- 900 (MAPEDIT.215): pits with steep walls beside the water, and a square corner of water.
- 238 (MAPEDIT.216, part 1): the same pits at the west banks and at the south abutment.
No newer picture of either is on record, so take one first. Part 2 of MAPEDIT.216, the boulders on the road, is in FEAT.169.

Capture lines: `tributary-900:900:orbit:0:0.9:24`, `iron-bridge-238:238:orbit:270:0.8:26`

## Look 2026-12-25

Still there on the bake of 10:15: flat straight-edged plates at the falls of 110836; at 900 the water is a T of rectangles with a square corner; at 238 straight channels meet in a cross. Pictures in storage/topics/bugfixing-1224b/look-findings.md.

## Bugfixing 2026-12-25

Cause: planes_faces.carve_and_fill measured each channel from the straight line between two room centres. The centre line bends now (bake/planes/channel_meander.py, fix/295-water-outline-1225 @ ef7b86aa1b); 19.3 per cent of the map's water outline runs straight for over a cell today. Bakes from step 5; on its own branch, in review. The falls' flat plates are not touched: a question of look (ragged edge and bent lip recommended).

## Independent review 2026-12-25 · ef7b86aa1beb · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: ef7b86aa1beb
- verdict: hold
- check: test_shores.py
- remaining: folders.json, a water check before the bake
- source: storage/topics/bugfixing-1224b/review-independent-295.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 411c4b4380e1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 411c4b4380e1
- verdict: hold
- check: test_shores.py
- remaining: close the small dry specks the bend leaves in the water
- source: storage/topics/bugfixing-1224b/review-independent-295.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 0d16753efe5a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 0d16753efe5a
- verdict: land
- check: test_shores.py
- remaining: bake from step 5; ShippedOutline green on it; baked dry specks not over 147; pictures 6757 99833 101579 104365 110836 16465 16466 15265 875 17243 114593 11916 12584 7424 8199 256 116797 16450 and steep water 7006 14680 16426 15142 110843
- source: storage/topics/bugfixing-1224b/review-independent-295.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-26, Bugfixing, pictures on main d8e79d7a0e (storage/rented/results/main-1226-024332-727952/pics): natural shores with a pale rim at 6757, 16465, 16466, 7006, 104366. NOT reached at 110836 (the pool west of the room ends in a straight edge, the falls south drop from a straight lip), 110843, 15142, 14680, 11916 and 17243 (square pool corners), 104365 (straight island edges). Stays open.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
