# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

const HOUSE: Array[String] = ["home", "annex"]
const WayFixture = preload("res://tests/way_fixture.gd")

class HungFronts extends HouseFronts:
	var doors_heard: Node = null
	var stand_in: ArrayMesh = null
	var filled: int = 0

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
	map.derived_set(BuildingIndex.PLANS, &"current", {"owners": {"home": "home", "annex": "home"}, "crowns": {"home": {"rooms": HOUSE}},
		"sights": {"home": ["home", "annex", "lane"]}, "finishes": {"home": finish, "annex": finish}})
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
		ShellFacts.WIDE: false, ShellFacts.DOOR: false, ShellFacts.ENTRY: {"label": kit}, ShellFacts.FACES: 3, ShellFacts.AWAY: false}

func sides_in_their_places() -> void:
	for parted: Array in [[0], [2], [0, 1, 2, 3]]:
		var view := MapRoomView.new()
		view.shell_facts = ShellFacts.new()
		for side: int in Grid.SIDES.size():
			var told := told_side(Grid.SIDES[side])
			view.shell_facts.sides.append(told.merged({ShellFacts.SEGMENTED: false}) if side not in parted else {ShellFacts.SEGMENTED: true,
				ShellFacts.PIECES: [told_side("wall"), told], ShellFacts.SUMMARY: told, ShellFacts.OPENED: false, ShellFacts.WITH_DOOR: false})
		view.take_sides()
		check_eq(view.side_kits, Grid.SIDES, "sides %s in parts: each side has its own kit" % [parted])
		check_eq(view.door_entries.map(func(entry: Dictionary) -> String: return entry["label"]), Array(Grid.SIDES), "sides %s in parts: and its own door" % [parted])
		check_eq([view.door_faces.size(), view.cave_sides.size(), view.doors_away.size()], [4, 4, 4], "sides %s in parts: none is missing" % [parted])
		view.free()

func window_over(map: MapCatalogue) -> MapWindow:
	var window := MapWindow.new()
	root.add_child(window)
	window.set_process(false)
	window.catalogue = map
	window.overlay = MapOverlay.new()
	window.buildings = indexed(map)
	window.current = "lane"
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

func life_of_a_front() -> void:
	var map := house_town(way_row("covered", "covered"))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("lane")
	var window := window_over(map)
	var fronts := window.house_fronts as HungFronts
	var heard := WayFixture.FakeDoors.new()
	fronts.doors_heard = heard
	window.look_far(4)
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
	window.look_far(4)
	fronts.step()
	check(fronts.fronts.is_empty() and window.far_rooms.has("home") and window.far_houses.is_empty(), "left behind, it is a known room like any other")
	policy.configure(map, {}, true)
	policy.visit("lane")
	policy.learn("lane", "south")
	window.look_far(4)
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
	window.look_far(4)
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
	window.look_far(4)
	roofed(window)
	fronts.step()
	check_eq(fronts.filled, 2, "a leaf that stays a stand-in after its model was read is built again once and no more")
	check_eq(fronts.get_child_count(), 1, "and one front stands")
	window.free()
