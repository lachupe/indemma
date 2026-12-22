---
id: "FIX.1197"
kind: "fix"
status: "done"
priority: "P2"
area: "presentation/rooms"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The Prancing Pony's five inn rooms show one plank floor in the cutaway", "scenario": "A silent room of a building takes the floor its building states; a room whose own words name a floor keeps it"}
landed: "f4d2e4e3c240 2026-12-17"
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "fresh reviewer (not named)", "day": "2026-12-16", "sha": "4c097828b8", "verdict": "land", "check": ["test_readings_materials.py"], "source": "<storage>/reviews/claude/fix-1197-building-floors.md, Recheck 4c097828b8: VERDICT LAND", "landed": "f4d2e4e3c240 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# FIX.1197 — A building's rooms take the floor its words state when their own words name none
## Goal and scope

Request: the user, 2026-12-16, looking at the Pony pictures after FIX.1172: "Why is floor so different in different rooms of PPI?"
Cause: only the front room 117079 states its floor ("The walls and floor are all solid timber frames": planks). The foyer 117080,
the lounge 117610, the common room 117611 and the game room 117612 say nothing of their floor, so data/overlays/readings_materials.json
gives them no `floor`, bake/rooms/room_floors.py records none and the game draws the terrain's default paint. Walls already pass
through the building: tools/readings_materials.py plan() fills a silent walled room with the nearest stated walls of its building
(BUILDING_STEPS, same area, "as Prancing Pony Inn, 1 step away"). Floors have no such step.
Outcome: the same building walk fills a walled room's missing floor from the nearest stated built floor of its building (how
`building`, evidence naming the source room and steps), so the order is the room's own words, its building, the area, the terrain.
A room's own floor words always win. No hand floor list, no Pony special case.
Constraints: the user's rule "words > area > terrain" (FIX.444, room_floors.py); the building walk's limits as for walls (same named
area, not into caves, a place reading's own words win; FIX.653, FIX.738). A cave, a natural room or a street takes nothing from it.

Fact and owner: new row `room.floor_words` (which floor a room's words, or its building's, state) -> tools/readings_materials.py:plan;
bake/rooms/room_floors.py:decide stays the one decider of the drawn floor.

## Acceptance

- The Prancing Pony's front room, foyer, lounge, common room and game room (117079 117080 117610 117611 117612) draw planks;
  the stable 117613 is unchanged.
- A room whose own words state a floor keeps it even when a neighbour of its building states another.
- The census line for floors by building is reported; spot-check three other houses with one stated floor.

## Validation

tests/test_readings_materials.py (or the module's test): a made-up building of three walled rooms, one stating planks: the two
silent ones take planks with how `building`; a room stating flagstones keeps them; a room of another area and a cave take nothing.
Bake pictures of 117079 117080 117610 117611 117612 117613 in the package that lands it.

## Decisions and evidence

The user, 2026-12-16, verbatim: "About the floor. But this is one indoor place, where it should be obvious - the flooring in one house is most likely the same, same culture, same solution. Unless it states that somewhere the floor is suddenly different, use plain solution of an indoor timberhouse." Rule: after the room's own words, the work-room rock and the building's stated floor, a room still without a floor whose walls (its own or its building's) are timber takes planks (how `implied`, evidence naming the walls) on INDOORS, CITY and ROAD rooms that have walls; stone-walled buildings keep the default paving. The basis is `implied` because the overlay's closed list of bases has no new word for it.

Decided by mume-b3, 2026-12-16: only the building's structure passes through the walk (STRUCTURAL_FLOORS: planks, flagstones, tiles, marble, cobbles); carpet is a rug prop and rushes are strewn, coverings laid in one room, so they never pass to another. Flagstones taken from hewn-rock halls and passages (source words only "ground stone") are kept: flagstones is the paving the plate lays anyway, so the look barely moves.

Found by mume-b3 2026-12-16 from data/overlays/readings_materials.json rows (keys mume:11103264 floor planks stated; the others walls
timber "building", no floor) and data/world/room_floors.json (117079 planks only). Pictures: <storage>/topics/pony-1172/shots/r117610.png.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: see the branch head
Implemented: plan() in tools/readings_materials.py walks one building_walk() for walls and floors; the building floor is the last fallback: the dwarven work-room rock (FIX.738) is decided first, then a silent walled room of terrain INDOORS, CITY or ROAD (BUILDING_FLOOR_TERRAINS) takes the nearest stated STRUCTURAL_FLOORS floor of its building (how `building`); fact row `room.floor_words`; tests test_building_floor_fill, test_coverings_stay_in_their_room, test_a_work_room_keeps_its_rock_and_open_terrain_takes_nothing; overlay regenerated by the tool.
Validation: tests/test_readings_materials.py 22 tests OK. Fresh review of f4d2e4e3c2 was HOLD (smithy rock lost, UNDERWATER and open terrains took floors); fixed in the follow-up commit. Overlay against the HEAD tool's own regeneration: floor 621 rooms, all gained with how building (flagstones 361, planks 161, marble 47, tiles 35, cobbles 17; terrain INDOORS 472, CITY 98, ROAD 51), 20 new rooms, state 13, culture 6, floor_look 3. The 6 work-room rocks of the old overlay are all present; mume:1829749 and mume:13622541 take nothing. Pre-existing drift of the committed overlay against the HEAD tool, regenerated: walls 9, roof 5, family 3, tone 2, floor 9, state 4, culture 4, floor_look 1, +1 room. Pony 117080 117610 117611 117612 planks (building); 117613 unchanged.
Timber default: 135 rooms gain planks this way (INDOORS 108, CITY 27); no other field moved. The Pony's five rooms are planks; the stable 117613 (mume:7504729) has no walls in the overlay, so it takes nothing. tests/test_readings_materials.py 23 tests OK.
Next action: coordinator lands it; bake pictures of 117079 117080 117610 117611 117612 117613 in the package.
Blockers / unverified: none

## Independent review

Reviewer: a fresh reviewer, 2026-12-16. Judged SHA: 4c097828b8. It contains the landed commit f4d2e4e3c2. Verdict: LAND, after a HOLD at f4d2e4e3c2. Original: <storage>/reviews/claude/fix-1197-building-floors.md.

## Independent review 2026-12-16 · 4c097828b8 · fresh reviewer (not named)

- reviewer: fresh reviewer (not named)
- day: 2026-12-16
- sha: 4c097828b8
- verdict: land
- check: test_readings_materials.py
- source: <storage>/reviews/claude/fix-1197-building-floors.md, Recheck 4c097828b8: VERDICT LAND
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
