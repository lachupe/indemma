# tier: fast
extends "res://tests/test_support.gd"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_named_house_keeps_its_proportions()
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
