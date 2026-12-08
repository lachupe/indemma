# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Array, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": "Room " + id, "attributes": {},
		"map_position_enu": cell, "fields": {"terrain": ["TUNNEL"], "description": [""]}, "exits": exits})

func make_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", [0, 0, 0], {})
	add_room(map, "2", [5, 0, 0], {})
	add_room(map, "3", [10, 0, 0], {"east": {"flags": ["EXIT", "DOOR"], "outgoing": ["2"], "door_name": "stone",
		"door_flags": ["HIDDEN"], "fields": {}}})
	return map

func face(map: MapCatalogue) -> PackedStringArray:
	return EdgeFaces.of(map, null, "2", "west")

func run() -> void:
	for inside_first: bool in [true, false]:
		var map: MapCatalogue = make_map()
		var said: Dictionary = {}
		for inside: bool in [inside_first, not inside_first]:
			said[inside] = SecretsHidden.asking(map, face.bind(map)) if inside else face(map)
		check_eq(said[false], PackedStringArray(["2", "west", "3", "east"]),
			"the found face of 2 west is held by 3's secret door (inside asked first: %s)" % inside_first)
		check_eq(said[true], PackedStringArray(),
			"the unfound face of 2 west is held by nothing (inside asked first: %s)" % inside_first)
	end_test(1 if failed else 0)
