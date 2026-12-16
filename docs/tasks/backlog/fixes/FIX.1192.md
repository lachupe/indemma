---
id: "FIX.1192"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1192 — A way up or down is never a plain slab, block or plank: a hole with its opening, a ladder, a stair or a hatch lying on the room's ground, one arrow per way
## Goal and scope

Request: The user, 2026-12-16: "Another important tickets were the exits: exits down and doors". Reports since 2026-12-08 (verbatim):
"huge slab is back. to the north" (MAPEDIT.1385, 3029), "sqaure slab instead or \"rootdoor\"" (MAPEDIT.1391, 6859),
"this concrete squarew block as exit down is strange here. ladder would be better" (MAPEDIT.1409), "wtf is this quare block again?"
(MAPEDIT.1410, 106590), "what is this block to the west before curtain?" (MAPEDIT.1429), "The lids do not quite float, but the solution
seems to be a strange square plank" (FIX.1087 verdict 12-16), foliage covering the exit down (FIX.1092 verdict 12-16), "why is there
double arrow?" (MAPEDIT.1401), crossing arrows (MAPEDIT.1392), "The exits down in miniatures often do that" (MAPEDIT.1456, 102652).
Outcome: Every way up or down is drawn as the thing its room's words name (hole with a dark opening, hatch, ladder, rope, stair), standing on
the room's ground; never a plain slab, block or plank over the opening; one arrow per way. FIX.795 (done 2026-12-10) did not hold: the
slab keeps coming back on seven rooms in nine days.
Depends on: FEAT.272 (ways drawn from words); FIX.795 (done, did not hold); FIX.380 (miniature down exits, MAPEDIT.1456).
Constraints: ADR 0212 (one fact, one writer); tests guard the rule over any map.

Fact and owner: to look up (tools/facts.py who) when work starts; a new row if none.

## Acceptance

- No way up or down is drawn as a solid slab, block or plank over its opening; a release-world census of way pieces by kind fails on any "slab".
- A hatch or cover lies on the land under its whole footprint, not at its edge.
- One arrow per way: no doubled or crossing arrows.
- The user's rooms (3029, 6859, 106590, 102652 and the rest in the covers table) show the named way.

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
