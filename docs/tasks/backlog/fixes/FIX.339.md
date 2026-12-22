---
id: "FIX.339"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.339 — R10 water channels: 134 pairs of water rooms side by side not joined and 129 joined only through a neck under 3 points
## Goal and scope

R10 (bake/water_verdict.py channel_faults): rooms of water side by side keep their water joined, through a channel at least
CHANNEL_LEAST (3) fine points across (a room is 8). On release 2026-11-01b: 134 pairs "apart" (not joined) and 129 "narrow" (joined
only through a neck under 3 points); tests/water_verdict_ratchet.json holds them as ceilings. The user (2026-11-01): narrow gaps
always looked strange; land R10 and see, and investigate.

## Acceptance

- R10 apart and narrow go down, by the cause, not per pair; the ratchet lowered.

## Validation

`python3 bake/water_verdict.py census data/world`; tests/test_water_verdict_ratchet.py.

## Decisions and evidence

First look (trial bake world2, 2026-11-01; pairs in storage/bake-runs/release-trial/r10-pairs.json, the release's in
storage/bake-runs/r10-pairs-release.json): every pair shares a full side (1 cell) and both are water-class plates. Narrow pairs are
mostly thin rivers: each room's own water is 20-40 of its 64 points, joined at the shared edge through a 1-2 point neck, so the
two rooms' river bands likely do not line up across the edge. About half the pairs (both kinds) are at steps, water levels 0.5-9
apart. Of the apart pairs, 104 have a room with under 16 wet points of its own. At the release, new on the newer land: apart
11893-11917 and 12192-119686, narrow 12826-12827 and 6941-6944; gone: narrow 16823-17140, 16824-17141, 5038-5039.

## Handoff / resume

Updated: 2026-11-01 CET (integrator)
Commit: none
Implemented: the ratchet at 134 / 129 (release 2026-11-01b)
Validation: census above
Next action: for a few narrow pairs, compare the two rooms' wet columns at the shared edge (offset of the river bands) and find the
stage that draws each room's water band.
Blockers / unverified: whether a step between two levels should count as a channel at all.

## Closed (2026-12-17)

Done on main by the cause. Measured with `python3 -m bake.water.water_verdict census data/world` on main's shipped world
(98c7caa8ee): R10 apart 134 -> 16, narrow 129 -> 37. The causes removed:
- the polish no longer parts or narrows a link: bake/water/outlines.py channel_guard() gives back every point let go in the
  window of a link that would fall under CHANNEL_LEAST (link_fault()), and thin_water() keeps water narrower than
  CHANNEL_KEEP from being polished off;
- FIX.474: the planes stage's reach labelling no longer gives a marsh room's own points to its neighbour (marsh pairs went
  from apart to joined; its preview counted R10 apart 40 -> 14, narrow 69 -> 40).
The ratchet's R10 rows are lowered to today's counts (apart 16, narrow 37) in tests/water_verdict_ratchet.json; the other rows
are left as they are. The residue is still R10 (the same check counts it: 16 apart, 37 narrow) and still the class the user found strange
("narrow gaps always looked strange"): one river's rooms joined through a neck at one level (Lhun, Misty 8076-8079,
Celebrant, Glanduin) and shallow riverbank rooms whose water stands apart from the river (Swanfleet 11890-11917, Gladden
Fields). It is FIX.1219's, with the sample of 2026-12-17.
