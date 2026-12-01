---
id: "FIX.339"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
