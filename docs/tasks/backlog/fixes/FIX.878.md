---
id: "FIX.878"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.878 — A built town room loses half its flat core to a neighbour's overlapping land (121320 Inside a Decaying Building: core 4x3 points peeled to 2x3)
## Goal and scope

121320 Inside a Decaying Building (city, plate kind built) has a block of 4x3 land points with no side bands (heights.json inset 0,0,0,0; core [4522,4526,2565,2568]), yet its plate came out 2x3 points (surface.json rim 0.98 east-west, 1.98 north-south). The planes stage peels a built room's core until it keeps only points the room owns itself (bake/planes_faces.py, the plates_on_shared_cores branch, core_claims.kept_box) when a neighbouring room's land claims some of them. So a room inside a town building loses half its floor plate to an overlapping neighbour, and its trapdoor down (1.6 x 1.4, even the small 1.1 x 0.95) fits nowhere: the 14th way in tests/way_plate_ratchet.json (bake1204, raised by the user's word 'go on for now').

Fact and owner: the plate (surface.json plates): bake/planes_faces.py write of round 4b; the core's owner points (core_claims)

## Acceptance

- Find the neighbour that claims 121320's core points and why (overlapping town rects, a storey, a stand ring).
- A built room's plate is never peeled by a room that does not stand on that land; or the overlap is removed at its source (the town rect).
- 121320's way down fits its plate; tests/way_plate_ratchet.json back to 13 (or lower with FIX.731).

## Validation

A planes-stage dry run on a copy (the coordinator's call), reading report plates_on_shared_cores; bake_ways plate count.

## Decisions and evidence

Caves, 2026-12-04, read from the kept release land of bake1204 (storage/release-keep/20261204-001008.hC5e/land). Separate from FIX.731 (natural rooms banded on most sides). The user asked: 'But why is there so little space?'

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: name the neighbour from the planes stage's owner array (one planes dry run), then fix at the town rect or the peel
Blockers / unverified: the neighbour is inferred from the numbers, not seen
