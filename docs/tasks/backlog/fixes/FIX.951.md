---
id: "FIX.951"
kind: "fix"
status: "open"
priority: "P2"
area: "houses/models"
renamed_from: []
owner: "unassigned"
---

# FIX.951 — A named house model's walls are not drawn from inside: in 118096 (Log Collection Area, Village_Timber) a ceiling stands over open land
## Goal and scope

Development pictures new-1205c (<storage>/verify/new-1205c, wide16bake 046365b4b, not judged by a verifier), judged by Cities on 2026-12-06 while checking FIX.922 and FIX.934; the Coordinator asked these be filed.

Seen: 118096:eyes:0 (inside the Log Collection Area, the Village_Timber model over 118095 and 118096) shows the model's
ceiling over open land, logs and trees on every side: no wall of the model and no room wall in its place. From outside (118095 and
118096 orbits) the model is ghosted, as it should be with the body inside. Whoever decides what is drawn of a named house model from
inside lets the walls go and draws nothing for them: either the model's walls stay (cut only toward the camera) or the rooms' own
sides are laid. Look up the owner first (tools/facts.py who house.model_stands, the lid and fade code in MapRoof).

Fact and owner: to look up first (tools/facts.py who); a new row if none" adds the row>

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
