# tier: fast
extends "res://tests/test_support.gd"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	var overlay := RoomLook.adopt(MapOverlay.new())
	for i: int in range(1, 5):
		map.index_room({"room_id": str(i), "server_id": "", "name": "Town", "attributes": {},
			"map_position_enu": [i, 0, 0], "fields": {"terrain": ["CITY"]}, "exits": {}})
	overlay.data["rooms"]["1"] = {"environment": "interior", "sky": "roofed"}
	overlay.data["rooms"]["2"] = {"environment": "outdoor", "sky": "open"}
	overlay.data["rooms"]["3"] = {"sky": "roofed", "building": false}
	overlay.data["rooms"]["4"] = {"sky": "open", "building": true}
	for pair: Array in [["11", "13090347"], ["12", "12294030"], ["13", "149116"], ["14", "7"]]:
		map.index_room({"room_id": str(pair[0]), "server_id": str(pair[1]), "name": "Town", "attributes": {},
			"map_position_enu": [int(str(pair[0])), 0, 0], "fields": {"terrain": ["CITY"], "sundeath": ["NO_SUNDEATH"]}, "exits": {}})
	var rule := SkyRule.on(map, overlay)
	check(rule.indoor("1") and rule.sky("1") == SkyRule.ROOFED and MapBuildings.encloses(map, overlay, "1"),
		"A roofed town interior gets an enclosure")
	check(not rule.indoor("2") and rule.sky("2") == SkyRule.OPEN and not MapBuildings.encloses(map, overlay, "2"),
		"An open street stays outside")
	check(not MapBuildings.encloses(map, overlay, "3") and MapBuildings.encloses(map, overlay, "4"),
		"An explicit building decision takes precedence over the roof")
	for id: String in ["11", "12", "13"]:
		check(map.stable_key(id) in [RoomKey.SERVER_PREFIX + "13090347", RoomKey.SERVER_PREFIX + "12294030", RoomKey.SERVER_PREFIX + "149116"],
			"room %s has the key of an open row: %s" % [id, map.stable_key(id)])
		check(rule.sky(id) == SkyRule.OPEN and not rule.indoor(id) and not MapBuildings.encloses(map, overlay, id),
			"room %s, a city room under no sun death with an open row's key, is under the open sky: %s" % [id, rule.sky(id)])
	check(rule.sky("14") == SkyRule.ROOFED and rule.indoor("14") and MapBuildings.encloses(map, overlay, "14"),
		"the same room with a key outside the table stays roofed: %s" % rule.sky("14"))
	the_record_asks_the_whole_rule(map, overlay)
	bodies_of_water()
	end_test(0)

func the_record_asks_the_whole_rule(map: MapCatalogue, overlay: MapOverlay) -> void:
	for pair: Array in [["21", "SUNDEATH"], ["22", "NO_SUNDEATH"], ["23", "NO_SUNDEATH"]]:
		map.index_room({"room_id": str(pair[0]), "server_id": "88" + str(pair[0]), "name": "A Yard", "attributes": {},
			"map_position_enu": [int(str(pair[0])), 0, 0], "fields": {"terrain": ["INDOORS"], "sundeath": [str(pair[1])]}, "exits": {}})
	overlay.data["rooms"]["23"] = {"waterfront": {"kind": "vessel"}}
	var record := RecordSky.new(map, overlay)
	check_eq(record.sky("21"), SkyRule.OPEN, "a yard the sun reaches is recorded open")
	check_eq(record.sky("22"), SkyRule.ROOFED, "the same yard without the sun is recorded roofed")
	check_eq(record.sky("23"), SkyRule.OPEN, "a ship's deck is recorded open")
	check_eq(record.sky("11"), SkyRule.OPEN, "a room opened by hand is recorded open")

func bodies_of_water() -> void:
	var rows := TypedRead.dict_of(JsonFile.read("res://tests/fixtures/parity/water_bodies.json"))
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	var rooms: Dictionary = rows["rooms"]
	for id: String in rooms:
		var exits: Dictionary = {}
		for way: String in rooms[id][1]:
			exits[way] = {"flags": ["EXIT"], "outgoing": rooms[id][1][way], "door_name": "", "door_flags": [], "fields": {}}
		map.index_room({"room_id": id, "server_id": "9" + id, "name": "A Room", "attributes": {}, "map_position_enu": [int(id) % 10, int(id) / 10, 0],
			"fields": {"terrain": [rooms[id][0]]}, "exits": exits})
	var overlay := RoomLook.adopt(MapOverlay.new())
	var sunless: Dictionary = rows["sunless"]
	for first: String in sunless:
		var rule := SkyRule.on(map, overlay)
		rule.forget_pockets()
		rule.sunless_water(first)
		for id: String in sunless:
			check_eq(rule.sunless_water(id), bool(sunless[id]), "water %s, asked after %s, is one body with its neighbours" % [id, first])
		var found := SpaceRules.new(map, overlay)
		found.index_map()
		found.sky_rule().reads_water = true
		found.sky_name(first)
		for id: String in sunless:
			check_eq(found.sky_name(id) == SkyRule.UNDERGROUND, bool(sunless[id]), "the found pass answers alike: water %s, asked after %s" % [id, first])
		found.release()
