---
id: "FIX.440"
kind: "fix"
status: "done"
priority: "P2"
area: "rooms/materials"
renamed_from: []
owner: "unassigned"
closed: "2026-11-11"
---

# FIX.440 — Dunland village 13228: stone walls and cobbles inside, should be timber, wattle and earth

## Goal and scope

The user, item 16: "Dunland village 13228: outside good (could have more huts and streets). Inside broken: Dunlending huts surrounded by stone walls on a cobblestone/stone road. Remove the stone walls; fix the code that picks them (village interiors take their culture's materials: Dunland = timber/wattle, earth paths)."

## Acceptance

- A village interior takes its culture's materials (readings_materials culture): Dunland's 13228 has timber/wattle sides and earth paths, no stone walls or cobbles.
- As a rule where one exists, not a per-room patch.

## Validation

The side's listing row (tools/side_drawer_census) before and after; an off-screen picture before and after; the smoke of the rule touched.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md); found without a ticket by the Fable review of 2026-11-11 (storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md, finding 4).
- 2026-11-11: scheduled as phase 1 of docs/current/plan-landscape-2026-11.md (bug fixes now, P2.2 block 2). Related: FIX.443 (door/material reading); a village interior takes its culture's kit (readings_materials `culture`).

- 2026-11-11: Fable's verdict (ACCEPT WITH CONDITION): TIMBER_CULTURES and Settlements.timber_village() are a stopgap owed to the bake,
  deleted when city floors and inner boundaries move to the bake (FIX.450); no other culture is added to the client list.
- 2026-11-11: room_materials_smoke's wall-face checks (wooden, rough, earth, tinted pieces on a made-up map) deleted: since the sides block
  (1be8ba376) a map below EdgeWays.BAKED_MIN_ROOMS draws no walls by design; they were red on main since then.

## Handoff / resume

Updated: 2026-11-11
Commit: fix/440-dunland-materials
Implemented: a rule, not a patch. MaterialRule.TIMBER_CULTURES (["dunlending"]): street_floor() lays earth for a CITY room of such a people where its words and area say nothing; MapPresentation.timber_village() makes local_boundary() draw a terrain-derived "stone" side as "fence" for such a room, or one in a settlement space whose people (Settlements.settlement_culture()) are such. A hand's `boundaries`, a stated town edge and a room's own floor words still win. Rule test in tests/room_materials_smoke.gd check_streets (any culture in TIMBER_CULTURES).
Validation: off-screen 13228 before/after in storage/verify-shots-1111/fix440/{before,after}: before, cobbled paving and a black stone wall with arch on the east side; after, packed earth and no stone wall (the dark gate leaf stays: door look is FIX.443's). The first landing's bake check failed (40 faces with no row, frame_left 25): a fence closure on a CITY/INDOORS plate had no course and no kit wall. Fixed as two rules: only a room under the open sky fences (a hut indoors keeps its stone kit walls), and side_compose.plate_course() lays a fence or hedge closure between CITY/BUILDING plates as that course, open to the sky (a stone closure stays the kit front; tests/test_side_compose.py). Preview bake edges,sides: test_side_rows 0 missing, listing frame_left 0 (held frame_left 4, as main), side tests and room_materials_smoke pass.
Next action: none. Not done: the dark plank leaf in the east gate (FIX.443); the bake's own cause below.
Blockers / unverified: none

## Cause (game terms)

13228 (mume:15742969, Entrance to a Village) is one of 11 rooms of space:dunlending-hut (shown as a portal, world cells 338..341 x -187..-185). The readings name it Dunlending, but two decisions ignored culture: (1) MaterialRule.street_floor() paved every CITY room unless its own words or its AREA said otherwise (Eregion states no `streets`), so the yard was flagstones; (2) MapPresentation.local_boundary() gave every CITY/INDOORS side the terrain's "stone"; across it the hut 13236 (mume:3715097) has no culture reading, so even the room's own culture would not have won, hence the village's people (settlement_culture) are the fallback. The side is drawn by the city drawer (header `city`, bake/side_city.py own_keys(): east side v:340:-185:0 = entrance/gate rule), which only draws what boundary() says, so no bake file needs changing.

## Count (other non-stone cultures)

Per-village counts need the layout; from readings_materials.json (rooms naming each culture): hobbit 291, orcish 417, silvan 173, trollish 168 (dunlending 112). Not measured per village interior. Examples to look at: hobbit rooms fp:10cba8ebb5c3, fp:15150f8c62e8; orcish fp:5b5013c242d0; silvan fp:6ebc5b1bc12d (all with timber roofs). The Shire and Bree already set `streets`/`town_edge` by area. Adding a culture to TIMBER_CULTURES extends the rule; hobbit/silvan/orcish were left out until someone checks each.
