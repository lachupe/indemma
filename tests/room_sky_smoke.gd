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
	var rule := SkyRule.on(map, overlay)
	check(rule.indoor("1") and rule.sky("1") == SkyRule.ROOFED and MapBuildings.encloses(map, overlay, "1"),
		"A roofed town interior gets an enclosure")
	check(not rule.indoor("2") and rule.sky("2") == SkyRule.OPEN and not MapBuildings.encloses(map, overlay, "2"),
		"An open street stays outside")
	check(not MapBuildings.encloses(map, overlay, "3") and MapBuildings.encloses(map, overlay, "4"),
		"An explicit building decision takes precedence over the roof")
	check(rule.sky("5") == SkyRule.OPEN and not rule.indoor("5"), "A garden hand-stated open is under the open sky, though CITY and NO_SUNDEATH")
	end_test(0)
