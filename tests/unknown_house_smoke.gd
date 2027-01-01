# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

const HOUSE: Array[String] = ["home", "annex"]
const WayFixture = preload("res://tests/way_fixture.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

class HungFronts extends HouseFronts:
	var doors_heard: Node = null
	var stand_in: ArrayMesh = null
	var filled: int = 0
	var followed: int = 0

	func follow() -> void:
		followed += 1
		super.follow()

	func fill(front: MapRoomView, room: String, ways: PackedStringArray) -> void:
		filled += 1
		front.id = room
		var holder := Node3D.new()
		holder.name = WayObject.HOLDER
		front.add_child(holder)
		for listed: String in ways:
			var way := WayObject.make(WayRecords.sides(attached.catalogue)[listed.get_slice(" ", 0)], listed.get_slice(" ", 1))
			holder.add_child(way)
			way.follow(attached.catalogue, doors_heard, DiscoveryPolicy.of(attached.catalogue))
		if stand_in != null:
			var piece := MeshInstance3D.new()
			piece.mesh = stand_in
			front.add_child(piece)

func run() -> void:
	taken_unknown()
	seen_from_beside()
	edges_shown()
	inside_unknown()
	half_known()
	upper_rooms_unknown()
	front_doors()
	followed_by_what_is_learnt()
	told_from_afar()
	ground_under_a_nested_house()
	no_label_of_the_unknown()
	sides_in_their_places()
	life_of_a_front()
	model_that_never_comes()
	still_while_walls_fade()
	real_fronts()
	stands_from_beside_a_corner_and_across_a_street()
	a_house_on_the_slope_above_the_street()
	houses_of_every_kind()
	a_place_of_its_own()
	secret_houses()
	a_secret_house_is_found()
	the_house_beside_a_secret_one()
	houses_are_asked_once()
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
	var kept := {"crowns": {"home": {"rooms": ["home"]}}, "houses": {"home": ["home"]}, "sights": {"home": ["home", "lane", "yard"]},
		"heard": BuildingIndex.houses_by_room({"home": ["home", "lane", "yard"]})}
	var current: Dictionary = map.derived_get(BuildingIndex.PLANS, &"current")
	current.merge(kept)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	var off := panel_of(map)
	var pieces_off := side_of(map)
	policy.configure(map, {}, true)
	var before := built(map)
	policy.visit("lane")
	check(BuildingIndex.outside_only(map, "home") and not SideKitDraw.outdated(before, map), "a house that comes to stand builds no wall again")
	before.free()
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
	map.derived_set(BuildingIndex.PLANS, &"current", {"owners": {"home": "home", "annex": "home"}, "crowns": {"home": {"rooms": HOUSE}}, "houses": {"home": HOUSE},
		"sights": {"home": ["home", "annex", "lane"]}, "heard": BuildingIndex.houses_by_room({"home": ["home", "annex", "lane"]}), "finishes": {"home": finish, "annex": finish}})
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	var houses := BuildingIndex.standing(map)
	check(BuildingIndex.outer_edge_stands(houses, "annex", "yard"), "the outer wall of an unknown room stands")
	check(BuildingIndex.outer_edge_stands(houses, "annex", ""), "also where nothing lies beyond it")
	check(not BuildingIndex.outer_edge_stands(houses, "home", "annex"), "the wall between two unknown rooms is not shown")
	check(not BuildingIndex.outer_edge_stands(houses, "lane", "yard"), "nor one between two rooms of no house")
	policy.visit("home")
	check(BuildingIndex.outside_only(map, "annex"), "with one room known the other stands for its outside alone")
	var told := HouseWays.finishes_on(map, "home:east|annex:west", BuildingIndex.resolved(map, "finishes"))
	check_eq(told["home"], finish, "the known room keeps its lining")
	check_eq(told["annex"]["lining"], "stone", "the unknown one shows no lining")
	check_eq(told["annex"]["wainscot"], 0.0, "and no boards")
	policy.configure(map, {}, false)
	check(is_same(HouseWays.finishes_on(map, "home:east|annex:west", BuildingIndex.resolved(map, "finishes")), BuildingIndex.resolved(map, "finishes")),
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

func followed_by_what_is_learnt() -> void:
	var map := house_town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	indexed(map)
	var none := map.houses_standing()
	check(none.is_empty() and is_same(none, map.houses_standing()), "nothing learnt, the same answer is handed out")
	policy.seen = {"yard": true}
	policy.sight_revision += 1
	var sighted := map.houses_standing()
	check(sighted.has("home") and none.is_empty(), "a room beside it in sight, the house stands, and an answer held before does not change")
	check(is_same(sighted, map.houses_standing()), "and that is asked once")
	policy.seen = {}
	policy.sight_revision += 1
	check(not map.houses_standing().has("home"), "out of sight and never entered, it stands no more")
	policy.visit("lane")
	policy.seen = {"yard": true}
	policy.sight_revision += 1
	policy.seen = {}
	policy.sight_revision += 1
	check(map.houses_standing().has("home"), "a room that was entered keeps it standing")
	policy.configure(map, {}, true)
	check(map.houses_standing().is_empty(), "another profile knows nothing")
	policy.configure(map, {}, false)
	check(map.houses_standing().is_empty(), "with Discovery off nothing is asked")

func told_from_afar() -> void:
	var row := way_row("covered", "")
	row["faces"]["a"]["far"] = "mill"
	row["faces"]["b"]["room"] = "mill"
	var map := house_town(row)
	DiscoveryPolicy.of(map).configure(map, {}, true)
	indexed(map)
	check_eq(BuildingIndex.houses_seen_from(map, ["mill"]), ["home"] as Array[String], "a visit to the far end of a way tells the walls of the house to follow")
	DiscoveryPolicy.of(map).visit("mill")
	check(not BuildingIndex.outside_stands(map, "home"), "but the house stands only from beside it")
	for kind: String in ["two faces", "one face"]:
		var told := way_row("covered", "")
		if kind == "two faces":
			told["faces"]["a"]["far"] = "mill"
			told["faces"]["b"]["room"] = "mill"
		else:
			told["key"] = "home:north|"
			told["faces"]["a"]["far"] = "mill"
			told["faces"].erase("b")
		var town_map := town(told)
		var file := WayRecords.new()
		file.found = true
		file.side_rows = {told["key"]: told}
		town_map.set_meta(&"way_records", file)
		var current: Dictionary = town_map.derived_get(BuildingIndex.PLANS, &"current")
		var near := {"home": ["home", "lane", "yard"]}
		current.merge({"crowns": {"home": {"rooms": ["home"]}}, "houses": {"home": ["home"]}, "sights": near})
		var index := BuildingIndex.new()
		index.catalogue = town_map
		current["heard"] = index.heard(current["houses"], near)
		var policy := DiscoveryPolicy.of(town_map)
		policy.configure(town_map, {}, true)
		var draw := SideDraw.new()
		draw.catalogue = town_map
		draw.pieces = PlotSides.new()
		var tile := built(town_map)
		tile.set_meta(&"side_posed", {"edges": PackedInt32Array()})
		draw.add_child(tile)
		draw.built[HOME_TILE] = tile
		draw.masks[HOME_TILE] = PackedByteArray()
		draw.follow_discovery()
		var before := SideKitDraw.side_state(town_map, DOOR_EDGE)
		policy.visit("mill")
		var changed := SideKitDraw.side_state(town_map, DOOR_EDGE) != before
		draw.follow_discovery()
		check_eq(changed, kind == "two faces", "%s: the far end shows the door only where it has a face of the way" % kind)
		check_eq(draw.outdated_tiles.has(HOME_TILE), changed, "%s: the wall is built again exactly when that visit changes it" % kind)
		policy.learn("home", "north")
		draw.follow_discovery()
		check(draw.outdated_tiles.has(HOME_TILE), "%s: found, the wall is built again" % kind)
		draw.free()

func ground_under_a_nested_house() -> void:
	var map := house_town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	indexed(map)
	var cut: Array[Array] = []
	for visited: bool in [false, true]:
		if visited:
			policy.visit("home")
		var space := LocalSpaceRoot.new()
		space.catalogue = map
		space.display = "miniature"
		space.wanted = ["home"]
		space.want_drawn()
		check_eq(space.wanted.is_empty(), not visited, "only a known room is built")
		cut.append(space.ground_holes(Transform3D.IDENTITY))
		space.free()
	check_eq(cut[0].size(), 1, "the ground is cut under a house whose outside stands")
	check_eq(cut[0], cut[1], "and the first visit cuts nothing else")

func no_label_of_the_unknown() -> void:
	var map := house_town(way_row("", ""))
	var policy := DiscoveryPolicy.of(map)
	for said: String in ["off", "unknown", "known"]:
		policy.configure(map, {}, said != "off")
		policy.visit("lane")
		if said == "known":
			policy.visit("home")
		var view := MapRoomView.new()
		for side: int in Grid.SIDES.size():
			view.door_entries.append({"label": "oakdoor"})
		var way := hung(map, "a")
		way.labelled(view)
		check_eq(way.label == null, said == "unknown", "the door's name, its room %s" % said)
		way.get_parent().free()
		view.free()

func told_side(kit: String) -> Dictionary:
	return {ShellFacts.KIND: "none", ShellFacts.CAVE: "", ShellFacts.KIT: kit, ShellFacts.OPENING: false, ShellFacts.MOUTH: false, ShellFacts.BUILDING: false,
		ShellFacts.WIDE: false, ShellFacts.DOOR: false, ShellFacts.ENTRY: {"label": kit}, ShellFacts.FACES: 3, ShellFacts.AWAY: false,
		ShellFacts.NOBODY: false}

func sides_in_their_places() -> void:
	for parted: Array in [[0], [2], [0, 1, 2, 3]]:
		var view := MapRoomView.new()
		view.shell_facts = RoomWalls.new()
		for side: int in Grid.SIDES.size():
			var told := told_side(Grid.SIDES[side])
			view.shell_facts.sides.append(told.merged({ShellFacts.SEGMENTED: false}) if side not in parted else {ShellFacts.SEGMENTED: true,
				ShellFacts.PIECES: [told_side("wall"), told], ShellFacts.SUMMARY: told, ShellFacts.OPENED: false, ShellFacts.WITH_DOOR: false, ShellFacts.NOBODY: false})
		view.take_sides()
		check_eq(view.side_kits, Grid.SIDES, "sides %s in parts: each side has its own kit" % [parted])
		check_eq(view.door_entries.map(func(entry: Dictionary) -> String: return entry["label"]), Array(Grid.SIDES), "sides %s in parts: and its own door" % [parted])
		check_eq([view.door_faces.size(), view.cave_sides.size(), view.doors_away.size()], [4, 4, 4], "sides %s in parts: none is missing" % [parted])
		view.free()

func window_on(map: MapCatalogue, overlay: MapOverlay, buildings: BuildingIndex, current: String) -> MapWindow:
	var window := MapWindow.new()
	root.add_child(window)
	window.set_process(false)
	window.catalogue = map
	window.overlay = overlay
	window.buildings = buildings
	window.current = current
	return window

func window_over(map: MapCatalogue) -> MapWindow:
	var window := window_on(map, MapOverlay.new(), indexed(map), "lane")
	window.remove_child(window.house_fronts)
	window.house_fronts.free()
	window.house_fronts = HungFronts.new()
	window.house_fronts.attach(window)
	window.add_child(window.house_fronts)
	return window

func roofed(window: MapWindow) -> MapRoof:
	var roof := MapRoof.new()
	roof.rooms = ["home"]
	window.add_child(roof)
	window.roofing.roofs["home"] = roof
	window.roofing.roof_changes += 1
	return roof

func look_round(window: MapWindow) -> void:
	window.far_walk.begin(window, 4, window.walled_rooms)
	window.far_walk.step()
	window.take_far()

func life_of_a_front() -> void:
	var map := house_town(way_row("covered", "covered"))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	var window := window_over(map)
	var fronts := window.house_fronts as HungFronts
	var heard := WayFixture.FakeDoors.new()
	fronts.doors_heard = heard
	look_round(window)
	check(window.far_rooms.has("lane") and window.far_houses.has("home") and window.near_houses.has("home") and not window.far_houses.has("yard"),
		"the look round finds the known street and the unknown house")
	var roof := roofed(window)
	fronts.step()
	check(fronts.fronts.is_empty(), "a hidden door hangs nothing")
	policy.learn("lane", "south")
	fronts.step()
	check(fronts.fronts.has("home"), "found from the street, the front door hangs")
	if not fronts.fronts.has("home"):
		return
	var front := fronts.fronts["home"]
	check(front.transform.is_equal_approx(window.placement("home")) and front.visible, "where the room's own view would stand")
	fronts.step()
	check_eq(fronts.filled, 1, "nothing changed, nothing is built again")
	var way := WayObject.of_view(front)[0]
	heard.open(heard.key_of(map, "lane"), "south", true)
	check(way.stands_open(), "it opens")
	heard.open(heard.key_of(map, "lane"), "south", false)
	check(not way.stands_open(), "and shuts")
	roof.faded = true
	fronts.step()
	check(not front.visible, "it goes with the roof before the camera")
	roof.faded = false
	fronts.step()
	check(front.visible, "and comes back")
	window.origin += Vector3i(2, 0, 0)
	fronts.look_again()
	fronts.step()
	check(is_same(fronts.fronts["home"], front) and front.transform.is_equal_approx(window.placement("home")), "the house drawn elsewhere, the same door moves with it")
	map.layout.frames.spaces[&"inner"] = {"parent": MapLayout.WORLD, "transform": Transform3D(Basis.IDENTITY, Vector3(48.0, 0.0, 16.0))}
	map.layout.frames.frame_of["home"] = &"inner"
	fronts.look_again()
	fronts.step()
	check(front.transform.is_equal_approx(window.placement("home")), "in a nested space it stands where the shown frame has the room")
	check(not front.transform.is_equal_approx(RectIndex.room_transform(map.layout, "home", &"inner", window.origin)), "which is not its place in the inner frame")
	map.layout.frames.frame_of.erase("home")
	map.layout.frames.spaces.erase(&"inner")
	window.desired = ["home", "lane"]
	policy.visit("home")
	fronts.step()
	check(fronts.fronts.has("home"), "entered, the door stays until the room's own view is there")
	var view := MapRoomView.new()
	window.add_child(view)
	window.show_view("home", view)
	check(fronts.fronts.is_empty() and front.get_parent() == null, "and is gone the moment that view stands")
	fronts.look_again()
	fronts.step()
	check(fronts.fronts.is_empty(), "a room with a view has no front")
	window.erase_view("home")
	look_round(window)
	fronts.step()
	check(fronts.fronts.is_empty() and window.far_rooms.has("home") and window.far_houses.is_empty(), "left behind, it is a known room like any other")
	policy.configure(map, {}, true)
	policy.visit("lane")
	policy.learn("lane", "south")
	look_round(window)
	fronts.step()
	check(fronts.fronts.has("home"), "for another profile it hangs again")
	window.roofing.roofs.clear()
	window.roofing.roof_changes += 1
	fronts.step()
	check(fronts.fronts.is_empty(), "with its roof gone the door goes")
	window.roofing.roofs["home"] = roof
	window.roofing.roof_changes += 1
	fronts.step()
	fronts.clear()
	check(fronts.fronts.is_empty(), "another frame starts without fronts")
	policy.configure(map, {}, false)
	look_round(window)
	fronts.step()
	check(fronts.fronts.is_empty() and window.far_houses.is_empty(), "with Discovery off there is none")
	window.free()
	heard.free()

func model_that_never_comes() -> void:
	var map := house_town(way_row("", ""))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	var window := window_over(map)
	var fronts := window.house_fronts as HungFronts
	fronts.stand_in = ArrayMesh.new()
	ModelMeshes.mark(fronts.stand_in, PackedStringArray(["res://tests/test_support.gd"]))
	look_round(window)
	roofed(window)
	fronts.step()
	check_eq(fronts.filled, 2, "a leaf that stays a stand-in after its model was read is built again once and no more")
	check_eq(fronts.get_child_count(), 1, "and one front stands")
	window.free()

func still_while_walls_fade() -> void:
	var map := house_town(way_row("", ""))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	var window := window_over(map)
	var fronts := window.house_fronts as HungFronts
	look_round(window)
	roofed(window)
	fronts.step()
	check(fronts.fronts.has("home") and fronts.followed == 1, "the front hangs after one look over the houses")
	if fronts.fronts.has("home"):
		for faded: bool in [true, false, true]:
			if faded:
				window.wall_fade.kit_faded_rooms["home"] = 1
			else:
				window.wall_fade.kit_faded_rooms.erase("home")
			window.wall_fade.kit_walls_changed()
			fronts.step()
			check_eq(fronts.fronts["home"].visible, not faded, "its wall %s, the front goes with it" % ("faded" if faded else "back"))
	check_eq(fronts.followed, 1, "and no house is looked over again for a wall that fades")
	window.roofing.lids_changed()
	fronts.step()
	check_eq(fronts.followed, 2, "a change of the lids is looked at")
	window.free()

func hang_door(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "oakdoor", "outgoing": [target]})

func baked_street(overlay: MapOverlay) -> MapCatalogue:
	var map := MapCatalogue.new()
	for x: int in 5:
		var exits := {}
		if x > 0:
			exits["west"] = str(x)
		if x < 4:
			exits["east"] = str(x + 2)
		LayoutOrder.add_room(map, str(x + 1), Vector3i(x, 0, 0), "CITY", exits, {"sundeath": "SUNDEATH"})
	LayoutOrder.add_room(map, "10", Vector3i(0, 1, 0), "INDOORS", {}, {"sundeath": "NO_SUNDEATH"})
	LayoutOrder.add_room(map, "20", Vector3i(40, 40, 0), "INDOORS", {}, {"sundeath": "NO_SUNDEATH"})
	for pair: Array in [["10", "1"], ["20", "4"]]:
		hang_door(map, str(pair[0]), "south", str(pair[1]))
		hang_door(map, str(pair[1]), "north", str(pair[0]))
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"cottage:test": {"rooms": ["20"], "front": "4 north", "origin": "hand", "display": "miniature"}}), null,
		{"10": {"at": [0.5, 1, 0], "size": {"cells": [0.5, 1]}}})
	bake_made_up(map, overlay)
	return map

func real_fronts() -> void:
	var overlay := MapOverlay.new()
	var map := baked_street(overlay)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var index := BuildingIndex.new()
	index.configure(map)
	var streets: Dictionary[String, String] = {"10": "1", "20": "4"}
	var plans := {"owners": {}, "crowns": {}, "houses": {}, "homes": {}, "sights": {}}
	for house: String in streets:
		policy.visit(streets[house])
		policy.learn(streets[house], "north")
		plans["owners"][house] = house
		plans["crowns"][house] = {"rooms": [house], "offsets": [[0.0, 0.0]], "size": [0.5, 1.0] if house == "10" else [1.0, 1.0]}
		plans["houses"][house] = [house]
		plans["homes"][house] = house
		plans["sights"][house] = [house, streets[house]]
		for pair: Array in WayRecords.sides_of(map, house):
			WayRecords.sides(map)[pair[0]]["leaf"]["hinge"] = pair[1]
	plans["heard"] = BuildingIndex.houses_by_room(plans["sights"])
	map.derived_set(BuildingIndex.PLANS, &"current", plans)
	var window := window_on(map, overlay, index, "1")
	var space := LocalSpaceRoot.new()
	window.local_spaces.space_roots[map.layout.space_of("20")] = space
	var lids: Dictionary[String, MapRoof] = {}
	for house: String in streets:
		window.far_houses[house] = true
		var lid := MapRoof.new()
		lid.rooms.assign([house])
		lids[house] = lid
	window.add_child(lids["10"])
	window.roofing.roofs[index.key_of("10")] = lids["10"]
	space.add_child(lids["20"])
	space.roofs["20"] = lids["20"]
	window.roofing.lids_changed()
	var fronts := window.house_fronts
	fronts.step()
	var south := Grid.SIDES.find("south")
	for house: String in streets:
		var said := "a plot house of half a cell" if house == "10" else "a house in a miniature space"
		var front: MapRoomView = fronts.fronts.get(house)
		check(front != null and WayObject.of_view(front).size() == 1, said + ": its front door hangs")
		if front == null or WayObject.of_view(front).is_empty():
			continue
		check_eq(front.miniature, house == "20", said + ": built as its room is")
		if house == "10":
			check(bool(front.shell_facts.sides[south][ShellFacts.SEGMENTED]), said + ": its side to the street is in parts")
		check_eq(front.door_entries.size(), 4, said + ": every side has its place")
		check_eq(str(front.door_entries[south].get("label", "")), "oakdoor", said + ": the baked entry of the street side has the door's name")
		check(WayObject.of_view(front)[0].label == null, said + ": its door has no label while the room is unknown")
		var street := MapRoomView.new()
		street.id = streets[house]
		window.add_child(street)
		window.views[street.id] = street
		for shown: bool in [false, true]:
			window.details_shown = shown
			fronts.step()
			check_eq(front.visible, shown, said + ": put away and shown with the details")
			var pointed: Array[MeshInstance3D] = WayLid.door_parts(street, "north")
			check_eq(not pointed.is_empty() and pointed.all(front.is_ancestor_of), shown, said + ": from the street the pointer finds its door only while it is shown")
			lids[house].faded = shown
			fronts.step()
			check(not front.visible, said + ": out of sight with its roof")
			lids[house].faded = false
			fronts.step()
			check_eq(front.visible, shown, said + ": and back with it")
		window.views.erase(street.id)
		window.remove_child(street)
		street.free()
		fronts.clear()
		fronts.step()
		front = fronts.fronts.get(house)
		check(front != null and front.transform.is_equal_approx(window.placement(house)), said + ": the frame put away and shown again, the front stands where the room's view would")
		if front == null or WayObject.of_view(front).is_empty():
			continue
		policy.visit(house)
		var way := WayObject.of_view(front)[0]
		way.refresh()
		check(way.label != null, said + ": once the room is known the label comes")
	window.local_spaces.space_roots.clear()
	window.free()
	space.free()

func town_of(rooms: Dictionary[String, Vector3i], roofed_rooms: Array[String], clusters: Dictionary) -> MapCatalogue:
	var map := MapCatalogue.new()
	var skies := {}
	for id: String in rooms:
		var under := roofed_rooms.has(id)
		LayoutOrder.add_room(map, id, rooms[id], "INDOORS" if under else "CITY", {}, {})
		skies[id] = {"sky": BakedRooms.ROOFED if under else BakedRooms.OPEN}
	BakedFixture.room_rows(map, skies)
	var ways := WayRecords.new()
	ways.found = true
	map.set_meta(&"way_records", ways)
	var keys := {}
	var held := {}
	for key: String in clusters:
		var members := TypedRead.arr(TypedRead.dict(clusters, key), "rooms")
		var cells: Array[Vector3i] = []
		var capped: Array[bool] = []
		for room: String in members:
			keys[room] = key
			cells.append(rooms[room])
			capped.append(false)
		held[key] = {"anchor": members[0], "rooms": members, "cells": cells, "capped": capped, "roof": TypedRead.dict(TypedRead.dict(clusters, key), "roof")}
	map.layout.buildings = {"keys": keys, "clusters": held}
	return map

func stands_when_known(map: MapCatalogue, room: String, house: String) -> bool:
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit(room)
	return BuildingIndex.outside_only(map, house)

func stands_from_beside_a_corner_and_across_a_street() -> void:
	var rooms: Dictionary[String, Vector3i] = {"house": Vector3i(0, 0, 0), "street": Vector3i(0, 1, 0), "corner": Vector3i(1, 1, 0), "across": Vector3i(0, 2, 0),
		"slant": Vector3i(1, 2, 0), "far": Vector3i(0, 3, 0), "shop": Vector3i(0, -1, 0), "back": Vector3i(0, -2, 0), "above": Vector3i(0, 1, 1)}
	var map := town_of(rooms, ["house", "shop"], {"house": {"rooms": ["house"]}, "shop": {"rooms": ["shop"]}})
	BuildingIndex.new().configure(map)
	for asked: Array in [["street", true, "beside it"], ["corner", true, "at its corner"], ["across", true, "across one street"], ["slant", true, "across one street at a slant"],
			["shop", true, "in the next house"], ["far", false, "three cells away"], ["back", false, "behind another house"], ["above", false, "a storey higher"]]:
		check_eq(stands_when_known(map, str(asked[0]), "house"), asked[1], "a known room %s: whether the house stands" % asked[2])
	check(not map.drawn("house"), "its room stays unknown")

func a_house_on_the_slope_above_the_street() -> void:
	var rooms: Dictionary[String, Vector3i] = {"house": Vector3i(0, 0, 0), "street": Vector3i(0, 1, 0), "loft": Vector3i(0, 1, 1)}
	var map := town_of(rooms, ["house"], {"house": {"rooms": ["house"]}})
	map.layout.lifted.lifts["house"] = Grid.LEVEL_HEIGHT
	BuildingIndex.new().configure(map)
	check(stands_when_known(map, "street", "house"), "a known street below a house one hill step up: the house stands")
	var below := town_of(rooms, ["house"], {"house": {"rooms": ["house"]}})
	below.layout.lifted.lifts["street"] = Grid.LEVEL_HEIGHT
	BuildingIndex.new().configure(below)
	check(not stands_when_known(below, "street", "house"), "a known room on the height above a house one hill step down: that house stays unknown")
	check(not stands_when_known(map, "loft", "house"), "a known room a storey up over the slope: the house stays unknown")

func houses_of_every_kind() -> void:
	var fornost := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.FORNOST_PATH)), "crowns")
	var single := fornost.keys().filter(func(id: String) -> bool: return TypedRead.arr(TypedRead.dict(fornost, id), "rooms").size() == 1)
	var kinds: Dictionary[String, Array] = {"a house under a plain lid": ["house", {}, true], "a house that is one whole model": ["house", {"model_over": true}, true],
		"a stone house of Fornost": [str(single.front()), {}, true], "a lid without walls": ["house", {"unwalled": true}, false]}
	for said: String in kinds:
		var id := str(kinds[said][0])
		var map := town_of({id: Vector3i(0, 0, 0), "street": Vector3i(0, 1, 0)}, [id], {id: {"rooms": [id], "roof": kinds[said][1]}})
		var index := BuildingIndex.new()
		index.configure(map)
		check_eq(stands_when_known(map, "street", id), kinds[said][2], "%s: whether it stands from the street" % said)
		check_eq(index.key_of(id), id if kinds[said][2] else "", "%s: and has its roof" % said)
	var hall := town_of({"hall": Vector3i(0, 0, 0), "den": Vector3i(1, 0, 0), "street": Vector3i(1, 1, 0)}, ["hall", "den"], {"hall": {"rooms": ["hall"]}, "den": {"rooms": ["den"]}})
	BuildingIndex.new().configure(hall)
	check(stands_when_known(hall, "street", "hall"), "a house that meets the street at a corner alone stands too")

func a_place_of_its_own() -> void:
	var map := baked_street(MapOverlay.new())
	map.layout.buildings = {"keys": {"20": "20"}, "clusters": {}}
	var space := map.layout.space_of("20")
	var policy := DiscoveryPolicy.of(map)
	for hidden: bool in [false, true]:
		for face: Dictionary in TypedRead.dict(WayRecords.side_row(map, "4", "north"), "faces").values():
			face["secret"] = hidden
		for asked: Array in [["4", true, "before its door"], ["5", true, "at its corner"], ["2", true, "one street cell further"], ["1", false, "beyond that"]]:
			policy.configure(map, {}, true)
			policy.visit(str(asked[0]))
			check_eq(policy.space_drawn(map, space), asked[1] and not hidden, "a known room %s, its way in %s: whether the house stands" % [asked[2], "hidden" if hidden else "ordinary"])
			check(not map.drawn("20"), "its room stays unknown")
		policy.visit("5")
		policy.learn("4", "north")
		check(policy.space_drawn(map, space), "and found it stands")

class CacheSides extends SidePieces:
	func _init() -> void:
		loaded = true
		edges = ["hall:east|cache:west", "cache:north|street:south"]
		edge_index = {edges[0]: 0, edges[1]: 1}
		closed = PackedByteArray([1, 1])
		room_a = PackedStringArray(["hall", "cache"])
		room_b = PackedStringArray(["cache", "street"])
		_lit.resize(2)

func led(from: String, to: String, sides: Array[String], hidden: Array[String]) -> Dictionary:
	return {"key": "%s:%s|%s:%s" % [from, sides[0], to, sides[1]], "kind": "door", "faces": {"a": face(from, to, 8.0, sides[0], hidden[0]), "b": face(to, from, -8.0, sides[1], hidden[1])}}

func cache_town(rows: Array[Dictionary]) -> MapCatalogue:
	var map := town_of({"hall": Vector3i(0, 0, 0), "cache": Vector3i(1, 0, 0), "street": Vector3i(1, 1, 0), "lane": Vector3i(0, 1, 0)}, ["hall", "cache"],
		{"hall": {"rooms": ["hall"]}, "cache": {"rooms": ["cache"]}})
	var file := WayRecords.new()
	file.found = true
	for row: Dictionary in rows + ([led("hall", "lane", ["north", "south"], ["", ""])] as Array[Dictionary]):
		file.side_rows[row["key"]] = row
	map.set_meta(&"way_records", file)
	return map

func secret_houses() -> void:
	for case: Dictionary in TypedRead.arr_of(JsonFile.fixed("res://tests/secret_house_cases.json")):
		var said := TypedRead.text(case, "said")
		var rows: Array[Dictionary] = []
		for way: Array in TypedRead.arr(case, "ways"):
			rows.append(led(str(way[0]), str(way[3]), [str(way[1]), str(way[4])], [str(way[2]), str(way[5])]))
		var map := cache_town(rows)
		if case.has("stair"):
			map.room_table.set_exit("cache", "down", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [case["stair"]]})
		var policy := DiscoveryPolicy.of(map)
		var index := BuildingIndex.new()
		index.configure(map)
		var stands := not TypedRead.flag(case, "secret")
		for from: Array in [["street"], ["hall"], ["street", "hall"]]:
			policy.configure(map, {}, true)
			for room: String in from:
				policy.visit(room)
			var pieces := CacheSides.new()
			var where := "%s, seen from %s" % [said, " and ".join(from)]
			check_eq(BuildingIndex.outside_stands(map, "cache"), stands, where + ": whether the house stands")
			check_eq(index.key_of("cache"), "cache" if stands else "", where + ": and has its roof")
			check_eq(pieces.lit(1, map), stands, where + ": its wall to the street")
			check(pieces.lit(0, map), where + ": the hall keeps the wall between them")
			check_eq(HouseReach.rooms_away(map).has("cache"), not stands, where + ": whether it is away")
			check(not map.drawn("cache"), where + ": its room stays unknown")
		if not rows.is_empty() and TypedRead.text(rows[0]["faces"]["a"], "room") == "street":
			check(map.side_concealed(rows[0]), said + ": the hidden way stays closed on a house that stands")

func a_secret_house_is_found() -> void:
	var secret := cache_town([led("hall", "cache", ["east", "west"], ["covered", "covered"])])
	var policy := DiscoveryPolicy.of(secret)
	var index := BuildingIndex.new()
	index.configure(secret)
	policy.configure(secret, {}, true)
	policy.visit("street")
	policy.visit("hall")
	check(not BuildingIndex.outside_stands(secret, "cache"), "nobody has found the way")
	policy.learn("hall", "east")
	check(BuildingIndex.outside_only(secret, "cache") and index.key_of("cache") == "cache" and CacheSides.new().lit(1, secret), "found from the hall, the house stands with roof and walls")
	policy.configure(secret, {}, true)
	policy.visit("street")
	check(not BuildingIndex.outside_stands(secret, "cache"), "another profile has not found it")
	policy.visit("cache")
	check(BuildingIndex.outside_stands(secret, "cache") and CacheSides.new().lit(1, secret), "whoever was inside sees it, whatever way led there")
	policy.configure(secret, {}, false)
	check(index.key_of("cache") == "cache" and HouseReach.rooms_away(secret).is_empty() and CacheSides.new().lit(1, secret), "with Discovery off nothing is away")

func the_house_beside_a_secret_one() -> void:
	var map := cache_town([led("hall", "cache", ["east", "west"], ["covered", "covered"])])
	var roofs := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "roofs")
	roofs["hall"] = {"frame": str(map.layout.frame_of("hall")), "size": [1.0, 1.0], "beside": {}, "block": "up to the wall", "alone": [{"without": ["cache"], "block": "as if alone"}]}
	BuildingIndex.new().configure(map)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("hall")
	var before := HouseKitRoofs.seen_as(map, ["hall"])
	check_eq(HouseKitRoofs.known_plan(map, "hall").get("block"), "as if alone", "the secret house away, the roof beside it does not stop at it")
	policy.learn("hall", "east")
	check_eq(HouseKitRoofs.known_plan(map, "hall").get("block"), "up to the wall", "found, it stops at the wall")
	check(HouseKitRoofs.seen_as(map, ["hall"]) != before, "and that roof is built again")
	policy.configure(map, {}, false)
	check_eq(HouseKitRoofs.known_plan(map, "hall").get("block"), "up to the wall", "with Discovery off as found")
	roofs.erase("hall")

func houses_are_asked_once() -> void:
	var map := cache_town([])
	HouseReach.read_ahead(map, {})
	check(map.derived_get(BuildingIndex.PLANS, &"current") == null, "reading ahead puts no plan in use")
	BuildingIndex.new().configure(map)
	var first := BuildingIndex.resolved(map, "houses")
	var near := HouseReach.places(map)
	check(first.has("cache"), "the houses are there")
	BuildingIndex.new().configure(map)
	check(is_same(BuildingIndex.resolved(map, "houses"), first) and is_same(HouseReach.places(map), near), "plans set up again take the same table")
	map.layout.version += 1
	BuildingIndex.new().configure(map)
	check(not is_same(BuildingIndex.resolved(map, "houses"), first) and not is_same(HouseReach.places(map), near), "a layout laid anew is asked again")
