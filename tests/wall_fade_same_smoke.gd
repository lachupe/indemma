# tier: fast
extends "res://tests/test_support.gd"

# One fade rule for every wall (FIX.415 follow-up, the cave walls that read nearly solid): a wall between the camera and the focus
# fades to the same see-through twin, whatever it is made of (a cave kit's rock, a house's plain wall, a plain material): the one
# shader and the one opacity, and a wall that is not between them stays solid. Needs no map.
#
#   ./run.sh --headless --script tests/wall_fade_same_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var holder := Node3D.new()
	get_root().add_child(holder)
	var room := Chamber.new()
	holder.add_child(room)
	var materials: Array[Material] = [
		Palette.shade(null, Color(0.42, 0.33, 0.25), 0.0, 0.0, Palette.DETAIL_ROCK),   # a cave's rock
		Palette.shade(null, Color(0.7, 0.62, 0.5), 1.0),   # a plain house wall
		room.make_material(Color(0.4, 0.4, 0.42)),   # a plain material
	]
	var pieces: Array[MeshInstance3D] = []
	for material: Material in materials:
		var group := Node3D.new()
		room.add_child(group)
		room.wall_groups.append(group)
		pieces.append(room.box(group, Vector3.ZERO, Vector3.ONE, material))
	var camera := Camera3D.new()
	holder.add_child(camera)
	camera.position = Vector3(-5.0, 2.0, 0.0)
	camera.look_at(Vector3(0.0, 1.0, 0.0))
	camera.current = true
	room.normals = [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT]
	room.transparent_walls = true
	room.update_wall_visibility(camera, Vector3(3.0, 0.0, 0.0))
	var opacity: float = -1.0
	for k: int in range(2):
		var twin := pieces[k].material_override as ShaderMaterial
		check(room.is_wall_faded(k), "wall %d between the camera and the focus is faded" % k)
		check(twin != null and twin.shader == Palette.FADE_SHADER, "wall %d fades to the palette's see-through shader" % k)
		if twin != null:
			var seen: float = float(twin.get_shader_parameter("opacity"))
			check(opacity < 0.0 or is_equal_approx(opacity, seen), "wall %d fades to the same opacity as the others (%.2f)" % [k, seen])
			opacity = seen
	check(is_equal_approx(opacity, Palette.FADE_OPACITY), "the opacity is the palette's wall opacity (%.2f)" % opacity)
	check(room.is_wall_faded(2) and pieces[2].material_override != materials[2], "a plain wall fades too")
	# The focus on the camera's side of the walls: none fades.
	room.update_wall_visibility(camera, Vector3(-9.0, 0.0, 0.0))
	check(not room.is_wall_faded(0) and pieces[0].material_override == materials[0], "a wall not between the camera and the focus stays solid")
	storey_cuts_come_off()
	end_test(1 if failed else 0)

func storey_cuts_come_off() -> void:
	var setting: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.GROUND_FINE_KEY]
	var was: Variant = ProjectSettings.get_setting(setting) if ProjectSettings.has_setting(setting) else null
	var shade: float = 0.31
	for fine: bool in [true, false]:
		for switched: bool in [false, true]:
			for on_surface: bool in [false, true]:
				ProjectSettings.set_setting(setting, fine)
				shade += 0.01
				var wall: ShaderMaterial = Palette.shade(null, Color(shade, 0.4, 0.5), 1.0)
				wall.set_meta(WallSurfaces.ASKED, "dwarven-wall")
				WallSurfaces.follow_ground_fine()
				var said: String = "scanned wall, fine ground %s%s, material on the %s" % [fine, ", switched while cut" if switched else "", "surface" if on_surface else "piece"]
				check(wall.shader == (Palette.SCAN_SHADER if fine else Palette.SHADER), said + ": it starts with the right shader")
				var turn := func() -> void:
					ProjectSettings.set_setting(setting, not fine)
					WallSurfaces.follow_ground_fine()
				cut_and_clear(wall, on_surface, fine != switched, turn if switched else Callable(), said)
	ProjectSettings.set_setting(setting, was)
	WallSurfaces.follow_ground_fine()
	var house := ShaderMaterial.new()
	house.shader = Palette.HOUSE_WALL
	cut_and_clear(house, false, false, Callable(), "house wall")

func cut_and_clear(material: ShaderMaterial, on_surface: bool, scan: bool, turn: Callable, said: String) -> void:
	var room := Node3D.new()
	get_root().add_child(room)
	var piece := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(4.0, 9.0, 4.0)
	piece.mesh = box
	room.add_child(piece)
	if on_surface:
		piece.set_surface_override_material(0, material)
	else:
		piece.material_override = material
	WallFade.apply_storey_cut(room, 2.0)
	var first: ShaderMaterial = worn(piece, on_surface)
	check(first != material and is_equal_approx(float(first.get_shader_parameter("cut_y")), 2.0), said + ": it is cut")
	if turn.is_valid():
		turn.call()
	check(WallFade.is_cut_applied(piece, 2.0), said + ": the cut is known as applied")
	WallFade.apply_storey_cut(room, 2.0)
	check(worn(piece, on_surface) == first, said + ": the same cut again changes nothing")
	WallFade.apply_storey_cut(room, 3.0)
	var second: ShaderMaterial = worn(piece, on_surface)
	check(second != material and is_equal_approx(float(second.get_shader_parameter("cut_y")), 3.0), said + ": a second height cuts there")
	check((second.shader == Palette.SCAN_CUT_SHADER) == scan, said + ": the second cut keeps the look")
	WallFade.apply_storey_cut(room, WallFade.STOREY_UNCUT)
	check(worn(piece, on_surface) == material, said + ": cleared, its own material is back")
	check(not piece.has_meta(PieceSurfaces.HELD) and not piece.has_meta(PieceSurfaces.CUT_AT), said + ": cleared, nothing is kept")
	WallFade.apply_storey_cut(room, 1.0)
	check(is_equal_approx(float(worn(piece, on_surface).get_shader_parameter("cut_y")), 1.0), said + ": it can be cut anew")
	WallFade.apply_storey_cut(room, WallFade.STOREY_UNCUT)
	check(worn(piece, on_surface) == material, said + ": and cleared anew")
	room.free()

func worn(piece: MeshInstance3D, on_surface: bool) -> ShaderMaterial:
	return (piece.get_surface_override_material(0) if on_surface else piece.material_override) as ShaderMaterial
