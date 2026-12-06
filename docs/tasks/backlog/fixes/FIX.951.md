---
id: "FIX.951"
kind: "fix"
status: "open"
priority: "P2"
area: "houses/models"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/model-ways-951"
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

### Slice B 2026-12-06 (branch fix/model-ways-951, WIP: not for landing)
A way of a built room under a building model the client takes off was held "model" (side_small.model_unseen() exempted
every way), so inside nothing framed the doorway, and T0 (side_pieces.unproven_holds()) skipped it. Done on the branch:
model_unseen() no longer exempts ways (T0 now counts them); side_kits.inside_record(world, e, rec) is the one owner of
what such a side shows inside (fact side.inside_wall): a way's record is the kit wall with the edge bake's doorway
(KitFace.doorway()), re-looked as a kit way; side_pieces.verify() reads T7/T8 on the laid way record; face_walls() gives
the face whose room does not see the inside-only pieces "model:". Rule tests: tests/test_side_holds.py,
tests/test_leaf_seat.py TakenOffModel. Left (why WIP): 5 of the 7 ways have no kit facts and no doorway from the edge
bake (101674 N, 2427|2431, 9082|9211, 9083|9211, 21052|97154; 118096 N and 18534 N have one). Python may not make a
doorway up (fact wall.wears forbids writing `["doorway"] =` after the edge bake), so the edge bake must own it: the faces
of a room under a taken-off building model are kit faces (DERIVED_FACTS moves from inside_record() into KitFace.of()),
and KitFace.annotate() gives their ways a doorway. Until then this branch stops the bake on those 5 (inside_record()
needs the edge's doorway). The closed model-room sides the census finds open (tools/side_closers_census.py on main: 31
sides) are another class: own_off_line, the room's kit pieces laid at another floor than the room is drawn at (storeys,
cellars 6169/9175, towers 17767-17769, 14410), plus 18761 south (held stretch) and 18548 east (partly).
### Slice A 2026-12-06 (branch fix/model-inside-951): one owner decides whether a building keeps its model inside
MapBuildings.keeps_inside() (a house whose model is its inside, or a ruin with a chosen model) is the one answer for
MapRoof.take_off(), the room ceiling (turf_walled, window_roofs), the inside-only kit walls (MapWindow.inside_room())
and the room's sky (map_lighting); fact house.inside in docs/contracts/facts.json. Fixes 1020 and 2227 (ceiling under
a kept ruin). Left for slice B (bake, needs a coordinator bake): a way under a taken-off building model is held
"model" and side_small.model_unseen() skips ways, so nothing frames the doorway inside (118096 north, 19 sides).
Views: 1020:eyes:0, 2227:eyes:0, 113746:orbit:0:0.5:14, 118096:eyes:0.

### Slice B2 2026-12-06 (branch fix/model-ways-951): the edge bake owns the faces of a taken-off building's rooms
Merged slice A (origin/fix/model-inside-951). KitFace.of() makes every face of a room under a building model the client
takes off (KitFace.model_taken_off(): DoorLook.room_house()'s model and not MapBuildings.keeps_inside(), the one answer)
a built kit face of the room's own kit (room_kit(), "worked"), so KitFace.annotate() gives its ways the edge's doorway
(the 5 ways with none: 101674 N, 2427|2431, 9082|9211, 9083|9211, 21052|97154). Such a face wins over the den rule
(FoundFamily.natural, ADR 0144) and an eased way: inside the taken-off model the room needs its walls. The shared index is
MapBuildings.of() on MapLayout.buildings. EdgeTable.inside_models() reads keeps_inside() per house: a ruin with a chosen
model is kept for the bake too (no inside walls where the client keeps the model). side_kits: DERIVED_FACTS deleted;
inside_record() reads the edge's facts; record() makes a face with no facts (the yard across) the other's outer face.
Fact house.inside: the edge step reads it; forbid Settlements.house_inside( outside map_buildings.gd. Tests:
buildings_smoke taken_off_checks, test_side_holds, test_leaf_seat TakenOffModel. The yard face "model:" (slice B) touches
~200 kit ways under building models: kept, the model frames the door outside. After the bake look at 118096:eyes:0,
118095:eyes:0, 101674:eyes:0, 9211:eyes:0, 2431:eyes:0, 1020:eyes:0, 2227:eyes:0 and run tools/model_door_check.gd.
Open: inside a hollow tree (9211) or a fallen trunk (97154) the walls are the room's built_of() kit, no longer B5's timber.

### Decisions on slice B2 (2026-12-06, the Sound/Cities session, Fable leading design while the user is away)
- Den and eased-way rules give way inside a taken-off model: the room needs its walls there.
- Inside walls of a taken-off natural model (a hollow tree 9211, a fallen trunk 97154) are the room's own kit by
  KitFace.room_kit() (the one chooser, reading the room's materials); no special timber rule. Look at 9211 and 97154 after the bake.
- The 31 open model-room sides on another floor are FIX.957.
