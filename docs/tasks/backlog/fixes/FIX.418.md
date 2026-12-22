---
id: "FIX.418"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/water"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.418 — Ost-in-Edhil falls (119439-119442): the local frames have no water or pit floor, so side pieces stand in the air over the fall
## Goal and scope

At the falls of Ost-in-Edhil (rooms 119439-119442) the local frames have no water or pit floor under the drop, so the side pieces
(rocks, banks, posts) stand in the air over the fall.

## Acceptance

- A frame over a fall has the water or pit floor the land has, and no side piece stands over empty space.
- A rule test: no side piece stands over a frame cell with no floor.

## Validation

The bake's side checks; an off-screen picture of 119440.

## Decisions and evidence

Found by P2.2 during FEAT.67 S4 (storage/laptop-channel/FROM-LAPTOP.md, "PLEASE LAND feat/67-s4 2ad4ea85f", 2026-11-09); not fixed in that branch.

2026-11-09 (FEAT.67 small-faults S3, fix/67-small-faults; needs the bake, not the edge bake). Cause: the four rooms of the falls are deathtraps, which
the game never draws (MapLayout.deathtrap()): the dark strip is the hole where they would be. A frame's sides are laid on flat ground
(side_frames.flat_ground()) that had no water sheet and no idea of a hole, so T9 and the footing never saw water or a drop in any frame: the falls'
boulders and bushes stood over the hole, and reeds, stones and walls stood in the frames' water rooms. Fix: flat_ground() marks, from the map's facts,
each frame room that is water (terrain WATER, RAPIDS, UNDERWATER) or a deathtrap (a pit) in Ground.closed; side_water.in_water() holds both, so the land's
T9 (nudge to the dry side of the band, drop, verify) applies in frames; side_pieces.stand() keeps a piece's footing off a pit; a drop across the band
closes the side (wet_spans, T0/T8); a side with no floor either side whose every piece fell is the drop's (the header's `held` "drop", the client stands
down; listing row `drop`, owned). Scratch side pass on the merged tree (storage/tmp/s3faults, store after c9974e4ee): failures 0, unlisted 0; frames
240291 -> 236055 pieces: 2324 moved to the dry side, 4236 dropped, 271 sides (Ost-in-Edhil 982, the River Bottom 1436, Dunland 919, world storeys
1713 ...); 46 sides held "drop" (the falls' three inner sides, Airy Descent 13321/13323, 7831, 8584 ...). Seen: the falls' strip is clear, a few bushes
on the dry east rim; Airy Descent (13321) loses the low dry-stone wall that stood round its hole. Rule test: tests.test_side_frames WaterAndDrops.
Captures storage/p22-faults/s3/{before,after} (falls, falls-s, airy).

## Handoff / resume

Updated: 2026-11-09 CET
Commit: 64f680150 (fix/67-small-faults)
Implemented: frames' flat ground knows water rooms and deathtraps; T9 and footing apply in frames; held "drop"
Validation: scratch side pass failures 0 / unlisted 0; side_one_drawer, side_draw, architecture smokes; captures falls/falls-s/airy
Next action: the user looks at 119440 after the block's bake
Blockers / unverified: none

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The Ost-in-Edhil falls rooms 119439 and 119441 are each drawn as a flat red-paved DEATHTRAP slab floating at the edge of an empty void, a wooden stair leaning onto it; no water, no falls, no pit floor. Nothing reads as a waterfall.

Look at: 119439 play-north/close, 119441 play-south/overview

Pictures:
- <storage>/ticket-shots/2026-11-22-b2b/FIX.418/119439-play-north.png
- <storage>/ticket-shots/2026-11-22-b2b/FIX.418/119439-play-south.png
- <storage>/ticket-shots/2026-11-22-b2b/FIX.418/119439-overview.png
- <storage>/ticket-shots/2026-11-22-b2b/FIX.418/119439-close.png
- <storage>/ticket-shots/2026-11-22-b2b/FIX.418/119441-play-north.png
- <storage>/ticket-shots/2026-11-22-b2b/FIX.418/119441-play-south.png
- <storage>/ticket-shots/2026-11-22-b2b/FIX.418/119441-overview.png
- <storage>/ticket-shots/2026-11-22-b2b/FIX.418/119441-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Frame ground knows water rooms (64f680150, b75047637); verified 2026-11-22 failed: 119439 and 119441 are red-paved deathtrap slabs at the edge of a void, no water, no falls. Owner: cities (Ost-in-Edhil falls, FIX.619). Table: docs/tasks/triage-stale-1130.md.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: side_frames.py:23 flat_ground knows water rooms and deathtraps; verified failed 11-22 (red slabs)
