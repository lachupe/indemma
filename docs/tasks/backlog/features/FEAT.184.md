---
id: "FEAT.184"
kind: "feature"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
---

# FEAT.184 — Water depth per kind, and depth that makes banks
## Goal and scope

Part of FEAT.133 (BAKE.5, water). Today every bed sits just past BED_LEAST 0.3 (COURSE_DEPTH 0.35), so brooks, the Anduin
and marsh look equally shallow. Give each water kind a target depth: marsh and puddles 0.3, brooks and fords about
0.4-0.5 (walkable, under WADE_DEPTH 0.7), big rivers and lakes deeper than wading.

Use depth to make banks (the user, 2026-11-02: "This is actually a great solution where we need deeper banks"): where a
room's words call for a steep or high bank (River Isen 18520/18404 "steep slope of half a dozen yards", Swirling Anduin
98496 "a steep face of rock rises", the S3 climb-out sides L), a deeper bed there gives the bank its height. Depth comes
from the water kind plus the bank words, and bank faults and ledges there are wanted, not counted as damage.

Comes after the R8 bed-depth fix (beds under water rooms get the full 0.3).

## Acceptance

- Each water kind has one target depth, decided with the user from a few pictures (the Anduin, a brook, a marsh).
- Brooks and fords stay walkable (under WADE_DEPTH); big rivers and lakes are deeper than wading.
- Where a room's bank words call for a steep or high bank, the bed is deeper there and the bank stands to that height;
  the water rules (R6, ledges) count those banks as wanted, not as faults.

## Validation

A release bake and its map tier; the water census against the ratchets; pictures of the Anduin, a brook, a marsh and
the named bank rooms for the user.

## Decisions and evidence

The user asked for it on 2026-11-02 after release o2 (R8 7580 to 7610 accepted). Known costs: steeper banks (R6,
ledges), which the user takes as a tool, and the body in deep water.

## Handoff / resume

Updated: 2026-11-02
Commit: none
Implemented: none
Validation: none
Next action: after the R8 bed-depth fix lands, propose the depths per kind with pictures for the user
Blockers / unverified: the R8 bed-depth fix first
