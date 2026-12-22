---
id: "FIX.474"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-28"
---

# FIX.474 — Marsh rooms with no water: the planes stage's reach labelling gives a marsh room's own points to its neighbour's reach (114 of 328 marsh reaches dry)
## Goal and scope

Every marsh room shows some water in its own pools (FEAT.93's wandering patches, not a pond in its middle). Today, by the shipped
water labels (water.bin), 114 of the 328 marsh reaches have no water point: 12583 Muddy Bushes ("Brackish water collects in pools"),
12667 The Sunken Forest, 11902 Path through the Wetlands, and the rest. The 96, by each reach's first room (the marsh-2 preview,
storage/tmp/preview-mume3d-m2):
2913, 3486, 4296, 4301, 4362, 4369, 4380, 4398, 4401, 4403, 7421, 11077, 11081, 11087, 11088, 11422, 11898, 11902, 12042, 12090, 12113,
12118, 12163, 12181, 12407, 12561, 12583, 12667, 12835, 14322, 14343, 14407, 15122, 15714, 16473, 16649, 16741, 16778, 17750, 97259,
99459, 99460, 101508, 101547, 101552, 101559, 101560, 101561, 101564, 101565, 101566, 101577, 101578, 101579, 101591, 101592, 101596,
101597, 101598, 101599, 101601, 101603, 101615, 101616, 101626, 101646, 104233, 104235, 104237, 104241, 104243, 105682, 105683, 108293,
110750, 110883, 110997, 112745, 112894, 112896, 114078, 114079, 114080, 114081, 117357, 117514, 117910, 117917, 117919, 118418, 118422,
118773, 118792, 118991, 118994, 119453.
Owned: bake/planes_faces.py (the reach labelling after its marsh pass, ~line 1215), bake/marsh.py.

Design question (for the user): should a marsh room keep its own pools, at its own water level, even where they touch the water of a
neighbouring marsh that lies a little higher or lower? Today the bake joins them to the neighbour and the room shows none of its own: you
walk into Muddy Bushes, whose words say "Brackish water collects in pools", and see dry ground, its few pools drawn as part of the next
room's marsh. Keeping them means a small step in the water's height where two marsh rooms meet.

Decided by the user, 2026-11-12: "Keep it". A marsh room keeps its own pools at its own level, even where they touch a neighbouring
marsh's slightly higher or lower water; the small step in the water's height where they meet is accepted.

## Acceptance

- Shipped-label marsh reaches with no water point: 114 → near 0 (each one left listed with its reason).
- 12583, 12667 and 11902 each have water points under their own reach, at their own level.
- The marsh still reads as patches over the whole marsh (no pool kept round each room's middle).

## Validation

One preview bake (tools/preview_bake.sh --stale; land, about 18 minutes) and the count of marsh reaches with no water in water.bin's
labels (water.json `points` equal the labels since fix/water-recount). The kept planes tiles (storage/release-keep/trials/<preview>/planes1,
tile pickles: [2]["game"]["water"]["_label"], [2]["new"] = (height, wet, level)) show a room's cell offline. quick_gate.

## Decisions and evidence

Found 2026-11-12 (New Followups), three previews:
1. The water you see is the planes stage's, not water_bake's: water_bake's marsh guard (landed 5ecd94bc9, marsh.guard()) never reaches
   the shipped labels. water.json's points were water_bake's counts and never recounted (12583 read 16 with none shipped, 117514 read 0
   with 13), fixed by fix/water-recount (water_model.recount()).
2. In the planes stage, 12583's cell keeps 4 wet points at its own level (-0.37), but the reach labelling ("touching rooms of one level
   are one ... the gap between two rooms split at its middle") gives them to the neighbouring marsh's reach 75 (12163/12164/12581 at
   -0.25); 12583's own reach then has no point and is dropped. The water is absorbed and re-levelled, not removed.
3. 12667's plate owns no point, so its stand has no level (wl_room NaN); its cell has no wet point after the marsh pass.
4. A planes-stage guard (fix/marsh-water-2 9ce8eb58d, not landed: no gain) adds the noise's wet points where a marsh room has none at
   its own level; it cannot help while the labelling gives those points away.
Next: in the labelling, a marsh room's points at its own level keep its own reach (not joined to a neighbour of another level), then
the guard tops a room up to its noise share; 12667's case needs its level from its plane, as the guard's rect carries it.

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: none (fix/marsh-water-2 9ce8eb58d holds the guard and the planes-stage plumbing)
Implemented: water.json recount (a47c0c51b); own_points()/planes_guard() (fix/marsh-own-reach): 12667 9 points; top-up (fix/marsh-topup: a marsh room with own points under half its noise share is filled to it): 12583 0 -> 11, 117514 13 -> 41, 138 marsh rooms gained, one 48 -> 44. 1 of 347 marsh rooms dry: 11902
Validation: preview storage/tmp/preview-mume3d-mt2 against preview-mume3d-mo, water per room's own reach
Next action: 11902 Path through the Wetlands: its reach is a 1x2-point sliver on the cell's edge (level 0.198); the planes tile has 1 wet point at its level inside the cell, so the top-up took nothing: print planes_guard's own/noise/off for room 11902 in the next marsh preview (is `others` covering its rect, or keep_off's stand cut after the guard?)
Blockers / unverified: which of the two removes 11902's water

## Follow-up 2026-11-13: dry marsh rooms by quota and by the closed sides' cut (fix/marsh-own-pools)

Diagnosis: storage-notes/marsh/marsh-levels-2026-11-13.md (11902 Path through the Wetlands: 2 noise points, both cut by 11907's closed side).
Cause: planes_guard topped a room up against the noise's pools in its rect (0 or 2 there: nothing added), and water_bake.closed_side_banks
cut any reach's water near a closed side and judged "marsh" by name. Fix: planes_guard's quota is ceil(TOP_UP * share * free points), the
shortfall taken from the rect's lowest-noise points, always at the room's own level; a closed side cuts only its own reach's points
(water_ends.closed_cut()); water_bake's marsh tests (water_rooms, land_beside, closed_side_banks) use marsh.is_marshy. Not done: planes_faces
lowest-neighbour fill inside a marsh rect (file at its size limit; 7 points on main); the name test remains in hand.py:232 and
surface_paint.py:117 (wet_room: also wet for non-SHALLOW water rooms, not clearly the same rule) and water_bake.py:~1744, tools/side_kinds.py:378.
Check after the next bake: marsh rooms with no own point 8 -> 0 (117916 has no reach at all, separate), under a quarter of share 37 -> ~0.

## Follow-up 2026-11-13 (ThinkPad): the rest of the class, previewed and counted

Census: `tools/marsh_census.py --world=DIR --planes=KEEP/planes1` (every water.json `marsh` room against the shipped labels in its rect).
Main e7f457db9/f42967139 -> preview of this branch (seeded from release keep 20261113-125907.22Ty):
- dry marsh rooms (0 own points) 8 -> 0 (11902 Path through the Wetlands 0 -> 13 own points at its own level 0.2405; 12583 15, 12667 9);
- under a quarter of the design share 37 -> 0 (12190 Marshy Ground 1 -> 17);
- another reach's water at another level inside a marsh rect: 4 rooms / 7 points -> 7 rooms / 14 points, every one either the
  neighbour's water touching the rect's edge row or column (the accepted step where two rooms meet) or a course through the room
  (12090, 12181: reaches with no room); no marsh room's own pool stands at a neighbour's level.
Causes fixed beyond 2253dd026: the lowest-neighbour fill in planes_faces gave a marsh rect's unclaimed points another reach's level
(own_points() now takes them, at the room's level); a closed side's cut spares a marsh's water (water_ends.marsh_labels: reaches
holding a marshy room) and anything inside a marshy room's rect even of its own reach (12190 shares the Forglanduin's reach: 12189's
west side took 16 of its 17 pools); other water at a closed side is cut as before (cutting only the side's own reach left 8197
River a spur over a drop: R1 ledge 73 -> 95 in the first preview, 81 now).
Water ratchets on the preview: R1 99 (133), R1 ledge 81 (85), R2 17 (19), R2 ledge 20 (21), R10 apart 14 (40), narrow 40 (69).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 12583 Muddy Bushes and 12667 The Sunken Forest still show no pools of their own: each room is a flat green-tinted square of dry ground (12667 a hard-edged square patch); the only water near 12583 is the neighbouring marsh to its west and north.

Look at: 12583 close/play-north, 12667 close/overview: no water inside the rooms

Pictures:
- <storage>/ticket-shots/2026-11-22-b3b/FIX.474/12583-play-north.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.474/12583-play-south.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.474/12583-overview.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.474/12583-close.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.474/12667-play-north.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.474/12667-play-south.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.474/12667-overview.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.474/12667-close.png

Capture rooms: 12583, 12667, 11902
