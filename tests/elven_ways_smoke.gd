# tier: fast
extends "res://tests/test_support.gd"
# FEAT.144 T8 (the user, Q3 of 2026-10-28: "in the cities probably on every [way], outside where there is an exit, secret or not"): the elven
# kit's open archway (`gate_open`) stands in an open way of an elven place, with the study's exceptions: none over water, none where the
# side's own words say it is open, none in a secret door's place (D4: a natural door, never a built frame). Made-up rooms in an elven
# region, each pair a room and one across its east side. Asked of the edge's baked look (the bake decides it, SideDraw stands it).
#
#   ./run.sh --headless --script tests/elven_ways_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const EAST: int = 2

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func pair(map: MapCatalogue, row: int, here: String, there: String, words: String = "Bare.", flags: Array = ["EXIT"], door_flags: Array = []) -> String:
	var id: String = str(200 + row * 2)
	var other: String = str(201 + row * 2)
	LayoutOrder.add_room(map, id, Vector3i(0, row * 4, 0), here, {}, {"area": "Havens", "description": words})
	LayoutOrder.add_room(map, other, Vector3i(1, row * 4, 0), there, {}, {"area": "Havens", "description": "Bare."})
	for ends: Array in [[id, "east", other], [other, "west", id]]:
		map.rooms[ends[0]]["exits"][ends[1]] = {"flags": flags, "door_flags": door_flags, "door_name": "", "outgoing": [ends[2]]}
	return id

## Whether the edge across side `side` of room `id` holds the elven open archway (the edge's `arch`, kind `elven_open`): the bake's own
## code decides it (EdgeWays.lay_looks(), DoorLook.elven_open()) and SideDraw stands it; the game draws no side of its own (FEAT.67), and a
## made-up map has no bake, so the decision is asked, not the built room.
func arch_in(map: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	var edge: EdgeWay = EdgeWays.owner_for(map, overlay).record(id, Grid.SIDES[side])
	return edge != null and str(edge.arch.get("kind", "")) == "elven_open"

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = RoomLook.adopt(LayoutOrder.empty_overlay())
	overlay.data["regions"]["havens"] = {"culture": "elven"}
	overlay.data["areas"]["Havens"] = {"region": "havens"}
	var street: String = pair(map, 0, "CITY", "INDOORS")
	var house: String = pair(map, 1, "INDOORS", "INDOORS")
	var river: String = pair(map, 2, "INDOORS", "WATER")
	var shallow: String = pair(map, 3, "SHALLOW", "INDOORS")
	var sea: String = pair(map, 4, "INDOORS", "INDOORS", "The east side is open to the sea, with no rail.")
	var secret: String = pair(map, 5, "INDOORS", "INDOORS", "Bare.", ["EXIT", "DOOR"], ["HIDDEN"])
	var other_side: String = pair(map, 6, "INDOORS", "INDOORS", "The north side is open to the sea.")
	var walled: String = pair(map, 7, "INDOORS", "INDOORS", "Bare.", [])
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	# Every room of the Havens is the Elves' by its region: the people step's record (bake/folk.py; made up here, O1), which the arch reads.
	var built: Dictionary = {}
	for id: Variant in map.rooms:
		built[str(id)] = ["elven", "region"]
	PlacePeople.use_record({"rooms": built})

	check(arch_in(map, overlay, street, EAST), "in an elven city a street's open way into a house has the open archway")
	check(arch_in(map, overlay, str(int(street) + 1), 0), "and the house draws it from its side too")
	check(arch_in(map, overlay, house, EAST), "two elven rooms with a plain open way: the open archway (MAPEDIT.15's contract)")
	check(arch_in(map, overlay, river, EAST) == false, "an open way to water: no archway")
	check(arch_in(map, overlay, str(int(river) + 1), 0) == false, "and none from the water's side")
	check(arch_in(map, overlay, shallow, EAST) == false, "none from shallows either")
	check(arch_in(map, overlay, sea, EAST) == false, "a side the words say is open to the sea, with no rail: no archway")
	check(arch_in(map, overlay, other_side, EAST), "words of another side's openness leave this side its archway")
	check(arch_in(map, overlay, secret, EAST) == false, "a secret door is no open way: no built archway (D4)")
	check(not arch_in(map, overlay, walled, EAST), "no exit, no archway")
	PlacePeople.reset()
	print("Elven ways smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
