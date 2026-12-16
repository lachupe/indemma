---
id: "FIX.1194"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1194 — A lid sits on its walls at every scale and role (full size, squeezed, kit-built): no gap, no float, no plank, never missing while the house is entered
## Goal and scope

Request: The user, 2026-12-16: "The double walls and bree houses upper parts seem to be the biggest issue." Reports (verbatim): "The lids do
not quite float, but the solution seems to be a strange square plank" (FIX.1087, broken 2026-12-16), "the roof should be there, still."
(MAPEDIT.1411), "there is a gap between roofs and the walls" (MAPEDIT.1445), "Houses? Roofs?" (MAPEDIT.1443), "This is getting
ridiculous" (MAPEDIT.1454, Blue Trout Inn 118157: the upper part a heap of stacked plank boxes over the house).
Outcome: A house's lid touches its walls' tops and covers its rooms at every scale and role (full size, squeezed, kit-built), with no gap, no
float and no plank; it stays when the house is entered (the cutaway hides only what is over the figure). The FIX.1087 cause stays in view:
MapRoof.fit() lifts the roof over the up way's stair (map_roof.gd), so a house with a way up gets a floating lid.
Depends on: FIX.1087 (broken 12-16), FEAT.633 (Bree house kit: its stage 0 may own this), FEAT.407.
Constraints: ADR 0212 (one fact, one writer); tests guard the rule over any map.

Fact and owner: to look up (tools/facts.py who) when work starts; a new row if none.

## Acceptance

- The roof's lowest edge touches the walls' top, by rule over the release world and in pictures of the user's rooms (3917, 11532, 114395, 3898, 113256, 8010, 106590, 118157).
- A squeezed house's way up draws no plank above the lid: the way fits under the lid or passes through a hole in it; the roof is never lifted for the stair.
- The roof stays when the house is entered and when it is the entrance.

## Validation

The census named in the acceptance as a rule test; pictures of the covered rooms after the bake.

## Decisions and evidence

Filed 2026-12-16 by the Stabilization session from a ticket analysis (<storage>/ticket-analysis-1216/clusters.md, its class table names every covered ticket with the user's words). Duplicate check: task_index.py find on about 20 phrasings, hits only the covered tickets.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: refine (indemma-refine) and find the drawer that writes the fault
Blockers / unverified: none
