---
id: "FEAT.116"
kind: "feature"
status: "open"
priority: "P1"
area: "geometry/presentation"
legacy_id: "FEAT.116"
owner: "unassigned"
stage: "user"
branch: "fix/houses-a3@ca1566492"
stage_note: "verified by shots 2026-11-27: 11506: Tharbad's yard has a plain room-scale house shape, no small three-gabled cottage. 117656 and 117619: the narrow dark town house is gone (Fable: nothing u"
---

# FEAT.116 — Town houses at the right scale: drop the small cottages from cities; new house models sized for our rooms

## Request

The user, 2026-10-26, on the trial's picture page (Bree after): "Get rid of this and most or all cottages in the cities. They just
do not fit. They are small, break the scale. If we need houses, or more house models, we need extra models, sized and rendered
for us."

## Where cottages come from today (coordinator, first look)

- `src/runtime/rooms/town_kit.gd`: the kit's `cottage` (EA03_Village_OutBuilding_Shed_01a) and `cottage_long` (Shed_03b), and our Meshy
  `meshy_cozy_cottage` / `meshy_moss_cottage`; `VILLAGE` and `TOWN` lists both draw cottages (TOWN: house, cottage, tower, hall,
  meshy_cozy_cottage, meshy_timbered_house). `src/runtime/rooms/room_town.gd` places them; `src/runtime/rooms/map_props.gd` stands the Meshy ones.
- Hobbit cottages (`data/props/hobbit_holes.json`) are the Shire's and not in question here.

## To do

1. Cities (Bree, Fornost, the Grey Havens, Rivendell, Tharbad, ...): no cottage pieces; count what each town draws now and after.
   Villages: the user's word whether cottages stay there.
2. A list of the house models cities need, sized for our rooms and the town scale (storeys, footprint, roof per culture), with
   a rich description each for Meshy/Tripo (`data/things/`), for the user's yes on list and price after Meshy renews (~11-06).

## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Step 8 of the houses rollout (batch H, H3, 2026-11-26)

Where small houses still reached a city before this step (census on main 47c6e380a, data/world and the props layer):
- the frontage (tools/props_bake.py: a house, hut, barn or stable a room's words see beside it): 2 rooms of Bree, 6 pieces: Spice Shop 117656
  (2 Meshy cozy cottages, `house:timber_cozy@east`) and At the Woodworkers' Cabins 117619 (4 town-pack hovels, `hut:timber@north`). Every other
  city: none.
- a settlement's row on the land (bake/side_houses.py): 5 sides, all in the Shire (no city); in a city none.
- a building drawn where it stands (tools/house_waves.py): none by a city's street (the town rows stand by the Dunlending village at 14419 and the
  six-room elven village at 110560, which are no cities).
- the cities themselves (Bree, Fornost, Tharbad, Rivendell, the Grey Havens, Ost-in-Edhil, the Blue Mountains) are framed places whose houses are
  their own roofed rooms at room scale (pictures: Bree 117078/117656 wide, Tharbad 11506 wide): no cottage piece there.

The rule, one function: bake/town_houses.py `cities()` (a city is a settlement of at least 30 CITY rooms joined by exits, plus the rooms of its
area off those streets; 878 rooms in 7 cities) and `town_house(people)`; read by props_bake (frontage), side_houses (prepare(): no row in a
city) and house_waves (a building of a city is refused: no cottage model). In a city every frontage is the city's town house at the town's scale
(`town_<people>` looks in data/props/rules.json: Bree's row house urgent_town_house_bree_row at 9.5 high, one per side), or nothing where its people
have no town house yet; those gaps are rows of docs/model-requests.md (building:town-house-arnor-stone, -elven, -dwarven, -mannish; no credits).
Census after: Bree 117656 one town house (east), 117619 one town house (north); 0 cottage pieces in any city. Test: tests/test_town_houses.py.

Decided by the worker (Fable unavailable), 2026-11-26: the threshold (30 street rooms: Bree 74 and Ost-in-Edhil 37 are cities, the Dunlending
village 22 is not), the people of each city (CITY_PEOPLE), one town house per side whatever the words count ("four equal timber cabins" become one
town house), its height 9.5 (about the kit houses' ridge, 8.35, three storeys), and that villages keep their cottages until the user's word.

## Handoff / resume

Updated: 2026-11-26 (batch H worker, H3)
Commit: on fix/batch-h (see git log, FEAT.116 step 8)
Implemented: bake/town_houses.py and its readers (props frontage, side_houses rows, house_waves); rules.json `town_bree` looks; the props layer
rebuilt (2 rooms change); 4 model requests.
Validation: tests.test_town_houses, test_side_houses, test_house_waves, test_props_* (127), test_side_small, test_world_bake_found,
test_house_walls_baked, test_open_world_kits against a sides preview (all OK); frontage_smoke, hut_frontage_smoke, meshy_looks_smoke pass;
props_smoke fails on lamp of 113517 Excavated Tunnel (a cave lamp, not touched here). Pictures: storage/tmp/h3-final (117656, 117619 play and
wide; Tharbad 11506 play and wide), before: storage/tmp/h3-before.
Next action: the landing package's bake; the verifier looks at Bree 117656 and 117619.
Capture rooms: 117656 117619 11506
Blockers / unverified: the town house's front faces its room by a turn found by pictures (yaw -90 on the piece); villages' cottages wait for the
user's word.
Proposed TODO / changelog text: No small cottages in cities: a city's houses beside a room are its own town house at the town's scale.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Small houses are still in the cities. In Tharbad (11506) a small three-gabled half-timbered house sits in a green yard (play-north, overview), dwarfed by the town's hip-roof houses. In Bree, east of 117656, a small round cottage stands in a hedged yard (play-north top right). The new town house at 117656 and 117619 is a narrow dark shed, about a third of a cell, far below the scale of the neighbouring Bree houses. At 117619 it sits on the north rim over the hedge and water edge, its back or side to the room, with no door facing the yard.

Look at: 11506 play-north/overview: the small house model in the green yard (north-west). 117656 play-north: the round cottage in the hedge yard to the north-east, and the dark narrow house on the room's east side next to the town's houses. 117619 play-north/close: the house on the north rim, which way its front faces, and its size against a cell.

Pictures:
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/117656-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/117656-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/117656-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/117656-close.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/117619-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/117619-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/117619-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/117619-close.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/11506-play-north.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/11506-play-south.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/11506-overview.png
- <storage>/ticket-shots/2026-11-26-2004/FEAT.116/11506-close.png

## The user's decisions, 2026-11-27
- Villages: "Use newly generated models, or generate new models." Villages get town-house-scale models like the cities: first the models
  already generated (the inventory), else new ones through docs/current/model-process.md (request row, price shown).
- Elven village 110560 (Mannish Village_Timber / Timbered_House in place, against ADR 0126): "Replace, I guess." Replace them with elven
  house models (same source order: generated ones first, else a new request).

## 2026-11-27 (A3 houses worker, fix/houses-a3): the verifier fails of 11-26

- Tharbad 11506 (the small three-gabled house in a green yard): the entrance look `cottage` of space:the-entrance (front 11565 A Small Square), the edge stage's DoorLook.entrance_model(). A city's street (MapCatalogue.city_street(): CITY rooms joined by exits, CITY_MIN 30, bake/town_houses.cities()'s street rule) takes no cottage look now: the icon's own house shape at its footprint stands (tests/entrance_models_smoke.gd). One rule for every city's way-in, not a Tharbad hand fix.
- Bree 117656 and 117619 (the narrow dark town house): Town_House_Bree_Row has its door on its narrow gable; against a wall it is a doorless shed, door-to-room it runs half the room deep. Decided by Fable, 2026-11-27: (c) nothing stands at a city frontage until a broad-fronted town house made for it exists; rule for that model: eaves side along the wall, door on the long side facing the room, ridge 8.4, native size, at most 4 deep, 12-14 long. bake/town_houses.TOWN_HOUSES is empty, MODEL_GAPS bree = building:town-house-bree-frontage (docs/model-requests.md, needs the user's yes on a price); the props layer rebuilt: 2 rooms lose their town house (117656 east, 117619 north), nothing else changes.
- Bree's round cottage in the hedged yard north-east of 117656: space:tidy-hobbit-hole (117087 Tranquil Grassy Park), a hobbit's home outside the Shire whose name says so (Smial.is_home(): a small hobbit-hole model, deliberately smaller than the town round it). Kept: decided by the A3 worker (Opus), 2026-11-27: it is a hobbit's home its words name, not a cottage filler; the user may overturn.
- Villages (the user's decision of 2026-11-27) and the elven village 110560: not in this track; they wait for the model process (generated models first, else requests).
