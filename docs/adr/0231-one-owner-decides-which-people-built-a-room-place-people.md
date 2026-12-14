# 0231 — One owner decides which people built a room (place.people)
Status: accepted
Date: 2026-12-03   Decided by: the Coordinator for the user (overnight; Fable's night plan O1), the chain and the words
Tags: houses, culture, bake, models, facts   Tickets: FIX.797 (O1)

## The user's words
> Improve exits handling and hand edits and objects assignments

(The night ask, 2026-12-02/03. Fable's night plan O1: "Which people built this" has no owner and about ten deciders; every model, kit and
door size follows it.)

## Context
The house on a side, the house at a way in, the hut beside a room, the wall kit and the door's size each read their own culture table
(building_fronts.CULTURE_OF, props_bake.REGION_CULTURE and BUILDER_CULTURE, side_houses.PEOPLE_OF_AREA, house_waves.people_of(), the
game's WallKitRule and ComplexRule), so one room could take a different people for each. Most of what the bake knows of a place's people
comes from the site readings (sites.json), which the found layer runs too early to see (dry run: 89 of 193 fronts, about 5,000 site rooms).

## Decision
1. One owner, in Python: `bake/folk.py` build_people() / write_people(), run as the release's own step "people" (`python3 -m bake.folk write`) BEFORE any Godot
   step and the edge bake (bake/recipe.py inputs(), after the reading facts; amended 2026-12-03, Fable's order: "the owner runs before
   the edge bake from stage 0-2 inputs only; if a site level needs edges, people must not depend on it"). It reads the map, the hand's
   layers, the room and site readings, the spread and regions.json, never the edge table, sites.json or a gathering of spaces, and
   writes `people.json` (one people per room, by overlay key and by this map's id, with the sha of every input). The world bake holds it
   (--people) and ships it as `data/world/people.json`. Every reader asks `folk.people_of()` / `people_of_id()` (Python) or, on the
   game side, the same file; a reader refuses a missing record or one whose inputs moved (folk.PeopleStale), never reads "no people".
2. The chain, first word wins: the hand's culture for the room > the room's own reading (readings_materials, readings) > its place's
   site as the hand set it (instances_hand.json, over the space's own rooms as the found layer and layout_hand list them), then as the
   site reading set it (readings_instances.json, a row taken as bake/sites.py takes it, over its own built sites' room lists; the
   smallest place first where places nest) > place_culture's spread > the room's area's people, else its region's > "". The site
   rule's level (bake/sites.py's rule pass, which gathers its spaces from the edge table) is dropped (amended 2026-12-03). Only a built
   site (a house, a hall, a town, a fort, a mine...) speaks for its rooms: a camp's, a cave's, a barrow's or a lair's culture names who
   is there now, not who built the rooms (Weathertop). A hand culture line the step cannot seat is listed (`unseated`), never dropped.
   "natural" ends the chain at "": a lair has no builders. ADR 0126 stays one line of it, both ways: a room of the Shire is the hobbits' (the user, 2026-11-01: never a Man's cottage in the Shire's fields) and a hobbit's room outside the Shire is Men's
   unless the hand says so.
3. The people word is a row of `data/folk_sizes.json` and stays distinct: silvan, rohan, beorning, ent are rows of their own, for the
   looks they will get; a row with no sizes states `size_as` (silvan elven, rohan and beorning mannish, ent troll), which door and storey
   sizes read. Synonyms (numenorean, dunadan, dunlending, orcish) are the file's `words`.
4. No other code keeps a culture table: tests/test_fact_owners.py forbids REGION_CULTURE, PEOPLE_OF_AREA, BUILDER_CULTURE and a
   `CULTURE_OF =` in bake/ and tools/ (the facts row `place.people`).

## Why
One answer per room, decided where its inputs are, so the house, the hut, the kit and the door of one room agree.

## Consequences
- Slice 1 (this branch): the owner as the people step, the Python readers (building fronts, the props' huts and houses, the house waves). Left as known
  copies with their tickets: bake/side_houses.py PEOPLE_OF_AREA (Cities), tools/readings_materials.py CULTURE_OF (the reading's own
  vocabulary, an input). bake/mouth_frames.py keeps reading the site's culture for a way's look on purpose (a natural den in dwarven
  hills is no dwarven gate).
- Slice 2 (amended 2026-12-03, the Coordinator's decisions): the game and the Godot bake steps read the record through one reader,
  PlacePeople (tools/found_gd/rooms/place_people.gd: data/world/people.json, or `--people=FILE` on the bake facts, edge and ways steps; loud
  where the file is missing), with one map from the people rows to the kits' culture words (PlacePeople.KIT_CULTURES). MapOverlay.resolve()
  lays it as the room's `culture` and nothing else decides it: MapOverlay.place_culture/area_culture and WallKitRule.culture_of are deleted
  (forbidden in facts.json place.people), and every builder reader follows (the wall kit and the cut kit, KitFace's indoor wall, the
  edge bake's door arch, the Dunlending huts and timber villages, the elven roofs and parapets, the legend's house, WaySides' door folk).
  A complex's culture (ComplexRule.culture_of, regions.json `areas`) stays an area fact: it lays the complex's stone, never a room's people
  or kit; whether anyone is READ as a room's builder (the verdict's "no builder read") is PlacePeople.read_culture(): the record's people
  where a word of the room or its site named them, none where only its area, region or the Shire rule did (the record's `by`). The six
  tree houses whose site reading says "natural" got culture lines in readings.json quoting their words: "unknown" where the words name
  no people (the chain falls through; no "natural does not end the chain" rule), elven for A Cozy Loft by its Elven steward. The drawn
  check is tests/place_people_drawn_smoke.gd (four rooms from four levels: the baked faces wear what the record gives).
- The people step runs before the edge bake, so the edge bake reads this bake's people (slice 2). A room of
  the Shire no word names is the hobbits' (the chain's last level for the Shire; 2026-12-03, the 8 Shire rooms the dropped site rule left
  with none: regions.json states no culture for the Shire, and changing it would stale the readings that hash it).
- A weak reading in a complex wears its own people's kit (the Coordinator, 2026-12-03): a room of a complex whose people the record
  names otherwise than the complex's area (a weaker reading of another people, ComplexRule's FIX.537 case) keeps the complex's stone and
  masonry, but its KIT is its own people's, since nothing decides a room's kit from the area. This supersedes FIX.537's "one dressing per
  complex" (ADR 0104, ADR 0218) for rooms whose people differ; rooms of the complex's own people keep the one dressing. No ticket: on
  the 2026-12-03 map no walled Blue Mountains room's people differ from its complex's.
- Slice 3 (2026-12-03, the Coordinator's answer): MaterialRule.masonry_of (a culture's masonry), wall_tint (the elves' pale stone) and
  street_floor (the Dunlendings' earth streets), and Settlements' orc-camp count, take PlacePeople.read_culture() (the record's people
  where a word of the room or its site named them, as ComplexRule's builder read) instead of the merged layers' `materials.culture`
  (the readings' and the spread's); where the chain names a site's people over the spread's, the room's masonry and tint now follow the
  site (about 365 rooms' masonry, 98 tints, 50 orc-camp counts and 2 Dunland streets change on the 2026-12-03 map); facts.json place.people forbids a `.get("culture"` read in GDScript outside the files that read no room's
  people, and a Python read of `materials`' culture outside bake/folk.py (known, to move next: bake/road_surfaces.py street_surface,
  tools/readings_places.py materials_masonry).
