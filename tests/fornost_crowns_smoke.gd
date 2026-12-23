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

func secret_way_both_ways() -> void:
	var crown: Dictionary = {"rooms": ["yard", "lane"], "placements": [
		piece("outline/yard", "wall", "box", [0.0, 0.0, 0.0], [4.0, 4.0, 0.3]),
		piece("south-1/exterior", "wall", "box", [0.0, -2.525, -24.0], [4.0, 4.15, 0.3]),
	]}
	for on: bool in [true, false]:
		var map := crown_town(way_row("covered", ""))
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, on)
		if on:
			policy.visit("yard")
			check(has_key(placements_of(map, crown, "yard"), "south-1/exterior"), "a hidden way not known leaves the wall blank")
			check(not has_key(placements_of(map, crown, "yard"), "portal"), "and marks nothing")
			policy.learn("home", "north")
		check(not has_key(placements_of(map, crown, "yard"), "south-1/exterior"),
			"%s: the hidden way of the member room cuts its wall" % ("Found from outside" if on else "Discovery off"))
		check(not HouseKitCrown.storey_openings(map, "home").is_empty(), "the outside face asks the way too")
		check(not HouseKitCrown.storey_openings(map, "lane").is_empty(), "and the member face asks the way")
	for start: Array in [["home", "north"], ["lane", "south"]]:
		var map := crown_town(way_row("covered", ""))
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, true)
		policy.visit("yard")
		policy.learn(str(start[0]), str(start[1]))
		check(not has_key(placements_of(map, crown, "yard"), "south-1/exterior"),
			"the way found from %s cuts the member's wall" % start[0])

func discovery_unknown_room_openings() -> void:
	var crown: Dictionary = {"rooms": ["home", "lane"], "placements": [
		piece("outline/home", "wall", "box", [0.0, 0.0, 0.0], [4.0, 4.0, 0.3]),
		piece("north/6-10/anchor", "window", "anchor", [0.0, -4.6, -24.0], [4.0, 0.0, 0.0]),
		piece("north/6-10/glass", "blind_glass", "box", [0.0, 0.0, -24.0], [1.4, 2.4, 0.1]),
		piece("north/6-10/shut", "wall", "box", [0.0, 0.0, -24.0], [4.0, 4.0, 0.3], {"shut": true}),
	]}
	var map := crown_town({})
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("home")
	var unknown := placements_of(map, crown, "home")
	check(has_key(unknown, "outline/home"), "one known room keeps the outline whole")
	check(has_key(unknown, "north/6-10/shut"), "an unknown room's window is walled shut")
	check(not has_key(unknown, "north/6-10/glass") and not has_key(unknown, "north/6-10/anchor"),
		"no window of an unknown room shows")
	policy.visit("lane")
	var known := placements_of(map, crown, "home")
	check(not has_key(known, "north/6-10/shut"), "a known room's wall gives way to its window")
	check(has_key(known, "north/6-10/glass"), "the known room's window shows")
	var open_map := crown_town({})
	DiscoveryPolicy.of(open_map).configure(open_map, {}, false)
	var seen := placements_of(open_map, crown, "home")
	check(not has_key(seen, "north/6-10/shut") and has_key(seen, "north/6-10/glass"), "with Discovery off the window shows")

func crown_upper_rooms_count_as_own_per_cell() -> void:
	var map := MapCatalogue.new()
	for row: Array in [["a", 0, 0, 0], ["b", 1, 0, 0], ["a1", 0, 0, 1], ["a2", 0, 0, 2], ["b1", 1, 0, 1]]:
		map.index_room({"room_id": row[0], "server_id": "", "name": row[0], "attributes": {},
			"map_position_enu": [row[1], row[2], row[3]], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	var keys := {"a": "a", "b": "b"}
	var clusters := {
		"a": {"anchor": "a", "rooms": ["a"], "cells": [Vector3i(0, 0, 0)], "eaves": [[true, true, true, true]],
			"capped": [false], "over": [[]], "ways": [], "roof": {}},
		"b": {"anchor": "b", "rooms": ["b"], "cells": [Vector3i(1, 0, 0)], "eaves": [[true, true, true, true]],
			"capped": [false], "over": [[]], "ways": [], "roof": {}},
	}
	var joined := BuildingIndex.crown_cluster("a", ["a", "b"], keys, clusters, map.layout)
	var own: Array = TypedRead.arr(joined, "own")
	for room: String in ["a", "b", "a1", "a2", "b1"]:
		check(own.has(room), "room %s counts as the crown building's own" % room)

func run() -> void:
	secret_way_both_ways()
	discovery_unknown_room_openings()
	crown_upper_rooms_count_as_own_per_cell()
	print("fornost_crowns_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
