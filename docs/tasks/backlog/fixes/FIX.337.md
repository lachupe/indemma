---
id: "FIX.337"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-01: failed, see the record"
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
