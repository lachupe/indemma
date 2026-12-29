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

func placements_of(map: MapCatalogue, crown: Dictionary) -> Array:
	return TypedRead.arr(TypedRead.dict(HouseKitCrown.storey_target(map, crown, Vector3.ZERO), "crown"), "placements")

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
	door_bay_stands(placements_of(open_map, crown), true, "Discovery off")
	check(not HouseKitCrown.storey_openings(open_map, "home").is_empty(), "the outside face asks the way too")
	check(not HouseKitCrown.storey_openings(open_map, "lane").is_empty(), "and the member face asks the way")
	for start: Array in [["home", "north"], ["lane", "south"]]:
		var map := crown_town(way_row("covered", "covered"))
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, true)
		policy.visit("yard")
		policy.visit("lane")
		door_bay_stands(placements_of(map, crown), false, "Rooms known, the way not found")
		policy.learn(str(start[0]), str(start[1]))
		door_bay_stands(placements_of(map, crown), true, "Found from %s" % start[0])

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

func from_the_street_only_a_secret_way_is_shut() -> void:
	var crown := door_bay_crown()
	(crown["placements"] as Array).append_array([
		piece("north/6-10/anchor", "window", "anchor", [0.0, -4.6, -24.0], [4.0, 0.0, 0.0]),
		piece("north/6-10/glass", "blind_glass", "box", [0.0, 0.0, -24.0], [1.4, 2.4, 0.1])])
	for hidden: bool in [false, true]:
		var map := crown_town(way_row("covered", "covered") if hidden else way_row("open", "open"))
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, true)
		policy.visit("yard")
		check(not map.drawn("lane") and not map.drawn("home"), "nobody has been in the house nor at the far end of its way")
		var seen := placements_of(map, crown)
		check(has_key(seen, "north/6-10/glass"), "the window of an unknown room stands")
		door_bay_stands(seen, not hidden, "a hidden way not found" if hidden else "an ordinary way, nobody has been at either end")
		policy.learn("lane", "south")
		door_bay_stands(placements_of(map, crown), true, "the way found" if hidden else "an ordinary way searched")

func roof_follows_the_find_alone() -> void:
	var map := crown_town(way_row("covered", "covered"))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var told := HouseKitCrown.crown_openings(map, {"rooms": ["yard", "lane"]})
	policy.visit("yard")
	policy.visit("lane")
	check_eq(HouseKitCrown.crown_openings(map, {"rooms": ["yard", "lane"]}), told, "a visit opens nothing in the walls")
	policy.learn("lane", "south")
	check(HouseKitCrown.crown_openings(map, {"rooms": ["yard", "lane"]}) != told, "the find does")

func every_town_stands_as_built() -> void:
	var plots: Array = []
	for file: String in DirAccess.get_files_at(HouseKitCrown.PLOT_FOLDER):
		if file.ends_with(".json"):
			plots.append(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PLOT_FOLDER + file)))
	var towns: Dictionary[String, Array] = {
		"Bree": TypedRead.dict(JsonFile.fixed(HouseKitCrown.PATH), "crowns").values(), "a plot": plots}
	var map := crown_town({})
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	for town_name: String in towns:
		var changed: Array[String] = []
		for crown: Dictionary in towns[town_name]:
			if TypedRead.arr(crown, "rooms").size() == 1 and over_house(map, HouseKitCrown.stood_on(["home"], crown)) != TypedRead.arr(crown, "placements") + TypedRead.arr(crown, "board"):
				changed.append(TypedRead.text(crown, "key"))
		check_eq(changed, [] as Array[String], "%s: from the street every house stands as built, its windows and doors too" % town_name)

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

func house_front_after_a_visit_inside() -> void:
	var crown := door_bay_crown()
	crown["rooms"] = ["home"]
	TypedRead.dict_of(TypedRead.arr(crown, "shut")[0])["way"] = ["home", "north"]
	var map := crown_town(way_row("open", "covered"))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	door_bay_stands(placements_of(map, crown), false, "covered in the street, open and visited inside, not found")
	check(HouseKitCrown.storey_openings(map, "home").is_empty(), "covered in the street, not found: the house's front has no opening")
	policy.learn("home", "north")
	door_bay_stands(placements_of(map, crown), true, "covered in the street, found")
	check(not HouseKitCrown.storey_openings(map, "home").is_empty(), "found, the front has its opening")
	var named := crown_town(way_row("covered", "open"))
	DiscoveryPolicy.of(named).configure(named, {}, true)
	DiscoveryPolicy.of(named).visit("lane")
	door_bay_stands(placements_of(named, crown), true, "described openly in the street")
	check(not HouseKitCrown.storey_openings(named, "home").is_empty(), "described openly in the street, the front has its opening")

func run() -> void:
	house_front_after_a_visit_inside()
	secret_way_both_ways()
	half_cell_room_opens_on_its_wall()
	from_the_street_only_a_secret_way_is_shut()
	roof_follows_the_find_alone()
	every_town_stands_as_built()
	only_strangers_walk_a_roof()
	print("fornost_crowns_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
