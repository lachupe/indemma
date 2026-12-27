# tier: fast
extends "res://tests/test_support.gd"

class HidingMap extends MapCatalogue:
	var hiding: bool = false
	var policy: DiscoveryPolicy = null
	var reads: int = 0
	var strange: int = 0

	func unfound(id: String, direction: String) -> bool:
		return hiding and MapPresentation.secret_door(room_table.exit_of(id, direction))

	func exits_of(id: String) -> Dictionary:
		var found: Dictionary = {}
		for direction: String in room_table.exits(id):
			if not unfound(id, direction):
				found[direction] = room_table.exit_of(id, direction)
		return found

	func known_outgoing(id: String, direction: String) -> Array[String]:
		if unfound(id, direction):
			return []
		return room_table.outgoing(id, direction)

	func known_targets(id: String, direction: String) -> Array[String]:
		if unfound(id, direction):
			return []
		return room_table.leads(id, direction)

	func field(id: String, key: String, fallback: String = "") -> String:
		reads += 1
		strange += int(discovery != policy)
		return room_table.field(id, key, fallback)

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Array, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": "Room " + id, "attributes": {},
		"map_position_enu": cell, "fields": {"terrain": ["TUNNEL"], "description": [""]}, "exits": exits})

func make_map() -> HidingMap:
	var map := HidingMap.new()
	add_room(map, "1", [0, 0, 0], {})
	add_room(map, "2", [5, 0, 0], {})
	add_room(map, "3", [10, 0, 0], {"east": {"flags": ["EXIT", "DOOR"], "outgoing": ["2"], "door_name": "stone",
		"door_flags": ["HIDDEN"], "fields": {}}})
	return map

func make_halls() -> HidingMap:
	var map := HidingMap.new()
	for id: String in ["4", "5"]:
		map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": "Hall " + id, "attributes": {},
			"map_position_enu": [int(id), 0, 0], "fields": {"terrain": ["INDOORS"], "description": [""]}, "exits": {}})
	map.room_table.set_exit("4", "east", {"flags": ["EXIT", "DOOR"], "outgoing": ["5"], "door_name": "tapestry", "door_flags": ["HIDDEN"]})
	map.room_table.set_exit("5", "west", {"flags": ["EXIT", "DOOR"], "outgoing": ["4"], "door_name": "", "door_flags": ["HIDDEN"]})
	return map

func face(map: MapCatalogue, all_known: bool = false) -> PackedStringArray:
	return EdgeFaces.of(map, null, "2", "west", all_known)

func run() -> void:
	for hiding_first: bool in [true, false]:
		var map: HidingMap = make_map()
		var said: Dictionary = {}
		for hiding: bool in [hiding_first, not hiding_first]:
			map.hiding = hiding
			said[hiding] = face(map)
			check_eq(face(map, true), PackedStringArray(["2", "west", "3", "east"]),
				"asked with every way known, 2 west is held by 3's secret door (found: %s)" % (not hiding))
		check_eq(said[false], PackedStringArray(["2", "west", "3", "east"]),
			"the found face of 2 west is held by 3's secret door (hidden asked first: %s)" % hiding_first)
		check_eq(said[true], PackedStringArray(),
			"the unfound face of 2 west is held by nothing (hidden asked first: %s)" % hiding_first)
	check_door_question()
	end_test(1 if failed else 0)

func check_door_question() -> void:
	var map: HidingMap = make_halls()
	BakedFixture.bake_input(map)
	var overlay: MapOverlay = BakedFixture.baking(MapOverlay.new())
	var east: int = MapPresentation.SIDES.find("east")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	map.policy = policy
	check_eq(LandAsk.door_look(map, overlay, "4", east, map.layout), "cloth", "the edge's door is told by its name")
	check(map.reads > 0 and map.strange == 0, "and the live map keeps its own knowledge at each of the question's %d reads (%d without it)" % [map.reads, map.strange])
	check(DiscoveryPolicy.of(map) == policy, "and after it")
	check_eq(SkyRule.on(map, overlay, map.layout).sky("4"), SkyRule.ROOFED, "the sky rule the question left behind still answers for the live map")
	map.hiding = true
	check_eq(LandAsk.door_look(map, overlay, "4", east, map.layout), "cloth", "the edge's door is told the same while the player has not found it")
	check(EdgeFaces.of(map, map.layout, "4", "east").is_empty() and not EdgeFaces.of(map, map.layout, "4", "east", true).is_empty(),
		"and the player's own question still leaves the unfound door out")
	check_eq(RoomWays.far_end(map, "77", "east", true), "", "a room the map does not have leads nowhere, asked with every way known too")
