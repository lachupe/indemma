# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

const HOUSE: Array[String] = ["home", "annex"]

func run() -> void:
	taken_unknown()
	seen_from_beside()
	edges_shown()
	inside_unknown()
	half_known()
	upper_rooms_unknown()
	front_doors()
	print("unknown_house_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func plan_of() -> Dictionary:
	return {"rooms": ["home"], "offsets": [[0.0, 0.0]], "size": [1.0, 1.0], "finish": {"material": "plank", "lining": "plaster"}, "wall_top": 4.6}

func house_town(row: Dictionary = {}) -> MapCatalogue:
	var map := town(row)
	var cells: Array[Vector3i] = [map.layout.cell_of("home")]
	map.layout.buildings = {"keys": {"home": "home"}, "clusters": {"home": {"anchor": "home", "rooms": ["home"], "cells": cells,
		"capped": [false], "roof": {"ways": []}}}}
	return map

func indexed(map: MapCatalogue) -> BuildingIndex:
	var index := BuildingIndex.new()
	index.configure(map, {"home": plan_of()})
	return index

func taken_unknown() -> void:
	var states := {}
	for said: String in ["off", "nobody", "street", "inside"]:
		var map := house_town(way_row("", ""))
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, said != "off")
		if said == "street":
			policy.visit("lane")
		elif said == "inside":
			policy.visit("home")
		var index := indexed(map)
		states[said] = [BuildingIndex.resolved(map, "crowns"), BuildingIndex.resolved(map, "sockets"), map.layout.ground.building_sockets, map.layout.ground.building_approaches]
		check(BuildingIndex.resolved(map, "crowns").has("home"), "%s: the house takes its plan" % said)
		check_eq(index.key_of("home"), "" if said == "nobody" else "home", "%s: whether its roof stands" % said)
		check_eq(map.drawn("home"), said in ["off", "inside"], "%s: whether its room is drawn" % said)
	for said: String in states:
		check_eq(states[said], states["off"], "%s: the plan, its floor and the street's rise are those of Discovery off" % said)

func seen_from_beside() -> void:
	var map := house_town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	indexed(map)
	check(not BuildingIndex.outside_stands(map, "home"), "with Discovery off no house stands for its outside alone")
	policy.configure(map, {}, true)
	check(not BuildingIndex.outside_stands(map, "home"), "a house nobody has come near does not stand")
	policy.visit("yard")
	check(BuildingIndex.outside_only(map, "home"), "from the yard beside it only its outside stands")
	check(not BuildingIndex.outside_stands(map, "lane"), "a street is no house")
	check_eq(BuildingIndex.houses_seen_from(map, ["yard"]), ["home"] as Array[String], "the visit tells the walls of the house to follow")
	policy.visit("home")
	check(BuildingIndex.outside_stands(map, "home") and not BuildingIndex.outside_only(map, "home"), "once inside, the room is drawn too")

func edges_shown() -> void:
	var map := house_town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	indexed(map)
	var pieces := PlotSides.new()
	check(not pieces.lit(0, map) and not pieces.lit(1, map), "nobody near: no wall")
	policy.visit("lane")
	pieces.forget_lit()
	check(pieces.lit(0, map) and pieces.lit(1, map), "from the street all outer walls of the house stand, the far one too")

func panel_of(map: MapCatalogue) -> ShaderMaterial:
	var tile := built(map)
	var found: ShaderMaterial = null
	for piece: Node in tile.get_child(1).get_children():
		var panels := piece as MultiMeshInstance3D
		if panels != null and panels.has_meta(&"house_panels"):
			found = panels.material_override as ShaderMaterial
	tile.free()
	return found

func inside_unknown() -> void:
	var map := town({})
	var kept := {"crowns": {"home": {"rooms": ["home"]}}, "sights": {"home": ["home", "lane", "yard"]}}
	var current: Dictionary = map.derived_get(BuildingIndex.PLANS, &"current")
	current.merge(kept)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	var off := panel_of(map)
	var pieces_off := side_of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	var unknown := panel_of(map)
	check(off != null and unknown != null, "the wall has its own material")
	if off == null or unknown == null:
		return
	for field: String in ["layer", "metres", "bump", "rough", "tint", "paint"]:
		var outer := "outer_" + field
		check_eq(unknown.get_shader_parameter(outer), off.get_shader_parameter(outer), "outside, its %s is that of Discovery off" % field)
	check(off.get_shader_parameter("layer") != off.get_shader_parameter("outer_layer"), "known, the wall has its lining inside")
	check_eq(unknown.get_shader_parameter("layer"), unknown.get_shader_parameter("outer_layer"), "unknown, its inner face shows only the outer wall")
	check_eq(side_of(map), pieces_off, "the pieces are the same")
	var tile := built(map)
	check(not SideKitDraw.outdated(tile, map), "nothing learnt, nothing built again")
	policy.visit("home")
	check(SideKitDraw.outdated(tile, map), "the first visit builds the wall again with its lining")
	tile.free()
	check_eq(panel_of(map).get_shader_parameter("layer"), off.get_shader_parameter("layer"), "and it is that of Discovery off")

func half_known() -> void:
	var map := town({})
	map.index_room({"room_id": "annex", "server_id": "", "name": "annex", "attributes": {}, "map_position_enu": [2, 0, 0],
		"fields": {"terrain": ["INDOORS"]}, "exits": {}})
	var finish := {"material": "stone", "lining": "plaster", "inside_colour": "ffffff", "wainscot": 1.0}
	map.derived_set(BuildingIndex.PLANS, &"current", {"owners": {"home": "home", "annex": "home"}, "crowns": {"home": {"rooms": HOUSE}},
		"sights": {"home": ["home", "annex", "lane"]}, "finishes": {"home": finish, "annex": finish}})
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	check(BuildingIndex.outer_edge_stands(map, "annex", "yard"), "the outer wall of an unknown room stands")
	check(BuildingIndex.outer_edge_stands(map, "annex", ""), "also where nothing lies beyond it")
	check(not BuildingIndex.outer_edge_stands(map, "home", "annex"), "the wall between two unknown rooms is not shown")
	policy.visit("home")
	check(BuildingIndex.outside_only(map, "annex"), "with one room known the other stands for its outside alone")
	var told := SideKitDraw.told_finishes(map, PackedStringArray(HOUSE), BuildingIndex.resolved(map, "finishes"))
	check_eq(told["home"], finish, "the known room keeps its lining")
	check_eq(told["annex"]["lining"], "stone", "the unknown one shows no lining")
	check_eq(told["annex"]["wainscot"], 0.0, "and no boards")
	policy.configure(map, {}, false)
	check(is_same(SideKitDraw.told_finishes(map, PackedStringArray(HOUSE), BuildingIndex.resolved(map, "finishes")), BuildingIndex.resolved(map, "finishes")),
		"with Discovery off the finishes are untouched")

func upper_rooms_unknown() -> void:
	var map := town({})
	map.index_room({"room_id": "loft", "server_id": "", "name": "loft", "attributes": {}, "map_position_enu": [1, 0, 1],
		"fields": {"terrain": ["INDOORS"]}, "exits": {}})
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var seen := BuildingIndex.Seen.new(1, "lane", map)
	check(not seen.shows(map.layout, "loft"), "a room nobody knows takes no roof off the house under it")
	policy.visit("loft")
	check(seen.shows(map.layout, "loft"), "a known one does")
	policy.configure(map, {}, false)
	check_eq(seen.shows(map.layout, "loft"), BuildingIndex.Seen.new(1, "lane").shows(map.layout, "loft"), "with Discovery off as before")

func front_doors() -> void:
	for hinge: String in ["a", "b"]:
		for hidden: bool in [false, true]:
			var row := way_row("covered" if hidden else "", "covered" if hidden else "")
			row["leaf"]["hinge"] = hinge
			var map := house_town(row)
			var policy := DiscoveryPolicy.of(map)
			policy.configure(map, {}, true)
			policy.visit("lane")
			indexed(map)
			var said := "a %s door hung on the %s" % ["hidden" if hidden else "plain", "house's side" if hinge == "a" else "street's side"]
			check_eq(HouseFronts.ways_shown(map, "home").size(), 1 if hinge == "a" and not hidden else 0, said + ": whether the unknown house hangs it")
			policy.learn("lane", "south")
			check_eq(HouseFronts.ways_shown(map, "home").size(), 1 if hinge == "a" else 0, said + ": found from the street")
