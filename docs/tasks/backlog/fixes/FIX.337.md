---
id: "FIX.337"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5090c95968ca 2026-12-04"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.337 — The world land's trees stand where the land paints water (104369 River Lhun): the tree scatter keeps off water
## Goal and scope

After the water work (release 2026-11-01b) trees stand in the water at 104369 (River Lhun), the user's look, 2026-11-01. A capture
with the water sheets hidden (storage/water-review-1101/split/104369-sheets-hidden.png) shows they are the world land's own
trees on the land's sea/water paint past the rooms, not room props. The rule: the world's trees never stand where the land paints
water. Fix it in the world land's tree scatter (the surround / world bake), not the props bake and not per room. FEAT.179 (one
water) covers the paint side.

## Acceptance

- No tree of the world land's scatter stands on a point the land paints as water, checked over the whole land (no room list).

## Validation

A rule test over the shipped pack's scatter and paint; a look at 104369.

## Decisions and evidence

The user, 2026-11-01: "trees standing in the water at 104369". The Coordinator's capture with the sheets hidden: world trees on
the land's own water paint.

## Handoff / resume

Updated: 2026-11-01 CET (integrator)
Commit: none
Implemented: nothing
Validation: none
Next action: find the world land's tree scatter and keep it off the water paint.
Blockers / unverified: FEAT.179 may change the paint itself.

Capture rooms: 104369

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Trees still stand on water: in the 104369 play shot a tree clump sits on the blue water west of the island, and the overview shows a tree in the water west of the island and tree crowns over the blue pond to the east. The note says nothing was implemented.

Look at: 104369 River Lhun, the water west of the island (tree clump on water) and the pond to the east.

Pictures:

## For the judge (UI Fixes, 2026-12-04, lane 6; the coordinator: "send it to the judge with the laptop's four pictures, no code")

Development pictures of main from the laptop, 2026-12-04 01:01-01:17 (storage/wide-1203/lane6/laptop/): trees337-a.png, trees337-b.png,
trees337-c.png (104369 from above, near), wide-104369.png (wide). In none of them does a tree stand on water: the river and the pond east
are clear, the trees and bushes stand on the land. No code changed; the water class the band and the dial filler already refuse
(ForestBand.WATER_CLASS, FillerRanks.extras()) seems to have taken effect with the water work since 12-01. Judge on the pictures.

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: a full tree crown still stands in open water west of the island at 104369 (104369-play-north upper left at about x340 y228; same tree in 104369-overview at about x505 y303), where the land paints water

Look at: 104369, the water west of the island, play north

Pictures:
- <storage>/ticket-shots/shots1207-v1/FIX.337/104369-play-north.png
- <storage>/ticket-shots/shots1207-v1/FIX.337/104369-play-south.png
- <storage>/ticket-shots/shots1207-v1/FIX.337/104369-overview.png
- <storage>/ticket-shots/shots1207-v1/FIX.337/104369-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (5090c95968 2026-12-04 FIX.337: to the judge with the laptop's four pictures (no tree on wate); not re-verified by picture.
