# tier: fast
extends "res://tests/test_support.gd"

# One cascade for what the overlay states of a room (ARCH.7): its own entry, then its region's (its own `region`, else its
# area's), then its terrain's. MapOverlay.stated() answers it; the sky rule's reader over a catalogue (SkyRule.OnLayout) and
# the space rules over MMapper's grid (SpaceRules.stated()) ask it and no longer keep a copy, so the three give one answer
# for every room and field, including a terrain-level `sky`.
#
#   ./run.sh --headless --script tests/overlay_stated_smoke.gd

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, area: String, position: Array) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": ["A place."], "sundeath": [""], "area": [area]},
		"exits": {}}

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "FIELD", "the meadow", [0, 0, 0]))
	catalogue.index_room(room("2", "FIELD", "the meadow", [2, 0, 0]))
	catalogue.index_room(room("3", "FOREST", "the meadow", [4, 0, 0]))
	catalogue.index_room(room("4", "INDOORS", "the hall", [6, 0, 0]))
	catalogue.index_room(room("5", "FIELD", "the hall", [8, 0, 0]))
	var overlay := MapOverlay.new()
	overlay.data["terrain"]["FOREST"] = {"sky": "roofed", "environment": "outdoor"}
	overlay.data["terrain"]["INDOORS"] = {"sky": "roofed"}
	overlay.data["areas"]["the hall"] = {"region": "keep"}
	overlay.data["regions"]["keep"] = {"sky": "rock"}
	overlay.data["rooms"]["2"] = {"sky": "open", "note": "test: its own"}
	overlay.data["rooms"]["5"] = {"region": "keep", "environment": "indoor", "note": "test: its own region"}

	# The rules number the rooms in the map's numeric order: room "1" is 0, "5" is 4.
	var rules := SpaceRules.new(catalogue, overlay)
	rules.index_map()
	var layout: MapLayout = catalogue.layout
	var on_layout := SkyRule.OnLayout.new(catalogue, overlay, layout, false)
	var expected: Dictionary = {
		"1": {"sky": "", "environment": ""},
		"2": {"sky": "open", "environment": ""},
		"3": {"sky": "roofed", "environment": "outdoor"},
		"4": {"sky": "rock", "environment": ""},
		"5": {"sky": "rock", "environment": "indoor"},
	}
	for id: String in expected:
		for field: String in expected[id]:
			var want: String = expected[id][field]
			check(overlay.stated(catalogue, id, field) == want, "MapOverlay.stated %s %s is '%s'" % [id, field, want])
			check(on_layout.stated(id, field) == want, "SkyRule.OnLayout.stated %s %s is '%s'" % [id, field, want])
			check(rules.stated(int(id) - 1, field) == want, "SpaceRules.stated %s %s is '%s'" % [id, field, want])
	# Raw: a field the cascade does not hold answers "", whatever the room's looks are.
	check(overlay.stated(catalogue, "3", "building") == "", "A field nobody states is empty")
	check(MapOverlay.stated_in({}, "1", "", "FIELD", "sky") == "", "An empty overlay states nothing")
	var mine := SkyRule.on(catalogue, overlay, layout)
	check(SkyRule.on(catalogue, overlay, layout) == mine, "One thread keeps one sky rule of a map")
	var elsewhere := Thread.new()
	elsewhere.start(func() -> SkyRule.OnLayout: return SkyRule.on(catalogue, overlay, layout))
	var theirs: SkyRule.OnLayout = elsewhere.wait_to_finish()
	check(theirs != null and theirs != mine, "Another thread has a sky rule of its own, with memos of its own")
	for id: String in expected:
		check_eq(theirs.sky(id), mine.sky(id), "Both say the same sky of %s" % id)
	end_test()
