# tier: fast
extends "res://tests/test_support.gd"

const FOCUS := Vector3(3.0, 0.0, 0.0)
const AWAY := Vector3(-9.0, 0.0, 0.0)

var camera: Camera3D

func run() -> void:
	camera = Camera3D.new()
	root.add_child(camera)
	look_from_the_west()
	camera.current = true
	own_walls()
	own_lid()
	own_house_of_one_mesh()
	one_lens_for_others()
	camera.free()
	end_test()

func look_from_the_west() -> void:
	look_from(Vector3(-5.0, 1.0, 0.0), Vector3(0.0, 1.0, 0.0))

func stone(red: float) -> ShaderMaterial:
	return Palette.shade(null, Color(red, 0.4, 0.3), 1.0, 0.0, Palette.DETAIL_NONE)

func room_of(own: bool, material: Material) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	for x: float in [0.0, 8.0]:
		var group := Node3D.new()
		group.set_meta("plane_center", Vector3(x, 0.0, 0.0))
		view.add_child(group)
		view.wall_groups.append(group)
		view.box(group, Vector3(x, 0.0, 0.0), Vector3(1.0, 9.0, 1.0), material)
	view.normals = [Vector3.RIGHT, Vector3.RIGHT]
	view.transparent_walls = true
	view.own_floor = view.global_position.y if own else Palette.STOREY_UNCUT
	return view

func wall(view: MapRoomView, side: int) -> MeshInstance3D:
	return view.wall_groups[side].get_child(0) as MeshInstance3D

func own_walls() -> void:
	var material: ShaderMaterial = stone(0.2)
	var view: MapRoomView = room_of(true, material)
	view.update_wall_visibility(camera, FOCUS)
	var near := wall(view, 0).material_override as ShaderMaterial
	var low: float = SightCone.low_wall(view.global_position.y, view.wall_scale)
	check(near != null and near.shader == Palette.CUT_SHADER and not wears_lens(near), "The near wall of the own building is cut solid, with no lens")
	if near != null:
		check_eq(near.get_shader_parameter("cut_y"), low, "It is cut to the low edge over the floor")
		check_eq(near.get_shader_parameter(Palette.CUT_TOP), true, "and closed with a stone top")
		check((Palette.cut(material, low) as ShaderMaterial).get_shader_parameter(Palette.CUT_TOP) == false, "A storey cut has none")
	check(wall(view, 1).material_override == material, "The far wall of the own building stays whole")
	view.update_wall_visibility(camera, FOCUS + Vector3.UP * 1.3)
	check(wall(view, 0).material_override == near, "A figure on a step or in a jump keeps the edge over the room's floor")
	view.update_wall_visibility(camera, AWAY)
	check(wall(view, 0).material_override == material, "Out of the way, the near wall is put back")
	view.update_wall_visibility(camera, FOCUS)
	view.transparent_walls = false
	view.update_wall_visibility(camera, FOCUS)
	check(wall(view, 0).material_override == material, "With see-through off, nothing is cut")
	view.free()

func lid(material: Material) -> MapRoof:
	var roof := MapRoof.new()
	root.add_child(roof)
	var shape := BoxMesh.new()
	shape.size = Vector3(8.0, 1.0, 8.0)
	roof.add_mesh(shape, material, "Lid")
	roof.position = Vector3(0.0, 8.0, 0.0)
	return roof

func own_lid() -> void:
	var material: ShaderMaterial = stone(0.3)
	var roof: MapRoof = lid(material)
	WindowRoofs.open_lid(roof, false, true, true, camera, FOCUS, false, -INF)
	check(not roof.visible, "The lid of the building the figure is in is not drawn")
	WindowRoofs.open_lid(roof, false, false, true, camera, FOCUS, false, -INF)
	check(roof.visible and roof.pieces[0].material_override == material, "Left behind, the lid is back as built")
	roof.free()

static func box_row(part: String, origin: Array, size: Array) -> Dictionary:
	return {"part": part, "shape": "box", "layer": "walls", "material": "stone", "origin": origin, "size": size, "yaw": 0.0}

func look_from(from: Vector3, at: Vector3) -> void:
	camera.position = at + from
	camera.look_at(at)

func cut_sides(roof: MapRoof) -> Array[String]:
	var found: Array[String] = []
	for side: Dictionary in roof.side_walls:
		var middle: Vector3 = (side["like"] as Node3D).global_transform * (((side["from"] as Vector3) + (side["to"] as Vector3)) * 0.5)
		var pieces: Array = side["pieces"]
		var cut: Array = pieces.filter(func(piece: GeometryInstance3D) -> bool: return piece.has_meta(PieceSurfaces.LOW_WALL))
		check(cut.is_empty() or cut.size() == pieces.size(), "A side goes down whole, jambs and reveals with it")
		if cut.is_empty():
			continue
		if absf(middle.x) > absf(middle.z):
			found.append("east" if middle.x > 0.0 else "west")
		else:
			found.append("south" if middle.z > 0.0 else "north")
	return found

func worn_by_sides(roof: MapRoof) -> Array[Material]:
	var worn: Array[Material] = []
	for side: Dictionary in roof.side_walls:
		for piece: GeometryInstance3D in side["pieces"]:
			worn.append(piece.material_override)
	return worn

func own_house_of_one_mesh() -> void:
	var rows: Array = [
		box_row("backing", [0.0, 2.0, 8.0], [16.0, 4.0, 0.3]),
		box_row("backing", [0.0, 2.0, -8.0], [16.0, 4.0, 0.3]),
		box_row("backing", [8.0, 2.0, 0.0], [0.3, 4.0, 16.0]),
		box_row("backing", [-8.0, 2.0, 0.0], [0.3, 4.0, 16.0]),
		box_row("jamb", [2.0, 1.0, 7.7], [0.3, 2.0, 0.5]),
		{"part": "blind_glass", "shape": "box", "layer": "window", "material": "glass", "origin": [-2.0, 2.0, 7.8], "size": [0.6, 1.0, 0.1], "yaw": 0.0},
	]
	var roof := MapRoof.new()
	roof.rooms = ["1"]
	root.add_child(roof)
	var targets: Array[Dictionary] = [{"crown": {"rooms": ["1"], "family": "castle", "placements": rows}, "shift": Vector3.ZERO}]
	HouseKitCrown.draw_plans(roof, "1", targets)
	var joined: Array[MeshInstance3D] = roof.pieces.duplicate()
	check_eq(joined.size(), 1, "The house's walls are one mesh")
	var own: Material = joined[0].material_override
	var focus := Vector3(0.0, SightCone.FOCUS_OVER, 0.0)
	look_from(Vector3(0.0, 14.0, 18.0), focus)
	WindowRoofs.open_lid(roof, false, true, true, camera, focus, false, -INF)
	check_eq(roof.side_walls.size(), 4, "Inside, the walls stand one piece a side")
	check(not joined[0].visible, "and the joined mesh gives way to them")
	check_eq(cut_sides(roof), ["south"] as Array[String], "Camera south: the south wall is low, north, east and west are whole")
	var worn: Array[Material] = worn_by_sides(roof)
	check(not roof.window_panes.visible, "The joined panes give way to the sides' own")
	var low_panes: int = 0
	for side: Dictionary in roof.side_walls:
		for piece: GeometryInstance3D in side["pieces"]:
			if piece is MultiMeshInstance3D:
				low_panes += 1 if piece.has_meta(PieceSurfaces.LOW_WALL) else 0
				continue
			var given := piece.material_override as ShaderMaterial
			if piece.has_meta(PieceSurfaces.LOW_WALL):
				check(given == Palette.cut_to(piece.get_meta("opaque_material") as Material, roof.low_edge(-INF), true) and not wears_lens(given),
					"The low side is cut solid at the edge over the floor")
				check(given.shader == Palette.RELIEF_CUT and given.get_shader_parameter(Palette.CUT_TOP) == true, "A crown wall is closed with a stone top")
			else:
				check(given == piece.get_meta("opaque_material"), "A far side wears its own material")
	check_eq(low_panes, 1, "The pane in the near wall is cut with it")
	WindowRoofs.open_lid(roof, false, true, true, camera, focus + Vector3.UP * 1.3, false, -INF)
	check(worn_by_sides(roof) == worn, "A figure on a step or in a jump makes no new cut material")
	WindowRoofs.open_lid(roof, false, true, true, camera, focus, false, 2.0)
	for side: Dictionary in roof.side_walls:
		for piece: GeometryInstance3D in side["pieces"]:
			if piece is MeshInstance3D and piece.has_meta(PieceSurfaces.LOW_WALL):
				check_eq((piece.material_override as ShaderMaterial).get_shader_parameter("cut_y"), SightCone.low_wall(2.0, 1.0),
					"On an upper storey the edge is over its floor and the wall under it stays whole")
	WindowRoofs.open_lid(roof, false, true, false, camera, focus, false, -INF)
	check(cut_sides(roof).is_empty() and joined[0].visible and roof.window_panes.visible,
		"With see-through off inside, the walls and panes stand whole")
	look_from(Vector3(18.0, 14.0, 0.0), focus)
	WindowRoofs.open_lid(roof, false, true, true, camera, focus, false, -INF)
	check_eq(cut_sides(roof), ["east"] as Array[String], "Turned to the east, the east wall is low and the others whole")
	WindowRoofs.open_lid(roof, false, false, true, camera, focus, false, -INF)
	check(joined[0].visible and joined[0].material_override == own, "Outside, the house is one mesh as built")
	check(cut_sides(roof).is_empty(), "and no side stays cut")
	for side: Dictionary in roof.side_walls:
		for piece: GeometryInstance3D in side["pieces"]:
			check(not piece.visible, "and no side piece is drawn")
	roof.free()

func only_the_lens(material: Material, said: String) -> void:
	var worn := material as ShaderMaterial
	check(wears_lens(worn) and Palette.values_of(worn).size() == 1, "%s is solid with the one lens and nothing of its own beside it" % said)

func one_lens_for_others() -> void:
	look_from_the_west()
	var material: ShaderMaterial = stone(0.4)
	var roof: MapRoof = lid(material)
	WindowRoofs.open_lid(roof, false, false, true, camera, FOCUS, true, -INF)
	check(roof.visible, "Another house's roof stays drawn")
	only_the_lens(roof.pieces[0].material_override, "Another house's roof")
	var view: MapRoomView = room_of(false, material)
	view.update_wall_visibility(camera, FOCUS)
	only_the_lens(wall(view, 0).material_override, "Another building's wall")
	check(wall(view, 1).material_override == material, "Another building's wall behind the figure is not lensed")
	var model := MeshInstance3D.new()
	model.mesh = BoxMesh.new()
	model.material_override = material
	root.add_child(model)
	PieceSurfaces.fade(model, PieceSurfaces.IN_WAY, true)
	only_the_lens(model.material_override, "A model")
	WindowRoofs.open_lid(roof, false, false, true, camera, FOCUS, false, -INF)
	view.update_wall_visibility(camera, AWAY)
	PieceSurfaces.fade(model, PieceSurfaces.IN_WAY, false)
	for piece: MeshInstance3D in [roof.pieces[0], wall(view, 0), model]:
		check(piece.material_override == material, "Out of the way, %s is put back" % piece.name)
	roof.free()
	view.free()
	model.free()
