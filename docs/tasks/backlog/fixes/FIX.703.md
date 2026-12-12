---
id: "FIX.703"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "15cf0003580f 2026-12-04"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.703 — Houses: miniature houses near 118170 (Staddle, Combe, Village Trail) stand on pale-green square turf aprons - FIX.668's no-plate rule covers world-land houses only
## Goal and scope

Houses near 118170 (and 118088) stand on pale-green SQUARE pads, the look FIX.668 removed ("house socket = land levelled to
the model footprint, keeping the area surface; no green square plate"). Seen in the laptop's s1129g pictures on main
f5d0a4581: arch `storage/tmp/shots-s1129g/118170-play.png` and `118088-play.png` (L-JOB shots-1129-bree, 2026-11-29 10:45).

They are not surface.json `house_pads` (none near here). The houses are miniature rooms (plate kind "built") carrying hand
models (edges.json.gz `models`, from the overlay's `house_model`):
- Staddle: 118112 Barn, 118122 and 118123 Cosy_Hut, 118126 Village_Timber;
- Village Trail: 118164 Small_Cabin, 118155 Small_Shed (117867 Pipeweed Barn has no `models` entry);
- Fields of Combe: 118156 and 118157 Timbered_House, 118139 and 118154 Small_Shed;
- 118007 Lumberjack's Hut, a single-room terrace.

Likely source: the turf apron in src/runtime/rooms/map_roof.gd (~404-408) is drawn unless `on_house_floor()`, and
`MapLayout.house_floor()` (src/shared/map/map_layout.gd ~717-719) is false for realised (miniature) rooms. The apron is
`Smial.apron_mesh()` (src/runtime/rooms/smial.gd ~273): the room area plus 2.6, in `TURF` #666b5a (smial.gd ~57). So
FIX.668 covers world-land houses only. Matches the 2026-11-28 acceptance note on 9904: "May be because its a miniature it is
still broken". Owned paths: map_roof.gd apron, map_layout.gd house_floor().

## Acceptance

- One rule for every house model, world-land or miniature: no square apron/plate under it; the ground under a house keeps
  its area surface (FIX.668's rule), and a test forbids an apron under any room that carries a house model.
- 118170's and 118088's neighbourhoods (and 9904) show the houses on their own ground in pictures.

## Validation

Unit/contract test over the layout: rooms with a house model get no turf apron. Pictures of 118170, 118088, 9904 play view
after the landing.

## Decisions and evidence

Laptop, 2026-11-29 (L-JOB tickets-1129 from mume-19), from the pulled world pack and the two pictures. Not verified: which
pad in the pictures belongs to which room, and whether the miniature terrace plates (surface `terraces`, levels 5.57, 9.25,
5.15) add to the look. Related: FIX.668.

## Handoff / resume

Updated: 2026-11-29 CET
Commit: none (ticket only)
Implemented: nothing
Validation: data read and pictures
Next action: confirm the apron is the square (a capture with the apron off), then one rule for house_floor()
Blockers / unverified: see above

### Slice 2026-12-03 (lane 5B, fix/lane5b-minis): one rule for house_floor(), with FIX.689

Cause: the apron half was fixed 2026-11-30 (MapRoof.build_turf_model(): dug holes only). The square that stayed is the built plate:
MapLayout.house_floor() was false for a realised (miniature) room, so GroundHeight.built_floor() kept it a built floor (its own square
plate, the land not drawing it), the bake never got it in settle `house_floors`, and surface_io painted its terrace in the room's own
terrain (INDOORS/CITY ground), not the land's. FIX.668's rule covered the world's land only.
Fix (one owner, MapLayout.house_floor(), facts row room.house_floor): every room of the world's frame a hand stands a building model
over is a house floor, on the world's land or in a miniature. So: no built plate (GroundHeight.built_floor() false), the land holds it
(GroundHeight.land_holds()), the bake receives it (bake_facts.gd house_floors) and paints it the land's terrain (surface_io,
house_pads.land_terrain()). bake/house_pads.py lay() keeps a miniature's `built` terrace plate (already the land laid flat under the
whole miniature; a model-sized socket would cut it), row `why` "a miniature's terrace: flat already".
Tests: tests/local_spaces_synthetic_smoke.gd check_house_floor() (rule on the made-up map: a miniature's and a world room's house
model are house floors, no built plate; a tower's frame is not); tests/smial_roofs_smoke.gd building_checks() (map tier: no room
under a hand's building model in the world's frame lays a built plate; no TurfApron); tests/test_house_pads.py Miniature.
NEEDS BAKE for the paint (surface stage: the terrace's terrain becomes the land's); the client's plate goes with the code.
Next look after the bake: 118170, 118088, 9904, 14379, 98914 play view.

### Slice 2026-12-03b (lane 5B, after Fable's review; merged with fix/chooser-types)

- house_floor() holds only for a room on its ground (MapLayout.on_its_ground(), facts row room.on_ground): storey 0 of the world's frame,
  and a miniature's room only when the miniature stands on the land and the room is neither lifted off it nor dug under it
  (GroundHeight.lifted_off_land()). Lofts and cellars under a model keep their own floor and are not handed to the bake.
- A building's lid base stands on its rooms on the ground (LidPlacement.base_rooms(), walls_floor()): a model house with a loft no
  longer takes the loft's floor (the review: 96168-96171, 9757-9759 +2.3, 6561-6563 +4.6, 17767-17770 to +20.4).
- keep_clear_of_buildings() reads GroundHeight.building() (built floor or house floor): a miniature's model house keeps a neighbour's
  big props off it again.
- chooser-types widens house_floors to houses drawn in place (IN_PLACE); the rule above covers them alike.
- Tests: local_spaces_synthetic_smoke check_house_floor() (loft and cellar are no house floor; base_rooms() keeps the room on the
  ground; building()); smial_roofs_smoke now checks what is drawn: land_holds() under each house floor and the lid base against the
  ground rooms' floor (prints how many bases the old highest-room rule would have raised).

## Work 2026-11-30 (Cities Icons session, branch fix/bree-pads-terraces-1130)

One rule (MapRoof.build_turf_model()): a turf apron is a hole's only (`dug_in`, Settlements.is_smial()); a building model, on world
land or in a miniature, stands on its own ground with none. tests/smial_roofs_smoke.gd: every non-hole building model is checked
for no TurfApron (`building_checks()`). To check live after the landing: 118170, 118088, 9904 play view.

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: north-east of 118170 a group of miniature houses still stands on a large square plate with hard straight edges, a different shade from the land around it (118170-play-north, about x740-960 y245-370); the houses further south stand on the land

Look at: 118170 north-east, daylight, play-north and an overview of Staddle/Combe/Village Trail

Pictures:
- <storage>/ticket-shots/shots1207-v1/FIX.703/118170-play-north.png
- <storage>/ticket-shots/shots1207-v1/FIX.703/118170-play-south.png
- <storage>/ticket-shots/shots1207-v1/FIX.703/118170-overview.png
- <storage>/ticket-shots/shots1207-v1/FIX.703/118170-close.png

## Retake 2026-12-07

Missing view: the same views in daylight (hour 12.5). The 2026-12-07 pictures were taken at night or dusk (FIX.978), so the verifier judged form only; a fail on form alone is held as a retake until the daylight pictures exist.

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: north-east of 118170 the miniature houses (Staddle/Combe group) still stand on a large grey-green square plate with hard straight edges, with dark slate squares under some houses (118170-play-north x745-940 y245-370; 118170-close top right). South-west, the houses in 118170-play-south (bottom left, x150-470 y690-800) stand on flat grey square plates. This is the same complaint as the 2026-12-07 fail. Daylight.

Look at: 118170 north-east, daylight, play-north and an overview of Staddle/Combe/Village Trail

Pictures:
- <storage>/verify/shots-1207-arch/FIX.703/118170-play-north.png
- <storage>/verify/shots-1207-arch/FIX.703/118170-play-south.png
- <storage>/verify/shots-1207-arch/FIX.703/118170-overview.png
- <storage>/verify/shots-1207-arch/FIX.703/118170-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (15cf000358 2026-12-04 Tickets: review round slices for FIX.703, FIX.689, FIX.366; task views); not re-verified by picture.
