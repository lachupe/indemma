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
	end_test(1 if failed else 0)
