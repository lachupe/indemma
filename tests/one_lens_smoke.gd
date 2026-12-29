# tier: fast
extends "res://tests/test_support.gd"

const FOCUS := Vector3(3.0, 0.0, 0.0)
const AWAY := Vector3(-9.0, 0.0, 0.0)

var camera: Camera3D

func run() -> void:
	camera = Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(-5.0, 2.0, 0.0)
	camera.look_at(Vector3(0.0, 1.0, 0.0))
	camera.current = true
	own_walls()
	own_lid()
	one_lens_for_others()
	camera.free()
	end_test()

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
	view.own_building = own
	return view

func wall(view: MapRoomView, side: int) -> MeshInstance3D:
	return view.wall_groups[side].get_child(0) as MeshInstance3D

func own_walls() -> void:
	var material: ShaderMaterial = stone(0.2)
	var view: MapRoomView = room_of(true, material)
	view.update_wall_visibility(camera, FOCUS)
	var near := wall(view, 0).material_override as ShaderMaterial
	var low: float = SightCone.low_wall(FOCUS, view.wall_scale)
	check(near != null and near.shader == Palette.CUT_SHADER and not wears_lens(near), "The near wall of the own building is cut solid, with no lens")
	if near != null:
		check_eq(near.get_shader_parameter("cut_y"), low, "It is cut to the low edge over the floor")
	check(wall(view, 1).material_override == material, "The far wall of the own building stays whole")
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
	var eye: Vector3 = FOCUS + Vector3(0.0, 14.0, 18.0)
	WindowRoofs.open_lid(roof, false, true, true, eye, FOCUS, false)
	check(not roof.visible, "The lid of the building the figure is in is not drawn")
	WindowRoofs.open_lid(roof, false, false, true, eye, FOCUS, false)
	check(roof.visible and roof.pieces[0].material_override == material, "Left behind, the lid is back as built")
	roof.free()

func only_the_lens(material: Material, said: String) -> void:
	var worn := material as ShaderMaterial
	check(wears_lens(worn) and Palette.values_of(worn).size() == 1, "%s is solid with the one lens and nothing of its own beside it" % said)

func one_lens_for_others() -> void:
	var material: ShaderMaterial = stone(0.4)
	var roof: MapRoof = lid(material)
	var eye: Vector3 = FOCUS + Vector3(0.0, 14.0, 18.0)
	WindowRoofs.open_lid(roof, false, false, true, eye, FOCUS, true)
	check(roof.visible, "Another house's roof stays drawn")
	only_the_lens(roof.pieces[0].material_override, "Another house's roof")
	var view: MapRoomView = room_of(false, material)
	view.update_wall_visibility(camera, FOCUS)
	only_the_lens(wall(view, 0).material_override, "Another building's wall")
	var model := MeshInstance3D.new()
	model.mesh = BoxMesh.new()
	model.material_override = material
	root.add_child(model)
	PieceSurfaces.fade(model, PieceSurfaces.IN_WAY, true)
	only_the_lens(model.material_override, "A model")
	WindowRoofs.open_lid(roof, false, false, true, eye, FOCUS, false)
	view.update_wall_visibility(camera, AWAY)
	PieceSurfaces.fade(model, PieceSurfaces.IN_WAY, false)
	for piece: MeshInstance3D in [roof.pieces[0], wall(view, 0), model]:
		check(piece.material_override == material, "Out of the way, %s is put back" % piece.name)
	roof.free()
	view.free()
	model.free()
