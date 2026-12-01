---
id: "MAPEDIT.1146"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1146 — Redhorn Pass 15248 crevice and 15267 cleft by hand: dip from the path, not under the lane behind the wall

## Request

Request: the user, 2026-11-21 (via the coordinator, from FIX.596's redhorn_pass_smoke red: road steps 9.8, 13.8, 14.4 over
rough_step_max 4.6 at 116223-15248, 15248-15247, 15268-15267): fix the two Redhorn Pass rooms BY HAND, not by a map-wide canyon
rim rule (that rule was counted on FIX.596 and stopped: ~40 canyons, the Bruinen gorge 6969 among them). Later the same day:
"make the kennel cave an instance if it interferes with the terrain logic".
Rooms / stable keys: 15248 Crevice in the Pass (374,-151; 15247 north, 116223 south, 15167 the lower lane behind its west wall,
15253 east); 15267 The Redhorn Pass (382,-150; 15268 south, 15275 east, 15266 west, 15285 A Kennel north).
Expected result: 15248 a crevice the path dips through, its floor a short walk under the path rooms north and south, its east and
west walls rising as rock; 15267 a narrow cleft on the ledge path, its floor a short step from 15268 and 15275. Linked: FIX.596.

## Edit and acceptance

Batch / shared handoff: one branch, mapedit/redhorn-hand (worker under the coordinator).
Edit / owned layer entries: data/overlays/heights_hand.json HS.695 (new): kind `above`, rooms [15248, 15247], by_at_least -4.2:
15248 stands at least 15247 less 4.2 (at most 4.2 under it). bake/hand.py keep_statements() applies it after the canyon sink
(the hand's last word), so the crevice's floor comes back from 96.9 to about 106.4 on arch's last bake numbers (15247 110.6);
HS.120 (116223 over 15248 by 0.3) then lifts 116223 from 106.69 to 106.75 (116221 at 102.75: 4.0, a walk). Offline replay of
keep_statements() on those floors: 15248 106.44, 116223 106.75. Its east rim 15253 (118.5) and HS.42's west face (up 12) keep
the walls rising as rock. The crevice stays a canyon member (land_trench); only its floor is held.
Why this knob: no hand knob takes a room out of a canyon body or sets a member's depth/rim (land_trench reads the lc-3 land form,
a generated layer; land_hand's open_water_sides would lay water). A heights statement is the existing hand knob that outranks
the sink. Words allow no deeper dip: 15248 must be under 116223 (ORDERS) and within 4.6 of 15247, so it ends 4.2 under 15247 and
0.3 under 116223.
Undo: drop HS.695 from heights_hand.json and bake again. Undo restores: 15248 sunk by its canyon (96.9 on the last bake).

15267, NOT fixed by hand (needs a call):
- The kennel IS already an instance: 15285 A Kennel, 15284 and 104292 A Warg Pen are rooms of space:the-old-orc-caves (found.json,
  rule cave, 51 rooms, front 15279 east into 15280 A Cave Entrance; the whole group was walked from 15285 by its exits: the tunnels
  15280-15333, the cells 15287/111212-111221, the pit 15288-15323, 119641-119642, 104292). That is WHY 15267's north counts free:
  room_land.json still names nb 15285 (land_compile reads the MMapper cells), the solve has no 15285, so _canyon_rules() takes
  the side as free (rim = 15267's own solved floor) and sinks the full depth 7.8. Taking the kennel out of the grid changes nothing
  more; putting it back in the open grid would be the opposite of the user's wish. No hand space entry was made.
- A keep_statements() statement cannot fix 15267: the road 15270 (129.1) -> 15271 -> 15268 (121.0) -> 15267 -> 15275 (105.75)
  -> 15276 -> 15277 -> 116314 -> 16493 (92.5) falls 36.5 over 8 steps (4.56 a step on average against rough_step_max 4.6), so
  15267 raised to within 4.6 of 15268 (116.4) leaves 15275 10.7 under it: the red only moves to 15267-15275. Only the solve
  (room_heights' canyon sink with the walk clamps) can spread that descent evenly: 15267 must take no sink there.
- The user's squeeze shape (layout_hand rect against the mountainside) changes the drawing, not the floor: land_trench and
  canyon_sinks read MMapper cells and the solve, so a squeeze alone does not stop the sink.
- Options (design call): (1) a small hand list of canyon exceptions read by tools/land_trench.py (e.g. land_hand.json
  `not_canyon`: rooms never a member, the `never` set), a new but narrow hand knob; 15267 would then be a plain ledge-path room
  with HS.42's faces; (2) FIX.596's rule (b) alone (a free side asks nothing of a member already its depth under a real rim:
  15267's west rim 15266 stands 23 over it), counted on FIX.596 at about 13 members; (3) leave 15267 red until FIX.596's rim
  call. Recommended: (1).
15267, decided by the user 2026-11-21 ("Yes, hand list", option 1): data/overlays/land_hand.json `not_canyon` NC.1 (room 15267,
provenance the user, MAPEDIT.1146), read by bake/hand.py read_land_extras() and handed by tools/land_compile.py to
land_trench.trenches() (`not_canyon`, joined to the `never` set): no member, no fall cell, so no body, sink, census or room_land
edge counts it as canyon. Rule tests: tests/test_land_reading_first.py (a listed end room leaves its body, the rest unchanged; the
reader refuses an entry without provenance). Undo: drop NC.1 (the list may stay empty).
Dependencies / unresolved choices: none. 15257's tree +1.84: not this cause (15257 and its neighbours 15256,
15258, 15279 are no canyon members); left on FIX.596.

## Result and handoff

Geometry acceptance: 15248 not checked in a bake (no bake by workers); proven by the next landing bake (redhorn_pass_smoke:
15248's two steps). 15267 by NC.1: no sink, the solve's walk clamps spread the road (proven by the landing bake).
Focused checks / batch quick gate: see the branch handoff (tools/quick_gate.sh, tools/handover_check.sh).
Found refresh: not needed.
Visual acceptance: not inspected.
Branch / SHA / dirty paths: mapedit/redhorn-hand.
Status / next action / blockers: both at gate; the landing bake's redhorn_pass_smoke proves them.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Unsure: the crevice 15248 is a narrow ledge strip between rock faces, and over the cleft 15267 a flat grey slab floats (overview, also top left of play-north); cannot confirm the dips run from the path and not under the lane.

Look at: 15267-overview grey slab, 15248-close

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1146/15248-play-north.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1146/15248-play-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1146/15248-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1146/15248-close.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1146/15267-play-north.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1146/15267-play-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1146/15267-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1146/15267-close.png

## fix/bumps-2 2026-11-22 (after the verifier's fail on ef78fe98e)

Looked (fix/bumps-2): the grey slab over the cleft west of 15267 is Bridge in the Pass 15265's deck (heights.json fixed: bridge, 124.6, between its banks 15264 120.9 and 15266 127.2), drawn as a bare deck plate with no bridge model: a bridge-model question (FIX.271 / canyon_gorge), not this ticket's NC.1 and not ground. Not changed here.

## Triage 2026-11-30

Verdict c (failed verification, still open): Hand lists landed (6df255a67, c378b0134); verified 2026-11-22 failed/unsure: the crevice 15248 is a ledge strip and a flat grey slab floats over the cleft 15267 (Bridge in the Pass 15265's bare deck, a bridge-model question FIX.271, not this ticket's ground). Owner: other: canyon/bridge model (FIX.271). Table: docs/tasks/triage-stale-1130.md.
