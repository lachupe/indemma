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
1. One owner, in Python: `bake/folk.py` build_people() / write_people(), run at the start of the bake's read stage right after
   bake/sites.py (whose site it reads, never re-decides), writes `data/world/people.json`: one people per room, by overlay key and by
   this map's id. Every reader asks `folk.people_of()` / `people_of_id()` (Python) or, on the game side, the same file.
2. The chain, first word wins: the hand's culture for the room > the room's own reading (readings_materials, readings) > its place's
   site as the hand set it, then as the reading set it (the smallest place first where places nest) > place_culture's spread > the
   site's rule pass > the room's area's people, else its region's > "". Only a built site (a house, a hall, a town, a fort, a mine...)
   speaks for its rooms: a camp's, a cave's, a barrow's or a lair's culture names who is there now, not who built the rooms (Weathertop).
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
- Slice 1 (this branch): the owner, the Python readers (building fronts, the props' huts and houses, the house waves). Left as known
  copies with their tickets: bake/side_houses.py PEOPLE_OF_AREA (Cities), tools/readings_materials.py CULTURE_OF (the reading's own
  vocabulary, an input). bake/mouth_frames.py keeps reading the site's culture for a way's look on purpose (a natural den in dwarven
  hills is no dwarven gate).
- Slice 2: the game's readers (MapOverlay's resolved culture, WallKitRule and ComplexRule, WaySides' door folk) read people.json, with
  the four-room drawn check (Shire, Dunland, Fornost, an elven haven) and views before it lands.
- Stages before the read stage (the found layer, the edge bake) read the last bake's people.json; they never decide.
