---
id: "FIX.485"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.485 — Ost-in-Edhil from 12742 drawn as a generic portal arch: draw the ruined city on the bluff; class: city, town and ruin instances shown as portal

## Goal and scope

Ost-in-Edhil seen from 12742 The Estelin shows a big pale stone arch with the city miniature inside it. The arch is the generic "portal" presentation (readings_instances space:ost-in-edhil geometry.shown = "portal"). The words say ruins of an ancient elven city on carved rocks / a granite bluff above the river, copper gates fallen, wall breached, parts collapsed into the river; 12742 also lists Missing: carved rocks, ruined city above.

Fix: no portal arch for a city; draw the ruined city (broken wall, fallen gate, rubble) on the bluff. Class: count instances shown as "portal" whose type is city/town/ruin and pick their way-in from the words.

## Acceptance

- 12742 shows the ruined city on the bluff, no arch; the "Missing: carved rocks, ruined city above" lines disappear.
- Count of city/town/ruin instances shown as portal: before -> 0 (or named exceptions with quotes).

## Validation

Count over readings_instances (type city/town/ruin with shown=portal), `tools/quick_gate.sh`.

Named checks: a new test: test_city_instance_not_portal.py (to be written by the fix: no city, town or ruin instance is shown as a portal).

## Decisions and evidence

Related: MAPEDIT.391, MAPEDIT.541 (Ost-in-Edhil), FIX.483, FEAT.274, FEAT.275, MAPEDIT.580 (filler houses). Queue: after the unlanded entrance branches, with the Blue Mountains gate size. Source: HANDOVER-2026-11-13.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: count portal-shown cities; design the ruined-city presentation
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main

## Capture

Capture rooms: 12742
Capture views: far
Look from the south at the bluff of Ost-in-Edhil.
## Closed (2026-12-17)

Old-bugs batch 7. Verdict: the problem no longer exists in this form.
- The generic "portal" arch with a city miniature is gone: a way into a place is drawn by the bake's portal piece
  (data/world/edges.json.gz `portal.piece`), and readings_instances' geometry `shown` is only a note of the reading run.
- Census now (edges.json.gz, ways into spaces whose instance reading says city, town, ruin or village): pieces town 4, gate 2,
  village 7, house 5, hut 3, door 16, window 13, waymark 6, none/empty 10, cut 1, inset 1, stairwell 1; no arch piece exists.
  Ost-in-Edhil's ways from 12638 and 12640 are `town` with the hand's ruins model (Ost_in_Edhil_Ruins.glb, layout_hand.json
  space:ost-in-edhil); 12742 N into the Empty Harbour 99151 is a waymark stone.
- The panel's "Missing: carved rocks, ruined city above" for 12742 is ranked by FEAT.277 S6 (the Missing-lines census, open).
