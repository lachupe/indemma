---
id: "FIX.1197"
kind: "fix"
status: "open"
priority: "P2"
area: "presentation/rooms"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The Prancing Pony's five inn rooms show one plank floor in the cutaway", "scenario": "A silent room of a building takes the floor its building states; a room whose own words name a floor keeps it"}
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

Found by mume-b3 2026-12-16 from data/overlays/readings_materials.json rows (keys mume:11103264 floor planks stated; the others walls
timber "building", no floor) and data/world/room_floors.json (117079 planks only). Pictures: <storage>/topics/pony-1172/shots/r117610.png.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: extend the building walk in tools/readings_materials.py plan() to floors, regenerate the overlay, test, gate, hand over.
Blockers / unverified: none
