---
id: "FEAT.95"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.95"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.95 — Spikier mountains by the trails (mountains bake round 4)
## Goal and scope

The user, 2026-10-22 (FEAT.86 round 4): "Anything that would make mountains around the trails more spikey? Add more rocky
feelings?" The shader side (rocky ground, outcrops, scree, boulders) landed with FEAT.86 round 4. The bake side, "Round 4 bake
(pits, spikier trails)", the user answered "sounds good"; the pits half landed with fix-3 (terrain/ledges-pits). This is the
other half: the land's own shape beside the trails in mountain country (bake/mountain.py), not the shader.

What a walker along a mountain trail sees today (the Redhorn pass, storage/tmp captures of 2026-10-22, cmp-pass-mid): rounded
ridges with soft crests, the trail on a broad green floor, the rock starting well off it.

## Plan

1. **Spires by the trails**: rock pinnacles in mountain country (the field's share), in a band WALK_CLEAR..SPIRE_BAND cells off what
   is walked (the rooms' stands, the corridors, the ways into the spaces), from a short warped ridged noise sharpened and cut over
   a threshold, so they stand in groups with gaps. Added after the erosion (the thermal pass would round them off), and only ever
   raising the land: no corridor, stand or rect changes, so no walk, ledge or door changes.
2. **Walls nearer the trail**: the relief comes in closer to what is walked (WALK_CLEAR 0.08..0.45 cells now).
3. **Measured**: the bake report gives, in the band off the walks in mountain country, the 90th-percentile slope and the peaks
   per hundred points, before and after.

Licences: nothing from outside (procedural noise in our own code; no models, pictures or height data).

## Acceptance

- Along the mountain trails (the Redhorn pass 15164/15266, the pass-mid and trail views) the land beside the trail stands up in
  rock pinnacles and steeper walls, not rounded ridges; the trail itself, the rooms' stands and the ways in are where they were.
- The band's 90th-percentile slope and peak count rise (report numbers).
- The map tier once on the trial bake; walks and ledges unchanged (ledge count as main).

## Validation

Trial release bake on the desktop; captures of the pass and the trails before/after; the map tier once at hand-over.

## Decisions and evidence

- The round 4 proposal's own text did not survive mume-00's context compaction; the record is built from the user's words above
  and the hand-over (docs/tasks/mountains/HANDOVER.md "Open" 3).

- Trial 1 (7c342376d): a ridged noise cut at a level, at most 15 units on a 4-unit grid; the user: "I dont see a single difference
  on the screenshots provided". Trials 2-3 (614d05088, 18cca7d6b): pinnacles instead, one in a jittered square, a concave flank to
  a point, broken by crags, 0.35-3.5 cells off the trails. Trial 3: 40-80 units tall, 14-24 at the foot, 70 % of 34-unit squares;
  spire_points 10225, tallest 70.8; land raised >10 units on 15313 fine points (trial 1: 1699 at trial 2's size). Baked from trial 3
  of FIX.263 (world_bake.py --from-stage=fine_field, desktop storage/tmp/spires95/world4); placement maps placement_<room>.png;
  pairs p-*.jpg (no spires against the pinnacles at 8232, 7770). Seen: clearly spikier ridges round the passes; close by, the
  pinnacles read as smooth cones and one can stand in front of the trail's view.

- Trial 4 (f73ef1268, the user: "rockier up close (no smooth cones) and keep them out of the trail's view"): wandering feet
  (SPIRE_LOBE), ledges (SPIRE_LEDGES 7), crags 45 %; set back 1-4 cells from what is walked, half as tall nearest it
  (SPIRE_LOW_NEAR). spire_points 3928, tallest 68.6; >10 units on 5823 fine points. Desktop storage/tmp/spires95/world5,
  pairs p-*.jpg: from above (116221) jagged many-tipped ridges beside the trail; along the trail (e7770, pitch 0.15) the trail
  stays clear; from 70 units off (n7770) pinnacles still stand between that far camera and the room.

- The user, 2026-10-24: "Yes, this look." Gate red at first: world_bake's self-check (a corridor a cell off read as nothing walked):
  walked_clearance() worked the distances out only to WALK_CLEAR's reach, 99 beyond, so the pinnacles kept off the rooms' stands
  but not the corridors past 0.6 cells. Fix: the distances run out to SPIRE_BAND's end; the falls beside a mountain room by its
  terrain. Final trial (quick_gate's, 3275effff, desktop storage/tmp/spires95/world6): spire_points 10020, tallest 68.6; the band's
  slope p90 2.364 to 2.757, peaks 2.216 to 2.021 per hundred points. Sheets f-*.jpg, main (with FIX.263/264) against FEAT.95: the
  same look as trial 4, the trail at 7770 clear.

## Handoff / resume

Updated: 2026-10-24
Commit: feat/95-trail-spires 3275effff
Implemented: rock pinnacles beside the mountain trails (bake/mountain.py spires(), SPIRE_*): one in a jittered 34-unit square
(70 %), 14-24 units at the foot, 40-80 tall, wandering feet, ledges, crags; 1-4 cells off every stand and corridor, half as tall
nearest; the walls a little nearer the trail (WALK_CLEAR 0.06..0.32); the band's slope and peaks in the report
Validation: quick_gate --auto at 3275effff: python 38 modules; trial bake; map tier 135 of 139: elevation_frames (recorded heights,
any rebake), height_invariants (the env-var run lays out on data/world's floors; with the trial installed: pass), seat_vertical (with
the trial installed: pass), props_golden (red on the shipped world too)
Next action: the coordinator's release bake
Blockers / unverified: the laptop's frame time on the spikier land, not measured
Proposed TODO / changelog text: FEAT.95: the mountains by the trails are spikier: groups of rock pinnacles with ledges and broken
faces rise one to four cells off every trail, lowest nearest it, so the trail and its view stay clear.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed (TS-8 / bake gate records)
