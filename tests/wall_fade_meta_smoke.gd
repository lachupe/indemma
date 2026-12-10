# tier: fast
extends "res://tests/test_support.gd"

# FIX.318: a wall piece that reaches Chamber.update_wall_visibility() without the "opaque_material" meta (built by a
# builder that did not record it, e.g. a band's batch) must neither raise the engine's "no meta" error (which fails this
# test through the script-error count) nor lose its look: it fades through a twin of the material it showed and gets
# that material back. A piece with no material of its own is skipped. Needs no map.
#
#   ./run.sh --headless --script tests/wall_fade_meta_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var holder := Node3D.new()
	get_root().add_child(holder)
	var room := Chamber.new()
	holder.add_child(room)
	var solid: StandardMaterial3D = room.make_material(Color(0.4, 0.4, 0.42))
	var group := Node3D.new()
	room.add_child(group)
	room.wall_groups.append(group)
	var recorded: MeshInstance3D = room.box(group, Vector3.ZERO, Vector3.ONE, solid)
	var bare := MeshInstance3D.new()
	bare.mesh = ShapeLibrary.make_box(Vector3.ONE)
	bare.material_override = solid
	group.add_child(bare)
	var no_material := MeshInstance3D.new()
	no_material.mesh = ShapeLibrary.make_box(Vector3.ONE)
	group.add_child(no_material)
	check(not bare.has_meta("opaque_material") and not no_material.has_meta("opaque_material"), "the pieces are built without the meta")
	var camera := Camera3D.new()
	holder.add_child(camera)
	camera.position = Vector3(-5.0, 2.0, 0.0)
	camera.look_at(Vector3(0.0, 1.0, 0.0))
	camera.current = true
	var errors_before: int = _script_errors.count
	room.update_wall_visibility(camera, Vector3(3.0, 0.0, 0.0))
	check(room.is_wall_faded(0), "the wall between the camera and the character fades")
	check(recorded.material_override != solid and bare.material_override != solid, "recorded and bare pieces both took a twin")
	check(bare.material_override == recorded.material_override, "the bare piece fades through the same twin")
	check(TypedRead.meta(bare, "opaque_material") == solid, "the bare piece now carries its opaque material")
	check(no_material.material_override == null, "a piece with no material of its own is left alone")
	room.update_wall_visibility(camera, Vector3(-3.0, 0.0, 0.0))
	check(not room.is_wall_faded(0), "the wall comes back when the character is on the camera's side")
	check(bare.material_override == solid and recorded.material_override == solid, "un-fading gives the solid material back")
	check(_script_errors.count == errors_before, "no script error was raised (%d)" % (_script_errors.count - errors_before))
	print("wall_fade_meta_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)
