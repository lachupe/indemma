---
id: "FIX.490"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FIX.490 — Hedges and trails: briar hedges drawn as low green mounds (and listed Drawn and Missing at once); a thin second trail drawn beside an already drawn path
## Goal and scope

The user's walk, 2026-11-13 evening, along the Great Hedge (Bree / South Downs):
1. **Briar hedges as green mounds.** 5001 Top of the Trail: "this green crap in the north, is that really a briar or hedge? Do we need a model for this?" The north side, whose words say "the impenetrable briars of the hedge ... barring the way north", is drawn as a low wavy green mound (the bank/mound piece). The room panel lists it under Drawn ("impenetrable briars of the hedge north") AND under Missing ("hedge of impenetrable briars"); on 104164 Trail along the Hedge the user asked the same ("how is the long hedge along north both drawn and missing in this room??"). The same green strips at 13289 Riverbluff Walk (MAPEDIT.581) are likely this piece.
2. **A thin second trail.** 104164 Trail along the Hedge: "what is this small trail between the rooms?" and at 5001: "The path is already drawn, I stand on it." A thin trail line is drawn beside/between rooms where the room's path is already drawn.

## Acceptance

- A hedge/briar side named by the words draws a hedge (a hedgerow of dense thorny bushes, impassable), never a bare green mound; check the models we have (keep/meshy, assets/nature, the RC1 branch feat/226-hills-r7 S7: `next_hedgerow_run_laid`, a dense thicket, thorn-brake model row "next") before asking for a new model (docs/model-requests.md row if none fits).
- A side is never listed both Drawn and Missing (the panel's two lists agree; a test over the room records).
- No trail line drawn where the rooms' own path already runs; find what draws the thin line (far_ways? road pieces per exit?) and count doubled trails before -> 0.

## Validation

Census/record check for Drawn-and-Missing on the same side (count -> 0); a count of hedge sides drawn as mound; quick_gate.

## Decisions and evidence

User screenshots 2026-11-13 ~22:00 (rooms 5001, 104164). Related: MAPEDIT.581 (13289 green strips), RC1 blockers/hills branch feat/226-hills-r7 (hedges, thickets: unlanded).

- Decided by Fable, 2026-11-14 (the user: "Involve fable for decisions if necessary"): part 1 lands as the hedge commit of its own
  package if it applies to main alone, else with the hills branch. It does not apply alone (42f549b62 builds on the earlier S steps:
  bake/side_blocker.py is not on main), so part 1 and MAPEDIT.681 wait for feat/226-hills-r7's landing: "done in 42f549b62, waits for
  the hills landing". Part 3 is traced from the data first (each room's MapPresentation.roads() / road_data per side and the painted
  routes touching 104164 and 5001), fixed at the source where both systems lay a path on one side (the painted walk yields where the
  floor lays its own line); a capture is asked for only if the trace shows one system alone.

- Part 3 trace (arch, 2026-11-14, main's map and layers): no trodden path touches 104163-104165, 104186, 5000 or 5001 (adjacent rooms);
  the room floors lay a trail (MapPresentation.roads(), style trail, width 1.6) on 104164 west and east, 104165 west and south, 5000
  west and north, 5001 south, from the exits' ROAD flags; the bake's painted routes (bake/surface_paint.py way_of(), the same ROAD rule)
  lay a trail (half width 1.25) along the same walks, each with its own meander. Both systems draw these sides; which one shows on a
  land room's floor is not readable from the code, and making the painted route yield blind could take every road off the land. So
  (Fable's rule, fallback A): one off-screen capture of 104164 decides, then the duplicate yields at its source.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: fix/490-hedge-trail
Implemented: part 2 (Drawn and Missing at once): tools/room_notes.py drops a missing item a drawn item already says; 5187 -> 292
pairs map-wide (124 DISAGREE, kept). MAPEDIT.678 done.
Open: part 1 (hedge as a hedgerow, not a mound) is the S7 commit 42f549b62 on the unlanded feat/226-hills-r7: land or cherry-pick
it there, not twice; MAPEDIT.681 waits on it. Part 3 (the thin second trail at 104164, 5001) is not located: two systems may lay a
path in a room, the room floor's road lines (MapTerrain.lay_floor(), terrain.gdshader) and the bake's painted routes
(bake/surface_paint.py paint_paths(), PATH_CLAIM); a capture of 104164 decides which draws the thin line.
Blockers / unverified: the room notes need the room_record notes step of a bake.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 5001: the low green mound strip is still drawn on the north side; 104164: a thin second trail line still runs beside the drawn path. Only part 2 (panel notes) landed.

Look at: 5001-close, 104164-close

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/5001-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/5001-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/5001-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/5001-close.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/104164-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/104164-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/104164-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/104164-close.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/13289-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/13289-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/13289-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.490/13289-close.png
