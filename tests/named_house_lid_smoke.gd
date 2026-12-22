# tier: fast
extends "res://tests/test_support.gd"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_realised_model_follows_its_room()
	_named_house_keeps_its_proportions()
	_named_house_fits_inside_its_box()
	_named_house_model_stands_inside_its_drawn_room()
	_a_hill_house_wears_turf_only_where_no_land_lies_under_it()
	end_test(0)

func _layout() -> MapLayout:
	var catalogue := MapCatalogue.new()
	catalogue.rooms["7"] = {"name": "7", "fields": {"terrain": ["INDOORS"]}, "map_position_enu": [4, 0, 0], "exits": {}}
	var layout := MapLayout.new(catalogue)
	layout.places.local["7"] = Vector3i(4, 0, 0)
	layout.rects.sizes["7"] = Vector2(1.0, 0.5)
	layout.take_grounds({"7": {}})
	return layout

func _cluster(roof: Dictionary) -> Dictionary:
	return {"anchor": "7", "rooms": ["7"], "cells": [Vector3i(4, 0, 0)], "roof": roof}

func _realised_model_follows_its_room() -> void:
	var layout := _layout()
	var frame := layout.frame_of("7")
	layout.rects.authored["7"] = {"cell": Vector3i(4, 0, 0), "centre": Vector2(4, 0.25), "size": Vector2(1, 0.5)}
	layout.rects.realised["7"] = frame
	layout.rects.centres["7"] = Vector2(7.5, -2.25)
	layout.rects.sizes["7"] = Vector2(0.5, 0.25)
	var from := Vector3i(2, 1, 0)
	var placed := LidPlacement.lid_transform(layout, _cluster({"house": {"model": "Large_Tent"}}), frame, from)
	var centre := placed * Vector3(0, 0, -0.25 * Grid.SIZE)
	check(centre.is_equal_approx(Vector3(5.5, 0, 3.25) * Grid.SIZE), "model follows the moved room centre %s" % centre)
	check(placed.basis.get_scale().is_equal_approx(Vector3.ONE * 0.5), "miniature keeps uniform proportions %s" % placed)

func _named_house_keeps_its_proportions() -> void:
	var layout: MapLayout = _layout()
	var frame: StringName = layout.frame_of("7")
	var lid: Transform3D = LidPlacement.lid_transform(layout, _cluster({}), frame, Vector3i.ZERO)
	var lid_scale: Vector3 = lid.basis.get_scale()
	check(not is_equal_approx(lid_scale.x, lid_scale.z),
		"a plain lid over a room drawn smaller than its square is fitted to the drawn box: %s" % lid_scale)
	var house: Transform3D = LidPlacement.lid_transform(layout, _cluster({"house": {"model": "Large_Tent"}}), frame, Vector3i.ZERO)
	var house_scale: Vector3 = house.basis.get_scale()
	check(is_equal_approx(house_scale.x, house_scale.y) and is_equal_approx(house_scale.y, house_scale.z),
		"a named house model carries no non-uniform scale from its lid: %s" % house_scale)
	check(house.basis.is_equal_approx(Basis.IDENTITY),
		"a named house model seats on the drawn box itself, so its lid is not stretched: %s" % house.basis)

func _named_house_fits_inside_its_box() -> void:
	var rows: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/parity/named_fit.json")) as Dictionary)["rows"]
	check(not rows.is_empty(), "the named fit's parity rows are read")
	for row: Dictionary in rows:
		var across: float = float(row["across"])
		var deep: float = float(row["deep"])
		var size := Vector3(float(row["size"][0]), float(row["size"][1]), float(row["size"][2]))
		var scale: float = SmialModel.named_fit(across, deep, size)
		check(absf(scale - float(row["scale"])) < 0.00001, "the game fits a named house model as the bake does: %s for %s" % [scale, row])
		check(size.x * scale <= across + 0.0001 and size.z * scale <= deep + 0.0001,
			"a named house model at one scale stands inside its drawn box %s x %s: %s" % [across, deep, size * scale])

func _named_house_model_stands_inside_its_drawn_room() -> void:
	var drawn := Rect2(-Grid.SIZE / 2.0, -Grid.SIZE / 4.0, Grid.SIZE, Grid.SIZE / 2.0)
	for normal: Vector3 in [Vector3.BACK, Vector3.RIGHT]:
		var roof := MapRoof.new()
		roof.named_model = "res://assets/props/meshy-houses/Large_Tent.glb"
		var specs: Array[Dictionary] = [{"rect": drawn, "sides": ["bank", "bank", "bank", "front"], "banks": [0.0, 0.0, 0.0, 0.0]}]
		check(roof.build_turf_model(specs, normal, 0.0), "a named house model stands over its drawn room facing %s" % normal)
		var extent: AABB = roof.turf_extent
		var basis: Basis = (roof.pieces[0] as MeshInstance3D).transform.basis
		var scale: Vector3 = basis.get_scale()
		check(is_equal_approx(scale.x, scale.y) and is_equal_approx(scale.y, scale.z),
			"a named house model stands at one scale every way facing %s: %s" % [normal, scale])
		check(extent.position.x >= drawn.position.x - 0.001 and extent.end.x <= drawn.end.x + 0.001
			and extent.position.z >= drawn.position.y - 0.001 and extent.end.z <= drawn.end.y + 0.001,
			"a named house model stands inside its drawn room %s facing %s: %s" % [drawn, normal, extent])
		roof.free()

func _a_hill_house_wears_turf_only_where_no_land_lies_under_it() -> void:
	var land := FrameLandFile.new()
	land.header = {"frames": {"space:village": {}, "space:burrow": {}}}
	land.loaded = true
	for named: String in ["", "res://assets/town/meshy-shire/Hobbit_Stone_Cottage.glb"]:
		for row: Array in [["space:village", false], ["space:bare", true], ["space:burrow", true], ["", true]]:
			var catalogue := MapCatalogue.new()
			var layout := MapLayout.new(catalogue)
			catalogue.layout = layout
			catalogue.set_meta(FrameLandFile.HELD, land)
			layout.take_grounds({"7": {}, "8": {}})
			layout.frames.spaces[&"space:village"] = {"id": "space:village", "display": "portal", "parent": MapLayout.WORLD}
			layout.frames.spaces[&"space:bare"] = {"id": "space:bare", "display": "portal", "parent": MapLayout.WORLD}
			layout.frames.spaces[&"space:burrow"] = {"id": "space:burrow", "display": "miniature", "parent": MapLayout.WORLD}
			layout.doors.front_ways[&"space:burrow"] = {"room": "8", "dir": "north"}
			var frame := StringName(str(row[0]))
			layout.frames.frame_of["8"] = &"space:bare"
			if frame != MapLayout.WORLD:
				layout.frames.frame_of["7"] = frame
			var roof := MapRoof.new()
			roof.map_catalogue = catalogue
			roof.anchor_id = "7"
			roof.rooms = ["7"]
			roof.dug_in = true
			roof.named_model = named
			var drawn := Rect2(-Grid.SIZE / 2.0, -Grid.SIZE / 2.0, Grid.SIZE, Grid.SIZE)
			var specs: Array[Dictionary] = [{"rect": drawn, "sides": ["bank", "bank", "bank", "front"], "banks": [0.0, 0.0, 0.0, 0.0]}]
			var label := "a hill house%s in '%s'" % [" a hand named" if not named.is_empty() else "", frame]
			check(roof.build_turf_model(specs, Vector3.BACK, 0.0), "%s stands as a model" % label)
			check(MapRoof.TURF_MODEL in roof.labels, "%s draws its model" % label)
			for piece: String in ["TurfApron", "TurfWorn"]:
				check_eq(piece in roof.labels, row[1], "%s lays its own %s only where the frame it is drawn in has no land" % [label, piece])
			roof.free()
