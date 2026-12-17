---
id: "FIX.951"
kind: "fix"
status: "done"
priority: "P2"
area: "houses/models"
renamed_from: []
owner: "unassigned"
landed: "cffb1a105154 2026-12-10"
asked_user: "2026-12-10 cffb1a105154 034adc4c7678dee2 the user decided 2026-12-10: \"Ok, ignore the pictures. Put the ticket to ask user acceptance\""
stage: "user"
stage_note: "Walk into a building whose model comes off (e.g. rooms 118096, 2431, 97154): are its inside walls and doorways right on every side and round its exits?"
---

# FIX.951 — A named house model's walls are not drawn from inside: in 118096 (Log Collection Area, Village_Timber) a ceiling stands over open land
## Goal and scope

Development pictures new-1205c (<storage>/verify/new-1205c, wide16bake 046365b4b, not judged by a verifier), judged by Cities on 2026-12-06 while checking FIX.922 and FIX.934; the Coordinator asked these be filed.

Seen: 118096:eyes:0 (inside the Log Collection Area, the Village_Timber model over 118095 and 118096) shows the model's
ceiling over open land, logs and trees on every side: no wall of the model and no room wall in its place. From outside (118095 and
118096 orbits) the model is ghosted, as it should be with the body inside. Whoever decides what is drawn of a named house model from
inside lets the walls go and draws nothing for them: either the model's walls stay (cut only toward the camera) or the rooms' own
sides are laid. Look up the owner first (tools/facts.py who house.model_stands, the lid and fade code in MapRoof).

Fact and owner: to look up first (tools/facts.py who); a new row if none

## Acceptance

- From inside any room under a named house model, its sides are closed (the model's walls or the room's own), its doors and
  windows where the map has them; a rule test on a made house, never a room list.
- 118096:eyes:0 and 118095's eyes show walls round the room.

## Validation

The rule test; quick_gate; pictures of the named views after the bake.

## Decisions and evidence

Pictures: <storage>/verify/new-1205c/sheets/FIX_922.png and FIX_934.png.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the owner of the fact and fix the cause
Blockers / unverified: the pictures predate nb1206a (bc898b161); recheck on a retake first

### Slice A 2026-12-06 (branch fix/model-inside-951): one owner decides whether a building keeps its model inside
MapBuildings.keeps_inside() (a house whose model is its inside, or a ruin with a chosen model) is the one answer for
MapRoof.take_off(), the room ceiling (turf_walled, window_roofs), the inside-only kit walls (MapWindow.inside_room())
and the room's sky (map_lighting); fact house.inside in docs/contracts/facts.json. Fixes 1020 and 2227 (ceiling under
a kept ruin). Left for slice B (bake, needs a coordinator bake): a way under a taken-off building model is held
"model" and side_small.model_unseen() skips ways, so nothing frames the doorway inside (118096 north, 19 sides).
Views: 1020:eyes:0, 2227:eyes:0, 113746:orbit:0:0.5:14, 118096:eyes:0.

### Slice B 2026-12-09 (branch fix/model-ways-951c): walls and doorways inside a taken-off building model, on the Python edge bake

The first slice B branch (fix/model-ways-951 @ 9a59c5c0e, 2026-12-06) never landed and no longer merged after the edge bake moved
to Python and the walls hunt ("one wall a side"); it is redone here on main, the same rule.

- One owner, `house.inside` (tools/found_gd/rooms/map_buildings.gd keeps_inside): the layout step writes each room's `keeps_inside`
  (bake/steps/layout_rooms.gd, schema 12); the edge step reads it (Layout.keeps_inside()): `models_inside` lists the rooms of a
  house the layout keeps (a ruin with its chosen model too, which the old per-room house_inside missed), and every face of a room
  whose model the client takes off is a built kit face (bake/edges/kit_face.py stated(), taken_off(), model_face()).
- The side stage (`side.inside_wall`, bake/side_kits.py inside_record): a side held "model" that no body in its room sees is laid
  as the room's kit wall only when the edge bake gave those faces their kit facts (kitted()); a way keeps its doorway; no guessed
  DERIVED_FACTS. record() refuses an edge with no kit facts; the outer face is made from either face (outer_face()).
- Edge table schema 2 (bake/edges SCHEMA): T0 (side_pieces.unproven_holds()) names a held unseen side only on a schema 2 table.
- face_walls(): a face whose side's pieces are shown inside only to other rooms keeps the model on its wall.
- Needs the bake. Views after it: 118096, 118095, 101674, 9211, 97154, 2431, 1020, 2227 (eyes:0), by a laptop shot order.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (cffb1a1051 2026-12-09 FIX.951 slice B on the Python edge bake: walls and doorways inside a t); not re-verified by picture.
