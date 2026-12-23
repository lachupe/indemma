# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

func crown_town(row: Dictionary) -> MapCatalogue:
	var map := town(row)
	var file: WayRecords = WayRecords.of(map)
	file.rooms = {"home": {"north": {"room_name": "home"}}, "lane": {"south": {"room_name": "lane"}},
		"yard": {"north": {"room_name": "yard"}}}
	return map

func piece(key: String, part: String, shape: String, origin: Array, size: Array, extra: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"key": key, "part": part, "shape": shape, "role": "solid", "layer": "walls",
		"origin": origin, "size": size, "yaw": 0.0, "pitch": 0.0, "material": "stone", "ground": true}
	row.merge(extra, true)
	return row

func has_key(placements: Array, key: String) -> bool:
	for piece_v: Variant in placements:
		if TypedRead.text(TypedRead.dict_of(piece_v), "key") == key:
			return true
	return false

func placements_of(map: MapCatalogue, crown: Dictionary, room: String) -> Array:
	return TypedRead.arr(TypedRead.dict(HouseKitCrown.storey_target(map, crown, room, Vector3.ZERO), "crown"), "placements")

func starts(placements: Array, home: String) -> bool:
	return placements.any(func(row: Dictionary) -> bool: return TypedRead.text(row, "key").begins_with(home + "/") and TypedRead.text(row, "key").get_file() != "backing")

func over_house(map: MapCatalogue, crown: Dictionary) -> Array:
	var current: Dictionary = map.derived_get(BuildingIndex.PLANS, &"current")
	current["crowns"] = {"home": crown}
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.rooms = ["home"]
	var targets := HouseKitCrown.crowns_on(roof, "home")
	roof.free()
	check_eq(targets.size(), 1, "one roof stands over the house")
	return TypedRead.arr(TypedRead.dict(targets[0], "crown"), "placements") if targets.size() == 1 else []

func door_bay_crown() -> Dictionary:
	return {"rooms": ["yard", "lane"], "placements": [
		piece("outline/yard", "wall", "box", [0.0, 0.0, 0.0], [4.0, 4.0, 0.3]),
		piece("south-1/4-6/exterior", "ashlar_half", "box", [-3.0, -2.525, -24.15], [2.0, 4.15, 0.3]),
		piece("south-1/6-10/jamb-left", "portal", "box", [-1.35, -2.525, -24.15], [1.3, 4.15, 0.3]),
		piece("south-1/6-10/jamb-right", "portal", "box", [1.35, -2.525, -24.15], [1.3, 4.15, 0.3]),
		piece("south-1/6-10/lintel", "lintel_heavy", "box", [0.0, -1.325, -24.15], [1.4, 1.75, 0.3]),
		piece("south-1/10-12/exterior", "ashlar_half", "box", [3.0, -2.525, -24.15], [2.0, 4.15, 0.3]),
	], "shut": [piece("south-1/6-10/shut", "ashlar_half", "box", [0.0, -2.525, -24.15], [4.0, 4.15, 0.3], {"way": ["lane", "south"]})]}

func door_bay_stands(placements: Array, open: bool, said: String) -> void:
	check_eq(has_key(placements, "south-1/6-10/shut"), not open, "%s: the plain wall in the bay" % said)
	for tail: String in ["jamb-left", "jamb-right", "lintel"]:
		check_eq(has_key(placements, "south-1/6-10/" + tail), open, "%s: the doorway's %s" % [said, tail])
	for beside: String in ["south-1/4-6/exterior", "south-1/10-12/exterior", "outline/yard"]:
		check(has_key(placements, beside), "%s: the wall beside it stands (%s)" % [said, beside])

func secret_way_both_ways() -> void:
	var crown := door_bay_crown()
	var open_map := crown_town(way_row("covered", ""))
	DiscoveryPolicy.of(open_map).configure(open_map, {}, false)
	door_bay_stands(placements_of(open_map, crown, "yard"), true, "Discovery off")
	check(not HouseKitCrown.storey_openings(open_map, "home").is_empty(), "the outside face asks the way too")
	check(not HouseKitCrown.storey_openings(open_map, "lane").is_empty(), "and the member face asks the way")
	for start: Array in [["home", "north"], ["lane", "south"]]:
		var map := crown_town(way_row("covered", "covered"))
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, true)
		policy.visit("yard")
		policy.visit("lane")
		door_bay_stands(placements_of(map, crown, "yard"), false, "Rooms known, the way not found")
		policy.learn(str(start[0]), str(start[1]))
		door_bay_stands(placements_of(map, crown, "yard"), true, "Found from %s" % start[0])

func half_cell_room_opens_on_its_wall() -> void:
	var map := crown_town(way_row("open", "open"))
	DiscoveryPolicy.of(map).configure(map, {}, false)
	var whole := HouseKitCrown.storey_openings(map, "lane")
	map.layout.rects.sizes["lane"] = Vector2(1.0, 0.5)
	var half := HouseKitCrown.storey_openings(map, "lane")
	check_eq([whole.size(), half.size()], [1, 1], "the room has its one way")
	if whole.size() == 1 and half.size() == 1:
		check(is_equal_approx(whole[0].get_center().z, 8.0), "a whole room's opening is on its wall: %s" % whole[0])
		check(is_equal_approx(half[0].get_center().z, 4.0), "a half room's opening is on its nearer wall: %s" % half[0])
		check(is_equal_approx(half[0].size.x, 1.4), "and keeps the way's width")

func discovery_unknown_room_openings() -> void:
	var crown: Dictionary = {"rooms": ["home", "lane"], "placements": [
		piece("outline/home", "wall", "box", [0.0, 0.0, 0.0], [4.0, 4.0, 0.3]),
		piece("north/6-10/anchor", "window", "anchor", [0.0, -4.6, -24.0], [4.0, 0.0, 0.0]),
		piece("north/6-10/glass", "blind_glass", "box", [0.0, 0.0, -24.0], [1.4, 2.4, 0.1]),
		piece("north/2-6/glass", "blind_glass", "box", [-4.0, 0.0, -24.0], [1.4, 2.4, 0.1]),
	], "shut": [piece("north/6-10/shut", "wall", "box", [0.0, 0.0, -24.0], [4.0, 4.0, 0.3])]}
	var map := crown_town({})
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	var unknown := placements_of(map, crown, "home")
	check(has_key(unknown, "outline/home"), "one known room keeps the outline whole")
	check(has_key(unknown, "north/6-10/shut") and not starts(unknown.filter(func(row: Dictionary) -> bool: return TypedRead.text(row, "key").get_file() != "shut"), "north/6-10"),
		"an unknown room's window gives way to its plain wall")
	check(has_key(unknown, "north/2-6/glass"), "a bay without a plain wall stays as it is")
	policy.visit("lane")
	check_eq(placements_of(map, crown, "home"), crown["placements"], "a known room shows its windows and no plain wall")
	var open_map := crown_town({})
	DiscoveryPolicy.of(open_map).configure(open_map, {}, false)
	check_eq(placements_of(open_map, crown, "home"), crown["placements"], "with Discovery off the crown stands as built")

func single_house(crowns: Array) -> Dictionary:
	for crown: Dictionary in crowns:
		var twins := TypedRead.arr(crown, "shut")
		var homes := twins.map(func(row: Dictionary) -> String: return TypedRead.text(row, "key").get_base_dir())
		if TypedRead.arr(crown, "rooms").size() == 1 and TypedRead.arr(crown, "board").is_empty() and homes.any(func(home: String) -> bool: return starts(TypedRead.arr(crown, "placements"), home)):
			return HouseKitCrown.stood_on(["home"], crown)
	return {}

func every_town_shuts_by_one_rule() -> void:
	var plots: Array = []
	for file: String in DirAccess.get_files_at(HouseKitCrown.PLOT_FOLDER):
		if file.ends_with(".json"):
			plots.append(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PLOT_FOLDER + file)))
	var towns: Dictionary[String, Array] = {
		"Bree": TypedRead.dict(JsonFile.fixed(HouseKitCrown.PATH), "crowns").values(), "a plot": plots}
	for town_name: String in towns:
		var crown := single_house(towns[town_name])
		check(not crown.is_empty(), "%s has a house of one room with an upper opening" % town_name)
		var built_rows := TypedRead.arr(crown, "placements")
		var map := crown_town({})
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, true)
		policy.visit("lane")
		var unknown := over_house(map, crown)
		var told := HouseKitRoofs.seen_as(map, ["home"])
		var homes: Array[String] = []
		for twin: Dictionary in TypedRead.arr(crown, "shut"):
			var key := TypedRead.text(twin, "key")
			var home := key.get_base_dir()
			if key.get_file() == "shut" and starts(built_rows, home):
				homes.append(home)
				check(has_key(unknown, key), "%s: a plain wall stands in %s" % [town_name, home])
		var others := func(rows: Array) -> Array:
			return rows.filter(func(row: Dictionary) -> bool: return not homes.any(func(home: String) -> bool: return TypedRead.text(row, "key").begins_with(home + "/")))
		check(not homes.is_empty(), "%s: a bay is shut" % town_name)
		check_eq(others.call(unknown), others.call(built_rows), "%s: nothing else of the house changes" % town_name)
		policy.visit("home")
		check_eq(over_house(map, crown), built_rows, "%s: once the room is known the house stands as built" % town_name)
		check(HouseKitRoofs.seen_as(map, ["home"]) != told, "%s: the visit has the roof built again" % town_name)

func only_strangers_walk_a_roof() -> void:
	var map := MapCatalogue.new()
	for row: Array in [["a", 0, 0], ["b", 1, 0], ["a1", 0, 1], ["b1", 1, 1], ["c", 5, 0], ["c1", 5, 1], ["d", 8, 0], ["d1", 8, 1]]:
		map.index_room({"room_id": row[0], "server_id": "", "name": row[0], "attributes": {},
			"map_position_enu": [row[1], 0, row[2]], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	var town_block := {"rooms": ["a", "b", "a1"], "cells": [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1)]}
	map.layout.buildings = {"keys": {"a": "block", "b": "block", "a1": "block", "b1": "", "c": "c", "c1": "c", "d": "d", "d1": ""}, "clusters": {"block": town_block}}
	var window := MapWindow.new()
	window.catalogue = map
	window.buildings.catalogue = map
	window.buildings.planned_keys.merge(BuildingIndex.crown_owners(town_block, {"a": "a", "b": "b"}), true)
	window.horizon.level = 1
	check(window.buildings.belongs("a1", "a"), "a crown's upper room is the crown's own")
	for asked: Array in [["a", Vector3i(0, 0, 0), false, "under its own upper room a Fornost crown keeps its roof"],
			["b", Vector3i(1, 0, 0), true, "under a stranger's room a Fornost crown's roof is walked"],
			["c", Vector3i(5, 0, 0), false, "under its own upper room any other house keeps its roof"],
			["d", Vector3i(8, 0, 0), true, "under a stranger's room any other house's roof is walked"]]:
		check_eq(window.roofing.walked_over(str(asked[0]), {"cells": [asked[1]]}, 0), asked[2], str(asked[3]))
	window.free()

func run() -> void:
	secret_way_both_ways()
	half_cell_room_opens_on_its_wall()
	discovery_unknown_room_openings()
	every_town_shuts_by_one_rule()
	only_strangers_walk_a_roof()
	print("fornost_crowns_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
