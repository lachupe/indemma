# tier: fast
extends "res://tests/test_support.gd"
# FEAT.144 T3: a doorway, gateway, archway or wicket the words put on a side stands there indoors and under rock too, as in the open
# (one path: MapPresentation.named_wall()). Rules on made-up rooms, no map: each pair is a room and one across its east side.
#
#   ./run.sh --headless --script tests/named_openings_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const EAST: int = 2

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func pair(map: MapCatalogue, row: int, terrain: String, here: String, words: String, door: bool = false, there: String = "Another Room") -> String:
	var id: String = str(100 + row * 2)
	var other: String = str(101 + row * 2)
	LayoutOrder.add_room(map, id, Vector3i(0, row * 4, 0), terrain, {}, {"description": words}, here)
	LayoutOrder.add_room(map, other, Vector3i(1, row * 4, 0), terrain, {}, {"description": "Bare."}, there)
	for ends: Array in [[id, "east", other], [other, "west", id]]:
		map.rooms[ends[0]]["exits"][ends[1]] = {"flags": ["EXIT", "DOOR"] if door else ["EXIT"], "door_flags": [],
			"door_name": "door" if door else "", "outgoing": [ends[2]]}
	return id

func shown(map: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	bake_made_up(map, overlay)
	return MapPresentation.boundary(map, overlay, id, EAST)

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var hall: String = pair(map, 0, "INDOORS", "Great Hall", "A doorway breaks the murals of the eastern wall.", false, "Great Hall")
	var cave: String = pair(map, 1, "CAVERN", "Moist Cave", "East is a broken doorway to another cavern.")
	var gate: String = pair(map, 2, "INDOORS", "Great Hall", "A rusty iron gate occupies the east wall.", false, "Great Hall")
	var far: String = pair(map, 3, "INDOORS", "Great Hall", "A doorway lies far off to the east.", false, "Great Hall")
	var elsewhere: String = pair(map, 4, "INDOORS", "Great Hall", "A doorway leads north.", false, "Great Hall")
	var door: String = pair(map, 5, "INDOORS", "Great Hall", "A doorway breaks the eastern wall.", true, "Great Hall")
	var plain: String = pair(map, 6, "INDOORS", "Great Hall", "Bare stone.", false, "Great Hall")
	var wicket: String = pair(map, 7, "INDOORS", "Great Hall", "A wicket in the east wall is ajar.", false, "Great Hall")
	var ford: String = pair(map, 8, "SHALLOW", "A Ford", "A doorway breaks the eastern bank.", false, "A Ford")
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})

	var told: Dictionary = shown(map, overlay, hall)
	check(str(told["kind"]) == "stone" and bool(told["opening"]) and bool(told.get("named", false)) and not bool(told["door"]),
		"two rooms of one hall, a doorway named east: a wall with the doorway in it, no leaf (%s)" % told)
	var back: Dictionary = MapPresentation.boundary(map, overlay, str(int(hall) + 1), 0)
	check(str(back["kind"]) == str(told["kind"]) and bool(back.get("named", false)), "and the room across draws the same side (%s)" % back)
	var rock: Dictionary = shown(map, overlay, cave)
	check(str(rock["kind"]) == "rock" and bool(rock["opening"]) and bool(rock.get("named", false)), "under rock, the wall of rock with the doorway (%s)" % rock)
	check(str(shown(map, overlay, gate)["kind"]) == "none", "a bare gate indoors is a thing in the room, no wall")
	check(str(shown(map, overlay, far)["kind"]) == "none", "a doorway seen far off names no opening here")
	check(str(shown(map, overlay, elsewhere)["kind"]) == "none", "a doorway named on another side leaves this side alone")
	check(bool(shown(map, overlay, door)["door"]) and not bool(shown(map, overlay, door).get("named", false)), "a way with a door keeps the door's rules")
	check(str(shown(map, overlay, plain)["kind"]) == "none", "no words, no wall: a hall that carries on stays open (%s)" % [shown(map, overlay, plain)])
	check(str(shown(map, overlay, ford)["kind"]) == "none", "a ford has no doorway over it, water being either room (%s)" % [shown(map, overlay, ford)])
	check(str(shown(map, overlay, wicket)["kind"]) == "stone", "a wicket is a way indoors")
	print("Named openings smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
