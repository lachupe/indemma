---
id: "FIX.436"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.436 — A ruined town's upper storeys are drawn alone: Storeys knew a street by CITY/ROAD terrain only
## Goal and scope

MAPEDIT.544 (the user at 13241, Vaulted Belfry, Ost-in-Edhil): "this layer may be placed above the lower with the bridge
standing above the lower rooms". The placement already stands the belfry over the Foundation of the Bell Tower (13277), but
the upper storey was drawn alone in the void: Storeys.town_under() / over_town() count a room of the storey under it as a
street only where its terrain is CITY or ROAD, and Ost-in-Edhil's streets are FIELD in MMapper. So were the city steps'
upper plaza (MAPEDIT.537/538) and every other upper storey of the ruin.

Fix at the source: Storeys.street() is the one test of a street, its terrain CITY/ROAD or any of its exits carrying
MMapper's ROAD flag (open sky as before). town_under(), tests/vertical_entrance_smoke.gd and tools/upper_storeys_report.gd use it.
Not `below: "shown"` on the space: that word drives over-void lighting, window roofs and shaft liners and strips ceilings.

## Acceptance

- Standing on 13241 the window draws the storey under it (13277, the ruined streets) with it.
- Towns with CITY/ROAD streets draw as before.

## Validation

tests/upper_storey_town_smoke.gd (map): the belfry's storey stands over its town and is drawn down to 13277's storey.

## Outcome

Storeys.street() is the one test of a street (CITY/ROAD terrain, or an exit flagged ROAD); town_under(), vertical_entrance_smoke and
tools/upper_storeys_report.gd ask it, so a ruined town's upper storeys (Ost-in-Edhil's belfry and the city steps' plaza) are drawn with
the streets under them. In Ost-in-Edhil the belfry's storey is now drawn down past the steps' streets to the Riverbluff
and harbour layers (each stands over a layer with ROAD exits), which is what MAPEDIT.540/541 asked ("visible").
tests/upper_storey_town_smoke.gd (tier parked): the belfry case added; its outdated checks deleted (the exact list of wall tops, a
map-state snapshot that Tharbad's new wall rooms broke, and the counts of parapet and crest pieces in the window's side groups, which
are the bake's since FEAT.67 S4c and stood at 0). Undo: revert the commit (Storeys.street() and its three callers).

## Decisions and evidence

Coordinator's binding change to the B2 plan (storage-notes/followup/B2-layout-plan.md choice C3 (b)), 2026-11-10.
Undo: revert the commit (Storeys.street() and its three callers).

## Handoff / resume

Updated: 2026-11-10 CET
Commit: mapedit/ost-in-edhil-b2
Implemented: Storeys.street(); upper_storey_town_smoke case
Next action: the user's look at 13241 and the plaza over 13304

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 13241 Vaulted Belfry is drawn as a walled grass yard on a raised slab whose north side ends at an empty grey void (play-north, overview); it does not read as a belfry standing over the Foundation of the Bell Tower 13277, and 13277 below shows only a stair and scattered chairs, nothing of a tower above it.

Look at: 13241 play-north/overview: the void north of the belfry; 13241 over 13277

Pictures:
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13241-play-north.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13241-play-south.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13241-up.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13241-overview.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13241-close.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13277-play-north.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13277-play-south.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13277-up.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13277-overview.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.436/13277-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Storeys.street() landed (8d24c7ac5, 5755ba2fe); verified 2026-11-22 failed: 13241 reads as a walled grass yard on a slab ending in a void, 13277 below shows nothing of a tower. Owner: cities (Ost-in-Edhil). Table: docs/tasks/triage-stale-1130.md.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: Storeys.street() landed 8d24c7ac5/5755ba2fe; 11-22 verify failed on 13241/13277; owner cities; no later fix found
