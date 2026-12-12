---
id: "FIX.689"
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

# FIX.689 — Miniature buildings beside house fronts stand on a pale green 'built' city-ground plate (14379, 98914)
## Goal and scope

Seen in the laptop's verdict of package s1128g's 12 house pads (main 87ffdbec9; pictures storage/ticket-shots/s1128g-hand/,
table rooms.json): at 14379 and 98914, next to the house, a second small building stands on a pale green square plate. It is not
a second drawer of the same house (checked by the house-faults detector on fix/house-pads-front-room): it is a different building
drawn as a miniature on a square plate of kind `built`, painted as city ground:
- near 14379: Village_Timber at rooms 78443-79965;
- near 98914: Barn at 98919.
That plate is FIX.668's look for miniatures, which ADR 0146 rules out for houses (a house is a model outside on a flat pad, its
ground the land's own).

Scope: find every miniature building drawn on a `built` plate on open land, map-wide (a detector, AGENTS.md principle 1), and
draw its ground as the land around it (flat pad with eased edges, ADR 0146) or the plate the culture's words name, not city
ground. Read FIX.668 first: it is open and its acceptance broke on 2026-11-28; this may be the same class.

## Acceptance

- No miniature on open land stands on a city-ground plate unless its words name paving.
- 14379 and 98914 show the building on the land's own ground.

## Validation

Detector count before and after (dry, on the baked world); quick_gate; one package bake; pictures of 14379 and 98914.

## Decisions and evidence

- ADR 0146 (houses on flat pads); FIX.668 (the plate). Found 2026-11-28 by the house-pads worker (Orga reshape session).

## Handoff / resume

Updated: 2026-11-28
Commit: this record
Implemented: nothing (ticket)
Validation: none
Next action: the coordinator places it (cellar-gaps worker or block B6)
Blockers / unverified: whether FIX.668 and this are one class

### Slice 2026-12-03 (lane 5B, fix/lane5b-minis): same class as FIX.703, fixed there

Answer to "whether FIX.668 and this are one class": yes. 98919 (Barn) and 78443/79965 (Village_Timber) carry hand models (edges.json.gz
`models`) and are miniature rooms; MapLayout.house_floor() excluded realised rooms, so their floor was a built plate painted in the
room's own terrain (city ground). One rule now: see FIX.703's slice (house_floor() for every world-frame room under a building model;
house_pads.lay() keeps the miniature's terrace; facts row room.house_floor; tests local_spaces_synthetic_smoke check_house_floor,
smial_roofs_smoke building_checks, test_house_pads Miniature). The map-wide detector asked for is the smial_roofs_smoke check (rooms
under a model with a built plate: must be none). NEEDS BAKE (surface paint). Pictures of 14379 and 98914 after the bake.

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

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: near 14379 a small building still stands on a hard-edged square plate distinct from the land, north of the fence (14379-play-north, upper middle, about x520-610 y205-260)

Look at: 14379 north beyond the fence, daylight, play-north

Pictures:
- <storage>/ticket-shots/shots1207-v1/FIX.689/14379-play-north.png
- <storage>/ticket-shots/shots1207-v1/FIX.689/14379-play-south.png
- <storage>/ticket-shots/shots1207-v1/FIX.689/14379-overview.png
- <storage>/ticket-shots/shots1207-v1/FIX.689/14379-close.png
- <storage>/ticket-shots/shots1207-v1/FIX.689/98914-play-north.png
- <storage>/ticket-shots/shots1207-v1/FIX.689/98914-play-south.png
- <storage>/ticket-shots/shots1207-v1/FIX.689/98914-overview.png
- <storage>/ticket-shots/shots1207-v1/FIX.689/98914-close.png

## Retake 2026-12-07

Missing view: the same views in daylight (hour 12.5). The 2026-12-07 pictures were taken at night or dusk (FIX.978), so the verifier judged form only; a fail on form alone is held as a retake until the daylight pictures exist.

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: near 14379 a miniature building still stands on a hard-edged square plate. The plate is now dark slate, not pale green, and is still not the land's own ground. It is north of the fence and the thatched hut in 14379-play-north (about x590-690 y208-260) and in 14379-play-south (bottom middle, x560-725 y670-800), and shows as the dark square in 14379-overview. The barn at 98914 stands on the land (98914-play-north, x830-890 y155-240). This is the same complaint as the 2026-12-07 fail. Daylight.

Look at: 14379 north beyond the fence, daylight, play-north

Pictures:
- <storage>/verify/shots-1207-arch/FIX.689/14379-play-north.png
- <storage>/verify/shots-1207-arch/FIX.689/14379-play-south.png
- <storage>/verify/shots-1207-arch/FIX.689/14379-overview.png
- <storage>/verify/shots-1207-arch/FIX.689/14379-close.png
- <storage>/verify/shots-1207-arch/FIX.689/98914-play-north.png
- <storage>/verify/shots-1207-arch/FIX.689/98914-play-south.png
- <storage>/verify/shots-1207-arch/FIX.689/98914-overview.png
- <storage>/verify/shots-1207-arch/FIX.689/98914-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (15cf000358 2026-12-04 Tickets: review round slices for FIX.703, FIX.689, FIX.366; task views); not re-verified by picture.
