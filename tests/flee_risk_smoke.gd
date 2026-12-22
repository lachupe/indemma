# tier: fast
extends "res://tests/test_support.gd"

# FleeRisk (src/runtime/map/flee_risk.gd, TODO G.4): what a flight out of the room risks, exit by exit, on a made-up map.
# No map file, nothing drawn.
#
#   ./run.sh --headless --script tests/flee_risk_smoke.gd
#
# Room 1 has five ways out: north to a dead end (room 2, whose only way is back), east by a guarded climb into deep
# water (room 3), south through a door MUME said is locked (room 4), west by a fall into a room no mount enters
# (room 5), and up to an ordinary room (room 6, with two ways out).

## A stand-in for DoorState: the state of each way out of the body's room.
class FakeDoors extends RefCounted:
	var states: Dictionary = {}
	func state_of(direction: String) -> String:
		return str(states.get(direction, "unknown"))

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add_exit(map: MapCatalogue, from: String, direction: String, to: String, flags: Array = ["EXIT"]) -> void:
	map.room_table.set_exit(from, direction, {"flags": flags, "door_flags": [], "door_name": "", "outgoing": [to]})

func run() -> void:
	var map := MapCatalogue.new()
	var fields: Dictionary = {"1": {"terrain": ["FIELD"]}, "2": {"terrain": ["FIELD"]}, "3": {"terrain": ["WATER"]},
		"4": {"terrain": ["CITY"]}, "5": {"terrain": ["MOUNTAINS"], "ridable": ["NOT_RIDABLE"]}, "6": {"terrain": ["FIELD"]},
		"7": {"terrain": ["FIELD"]}}
	for id: String in fields:
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id, "description": "",
			"map_position_enu": [int(id), 0, 0], "fields": fields[id], "exits": {}})
	add_exit(map, "1", "north", "2")
	add_exit(map, "2", "south", "1")
	add_exit(map, "1", "east", "3", ["EXIT", "CLIMB", "GUARDED"])
	add_exit(map, "3", "west", "1")
	add_exit(map, "3", "east", "7")
	add_exit(map, "1", "south", "4", ["EXIT", "DOOR"])
	add_exit(map, "4", "north", "1")
	add_exit(map, "4", "east", "7")
	add_exit(map, "1", "west", "5", ["EXIT", "FALL"])
	add_exit(map, "5", "east", "1")
	add_exit(map, "5", "up", "7")
	add_exit(map, "1", "up", "6")
	add_exit(map, "6", "down", "1")
	add_exit(map, "6", "north", "7")
	var doors := FakeDoors.new()
	doors.states = {"south": "locked"}

	check(FleeRisk.of(map, "1", "north", doors) == PackedStringArray(["dead end"]), "north: a dead end: %s" % FleeRisk.of(map, "1", "north", doors))
	check(FleeRisk.of(map, "1", "east", doors) == PackedStringArray(["guarded", "climb", "water"]),
		"east: guarded, a climb, deep water, in RISKS' order: %s" % FleeRisk.of(map, "1", "east", doors))
	check(FleeRisk.of(map, "1", "south", doors) == PackedStringArray(["closed"]), "south: the locked door stops a flight")
	check(FleeRisk.of(map, "1", "west", doors) == PackedStringArray(["fall", "no ride"]), "west: a fall into a room no mount enters")
	check(FleeRisk.of(map, "1", "up", doors).is_empty(), "up: an ordinary way risks nothing")
	check(FleeRisk.of(map, "1", "down", doors).is_empty(), "a way the room does not have risks nothing")
	var all: Dictionary = FleeRisk.room(map, "1", doors)
	check(all.size() == 4 and not all.has("up"), "the room: every way with a risk, none without: %s" % all)
	doors.states = {"south": "open"}
	check(FleeRisk.of(map, "1", "south").is_empty() and FleeRisk.of(map, "1", "south", doors).is_empty(),
		"an open door, or no word of the doors, risks nothing")
	# FleeMarks: the words stand over the risky ways only while fighting, with "few moves" when the moves run low.
	doors.states = {"south": "locked"}
	var fight: Array[bool] = [false]
	var low: Array[bool] = [false]
	var marks := FleeMarks.new()
	root.add_child(marks)
	marks.bind(func() -> bool: return fight[0], func() -> Dictionary: return FleeRisk.room(map, "1", doors),
		func(direction: String) -> Vector3: return Vector3(1.0, 0.0, 0.0) if direction == "east" else Vector3.ZERO,
		func() -> bool: return low[0])
	marks.refresh()
	check(marks.plates.is_empty(), "no plates outside a fight")
	fight[0] = true
	marks.refresh()
	check(marks.plates.size() == 4 and marks.words_at("north") == "dead end" and marks.words_at("east") == "guarded, climb, water"
		and not marks.plates.has("up"), "in a fight, the risky ways have their words: %s" % [marks.plates.keys()])
	check((marks.plates["east"] as Node3D).position == Vector3(1.0, FleeMarks.LIFT, 0.0), "over the doorway")
	low[0] = true
	marks.refresh()
	check(marks.words_at("south") == "closed, few moves", "few moves said on every risky way: %s" % marks.words_at("south"))
	fight[0] = false
	marks.refresh()
	check(marks.plates.is_empty(), "and gone when the fight ends")
	marks.queue_free()
	print("PASS: FleeRisk names a dead end, a guarded climb into water, a locked door, a fall into a room no mount enters, and nothing on an ordinary way")
	end_test(1 if failed else 0)
