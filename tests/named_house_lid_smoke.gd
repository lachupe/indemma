# tier: fast
extends "res://tests/test_support.gd"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_realised_model_follows_its_room()
	_named_house_keeps_its_proportions()
	_planned_house_stands_unstretched_on_its_room()
	_named_house_fits_inside_its_box()
	_named_house_model_stands_inside_its_drawn_room()
	_a_hill_house_wears_turf_only_where_no_land_lies_under_it()
	_every_hill_lid_and_apron_wears_the_turf_picture()
	_a_house_round_the_figure_opens_only_towards_the_eye()
	_a_built_model_marks_its_plate_where_it_stands()
	_a_house_stands_on_the_room_the_record_names()
	_every_model_house_casts_its_shadow()
	end_test(0)

func _layout() -> MapLayout:
	var catalogue := MapCatalogue.new()
	catalogue.room_table.add(room_record("7", {"name": "7", "fields": {"terrain": ["INDOORS"]}, "map_position_enu": [4, 0, 0], "exits": {}}))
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

func _planned_house_stands_unstretched_on_its_room() -> void:
	var layout := _layout()
	var frame := layout.frame_of("7")
	layout.rects.centres["7"] = Vector2(4.25, 0.5)
	layout.rects.sizes["7"] = Vector2(1.5, 2.0)
	var placed := LidPlacement.planned_transform(layout, _cluster({}), frame, Vector3i.ZERO)
	check(placed.basis.is_equal_approx(Basis.IDENTITY), "a planned house is never stretched: %s" % placed.basis)
	check(Vector2(placed.origin.x, -placed.origin.z).is_equal_approx(Vector2(4.25, 0.5) * Grid.SIZE), "a planned house stands on its room's middle: %s" % placed.origin)
	var beside := LidPlacement.planned_transform(layout, _cluster({}), &"taphouse", Vector3i.ZERO)
	check(Vector2(beside.origin.x, -beside.origin.z).is_equal_approx(Vector2(4.25, 0.5) * Grid.SIZE), "and on its middle seen from another frame: %s" % beside.origin)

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

func _every_model_house_casts_its_shadow() -> void:
	var drawn := Rect2(-Grid.SIZE / 2.0, -Grid.SIZE / 2.0, Grid.SIZE, Grid.SIZE)
	var specs: Array[Dictionary] = [{"rect": drawn, "sides": ["bank", "bank", "bank", "front"], "banks": [0.0, 0.0, 0.0, 0.0]}]
	for named: String in ["", "res://assets/props/meshy-houses/Large_Tent.glb", "res://assets/town/meshy-shire/Hobbit_Stone_Cottage.glb"]:
		var roof := MapRoof.new()
		roof.anchor_id = "7"
		roof.named_model = named
		check(roof.build_turf_model(specs, Vector3.BACK, 0.0), "the house '%s' stands as a model" % named)
		var seen: int = 0
		for at: int in roof.pieces.size():
			if roof.labels[at] != MapRoof.TURF_MODEL:
				continue
			seen += 1
			check_eq(roof.pieces[at].cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "piece %d of the house '%s' casts its shadow" % [at, named])
		check(seen > 0, "the house '%s' has pieces of its model" % named)
		roof.free()

func _a_house_round_the_figure_opens_only_towards_the_eye() -> void:
	var wood := Palette.shade(null, Color(0.5, 0.4, 0.3), 1.0, 0.0, Palette.DETAIL_NONE)
	var roof := MapRoof.new()
	root.add_child(roof)
	roof.keeps_inside = true
	for box: AABB in [AABB(Vector3(-7.2, 0, -7.2), Vector3(14.4, 4, 0.4)), AABB(Vector3(-7.2, 0, 6.8), Vector3(14.4, 4, 0.4)),
			AABB(Vector3(-7.2, 0, -7.2), Vector3(0.4, 4, 14.4)), AABB(Vector3(6.8, 0, -7.2), Vector3(0.4, 4, 14.4)),
			AABB(Vector3(-7.2, 4, -7.2), Vector3(14.4, 0.4, 14.4))]:
		var shape := BoxMesh.new()
		shape.size = box.size
		roof.add_mesh(shape, roof.both_faces(wood), "Side")
		var side: MeshInstance3D = roof.pieces.back()
		side.position = box.get_center()
		side.set_meta(MapRoof.MODEL_FOOT, 0.0)
	var figure := SightCone.figure(Vector3.ZERO)
	var radius := SightCone.radius(1.0, false)
	for turn: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		for tilt: float in [0.5, 0.8]:
			var ahead := Vector3(sin(turn), 0.0, cos(turn))
			var across := ahead.cross(Vector3.UP)
			var eye := figure + (ahead * cos(tilt) + Vector3.UP * sin(tilt)) * 40.0
			var label := "turned %.2f, tilted %.1f" % [turn, tilt]
			check(roof.front_blocks(eye, Vector3.ZERO), "the house hides the figure, %s" % label)
			roof.set_faded(true)
			for piece: MeshInstance3D in roof.pieces:
				var drawn := piece.material_override as ShaderMaterial
				check(drawn.shader == Palette.BOTH_SHADER and drawn.get_shader_parameter("opens") == true,
					"a house drawn round the figure opens in the line of sight and never fades whole, %s" % label)
			check(SightCone.house_amount(eye, figure, radius, ahead * 7.0 + Vector3.UP * 3.0) > 0.5, "the wall towards the eye opens, %s" % label)
			for height: float in [0.5, 2.0, 4.0]:
				for along: float in [-6.0, 0.0, 6.0]:
					check_eq(SightCone.house_amount(eye, figure, radius, ahead * -7.0 + across * along + Vector3.UP * height), 0.0,
						"the wall behind the figure stays solid, %s" % label)
				for hand: float in [-7.0, 7.0]:
					check_eq(SightCone.house_amount(eye, figure, radius, across * hand + Vector3.UP * height), 0.0,
						"the walls beside the figure stay solid, %s" % label)
			for step: float in [0.0, 2.0, 5.0]:
				check_eq(SightCone.house_amount(eye, figure, radius, ahead * step + Vector3.UP * 0.1), 0.0, "the floor stays under the figure, %s" % label)
			for piece: MeshInstance3D in roof.pieces:
				var held: Variant = (piece.material_override as ShaderMaterial).get_shader_parameter("plate_top")
				var top: float = held if held != null else 0.0
				check_eq(top, SightCone.PLATE, "the base plate is marked from the model's foot, %s" % label)
				check(SightCone.plate_out(true, true, 0.05, top), "the base plate's inner side goes, wherever it lies, %s" % label)
				check(not SightCone.plate_out(true, true, 4.0, top), "an upper floor's underside stays, %s" % label)
				check(not SightCone.plate_out(false, true, 0.05, top), "the plate's top stays, %s" % label)
				check(not SightCone.plate_out(true, false, 0.05, top), "a wall's inner side stays, %s" % label)
			roof.set_faded(false)
			for piece: MeshInstance3D in roof.pieces:
				var drawn := piece.material_override as ShaderMaterial
				check(drawn.shader == Palette.BOTH_SHADER and drawn.get_shader_parameter("opens") != true,
					"with the figure in sight the house is whole and drawn from both faces, %s" % label)
			check(not roof.front_blocks(eye, ahead * 20.0), "a house behind the figure hides nothing, %s" % label)
	roof.free()
	for kept: bool in [true, false]:
		var house := MapRoof.new()
		house.keeps_inside = kept
		house.named_model = "res://assets/props/meshy-houses/Small_Cabin.glb"
		var specs: Array[Dictionary] = [{"rect": Rect2(-8, -8, 16, 16), "sides": ["bank", "bank", "bank", "front"], "banks": [0.0, 0.0, 0.0, 0.0]}]
		check(house.build_turf_model(specs, Vector3.BACK, 0.0), "the cabin stands as a model")
		house.set_faded(true)
		for piece: MeshInstance3D in house.pieces:
			var drawn := piece.material_override as ShaderMaterial
			check((drawn.shader == Palette.BOTH_SHADER) == kept and (drawn.shader == Palette.FADE_SHADER) != kept,
				"a model that keeps its inside opens, one put away inside fades from outside as before: %s" % drawn.shader.resource_path)
		house.free()

func _a_built_model_marks_its_plate_where_it_stands() -> void:
	var specs: Array[Dictionary] = [{"rect": Rect2(-8, -8, 16, 16), "sides": ["bank", "bank", "bank", "front"], "banks": [0.0, 0.0, 0.0, 0.0]}]
	var houses: Array[MapRoof] = []
	for stand: Array in [[Vector3(0.0, 9.3, 0.0), 1.0], [Vector3(40.0, 9.3, 0.0), 1.0], [Vector3(0.0, 4.6, 40.0), 0.5]]:
		var house := MapRoof.new()
		house.keeps_inside = true
		house.named_model = "res://assets/props/meshy-houses/Small_Cabin.glb"
		root.add_child(house)
		house.position = stand[0]
		house.scale = Vector3.ONE * float(stand[1])
		check(house.build_turf_model(specs, Vector3.BACK, 0.25), "the cabin stands at %s" % [stand])
		house.set_faded(true)
		houses.append(house)
	var raised: MapRoof = houses[0]
	_wears_plate_top(raised, 10.25, "a raised house")
	_wears_plate_top(houses[2], 5.0, "a raised and scaled house")
	for i: int in range(raised.pieces.size()):
		check(raised.pieces[i].material_override == houses[1].pieces[i].material_override, "equal houses share a twin")
	_wears_closed_material(raised, "a closed house")
	raised.set_faded(true)
	check(raised.pieces[0].material_override == houses[1].pieces[0].material_override, "a house opened again takes the twin it had")
	raised.position.y = 14.0
	raised.set_faded(true)
	_wears_plate_top(raised, 14.75, "a house moved while open")
	_wears_closed_material(raised, "a moved house closed")
	var above := Node3D.new()
	root.add_child(above)
	above.position.y = 4.6
	raised.set_faded(true)
	raised.reparent(above, false)
	raised.set_faded(true)
	_wears_plate_top(raised, 19.5, "a house handed to another parent while open")
	_wears_closed_material(raised, "a handed house closed")
	for house: MapRoof in houses:
		house.free()
	above.free()

func _a_house_stands_on_the_room_the_record_names() -> void:
	var cells: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0), Vector3i(1, -1, 0), Vector3i(1, -2, 0)]
	var rooms: Array[String] = ["1", "2", "3", "4", "5"]
	for stands: Array in [[], ["1"], ["9"]]:
		var roof := MapRoof.new()
		roof.anchor_id = "1"
		roof.rooms = rooms.duplicate()
		roof.cells = cells.duplicate()
		roof.named_model = "res://assets/props/meshy-houses/Tudor_Cottage.glb"
		roof.model_over = true
		roof.house = {"front": [cells[0], 1, ""]}
		if not stands.is_empty():
			roof.house["house_stands"] = stands
		var present: Dictionary[Vector3i, bool] = {}
		for cell: Vector3i in cells:
			present[cell] = true
		var eaves: Dictionary[Vector3i, Array] = {}
		roof.build_turf(cells, present, eaves, cells[0], {}, null)
		var centre: Vector3 = roof.turf_extent.get_center()
		if stands != ["1"]:
			check(Vector2(centre.x, centre.z).distance_to(Vector2(0.5, 1.0) * Grid.SIZE) < Grid.SIZE * 0.25 \
				and roof.turf_extent.size.x > Grid.SIZE * 0.25 and roof.turf_extent.size.z > Grid.SIZE * 0.25,
				"a house no line stands on a room of this lid (%s) stands in the middle of its rooms, at a size: %s" % [stands, roof.turf_extent])
		else:
			var own := Rect2(-Grid.SIZE / 2.0, -Grid.SIZE / 2.0, Grid.SIZE, Grid.SIZE)
			var box := Rect2(roof.turf_extent.position.x, roof.turf_extent.position.z, roof.turf_extent.size.x, roof.turf_extent.size.z)
			check(own.grow(0.001).encloses(box), "the model stands inside the room the record names: %s" % box)
			check_eq(roof.rooms.size(), 5, "every room of the house stays under its lid")
		roof.free()

func _wears_plate_top(house: MapRoof, top: float, label: String) -> void:
	for piece: MeshInstance3D in house.pieces:
		var drawn := piece.material_override as ShaderMaterial
		check_eq(drawn.get_shader_parameter("plate_top"), top, "%s marks its plate from where its foot stands" % label)

func _wears_closed_material(house: MapRoof, label: String) -> void:
	house.set_faded(false)
	for piece: MeshInstance3D in house.pieces:
		var closed: Material = piece.get_meta("opaque_material")
		check(piece.material_override == closed and (closed as ShaderMaterial).get_shader_parameter("opens") != true,
			"%s wears its closed material and no opened twin" % label)

func _wears_turf_picture(material: Material) -> bool:
	var shaded := material as ShaderMaterial
	return shaded != null and shaded.shader == HouseScans.RELIEF_SHADER

func _every_hill_lid_and_apron_wears_the_turf_picture() -> void:
	var spec: Dictionary = {"rect": Rect2(-6.0, -6.0, 12.0, 12.0), "sides": ["bank", "bank", "bank", "front"], "banks": [2.0, 2.0, 2.0, 0.0]}
	var standing: Array[Array] = Smial.build([spec], Vector3(0.0, 0.0, 6.0), Vector3.BACK, {}, "7")
	var lids: int = 0
	for part: Array in standing:
		if str(part[2]) == "Turf":
			lids += 1
			check(_wears_turf_picture(part[1]), "a hill built by Smial.build wears the turf picture")
	check_eq(lids, 1, "Smial.build draws one turf lid")
	var land := FrameLandFile.new()
	land.header = {"frames": {}}
	land.loaded = true
	var catalogue := MapCatalogue.new()
	var layout := MapLayout.new(catalogue)
	catalogue.layout = layout
	catalogue.set_meta(FrameLandFile.HELD, land)
	layout.take_grounds({"7": {}})
	var roof := MapRoof.new()
	roof.map_catalogue = catalogue
	roof.anchor_id = "7"
	roof.rooms = ["7"]
	roof.dug_in = true
	var drawn: Array[Dictionary] = [spec]
	check(roof.build_turf_model(drawn, Vector3.BACK, 0.0), "the hill stands as a model")
	var seen: Dictionary[String, bool] = {}
	for piece: MeshInstance3D in roof.pieces:
		var label: String = roof.label_of(piece)
		if label == "TurfApron":
			seen[label] = true
			check(_wears_turf_picture(piece.material_override), "the apron wears the turf picture")
	check(seen.has("TurfApron"), "the hill lays an apron")
	roof.free()
	var plain := MapRoof.new()
	plain.map_catalogue = catalogue
	plain.anchor_id = "7"
	plain.rooms = ["7"]
	var covered: Array[Vector3i] = [Vector3i.ZERO]
	var present: Dictionary[Vector3i, bool] = {Vector3i.ZERO: true}
	var eaves: Dictionary[Vector3i, Array] = {}
	plain.build_turf(covered, present, eaves, Vector3i.ZERO, {}, catalogue)
	var lid: MeshInstance3D = null
	for piece: MeshInstance3D in plain.pieces:
		if plain.label_of(piece) == "Turf":
			lid = piece
	check(lid != null and _wears_turf_picture(lid.material_override), "a hill without a front wears the turf picture")
	plain.free()
