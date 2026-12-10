# tier: fast
extends "res://tests/local_spaces_base.gd"

# Mountains by region, the client's half (FEAT.91 package 14): a region's or an area's `land` is a valid overlay field and a bad one
# is not (OverlaySchema.valid_land()); MapOverlay.land_of() lays an area's land over its region's and a room's own over both, key by
# key (MAPEDIT.126: one red mountain in a grey area). The rock the land draws from them is the bake's (tests/test_land_inputs.py).

func run() -> void:
	check(OverlaySchema.valid_land({"rock": "6a5651", "strata_dip": 1.5, "form": {"ridge": 1.2, "terrace": 0.4}, "evidence": "words"}),
		"a land with a rock, a dip, form knobs and its evidence is valid")
	check(not OverlaySchema.valid_land({"rock": "not a colour"}) and not OverlaySchema.valid_land({"strata_dip": 3.0})
		and not OverlaySchema.valid_land({"form": {"terrace": 1.5}}) and not OverlaySchema.valid_land({"form": {"cliffs": 1.0}})
		and not OverlaySchema.valid_land({"colour": "6a5651"}), "a bad colour, dip, knob or key is not")
	var overlay := MapOverlay.new()
	overlay.data["regions"] = {"high": {"land": {"rock": "5d6064", "strata_dip": 0.6}}}
	overlay.data["areas"] = {"Peaks": {"region": "high"}, "Red Pass": {"region": "high", "land": {"rock": "6a5651"}}, "Fields": {}}
	var map := MapCatalogue.new()
	add_area_room(map, "1", Vector3i(2, 2, 0), "MOUNTAINS", "Peaks")
	add_area_room(map, "2", Vector3i(12, 2, 0), "HILLS", "Red Pass")
	add_area_room(map, "3", Vector3i(20, 2, 0), "MOUNTAINS", "Fields")
	add_area_room(map, "4", Vector3i(2, 6, 0), "FIELD", "Peaks")
	add_area_room(map, "5", Vector3i(26, 2, 0), "MOUNTAINS", "Peaks")
	overlay.data["rooms"] = {"5": {"land": {"rock": "6a5651", "evidence": "the room's words"}}}
	check(overlay.land_of(map, "1") == {"rock": "5d6064", "strata_dip": 0.6}, "a room's land is its region's: %s" % overlay.land_of(map, "1"))
	check(overlay.land_of(map, "2") == {"rock": "6a5651", "strata_dip": 0.6}, "an area's own over its region's, key by key: %s" % overlay.land_of(map, "2"))
	check(overlay.land_of(map, "3").is_empty(), "none where neither says")
	check(overlay.land_of(map, "5") == {"rock": "6a5651", "strata_dip": 0.6, "evidence": "the room's words"},
		"a room's own land over its area's and region's, key by key: %s" % overlay.land_of(map, "5"))
	overlay.data["areas"]["Blue Range"] = {"region": "high", "land": {"rock": "5a6068"}}
	check(overlay.land_of_area("Blue Range") == {"rock": "5a6068", "strata_dip": 0.6}, "an area's land by its name: %s" % overlay.land_of_area("Blue Range"))
	print("overlay_land_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func add_area_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, area: String) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {"area": area},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "area": [area]}, "exits": {}})
