# tier: fast
extends "res://tests/test_support.gd"

# A prop that encloses the character's room (a Blue Mountains mountain, FEAT.285) is opened, not hidden, while the
# character is inside it (the user, 2026-12-01: "remove the \"lid\" and make walls semi transparent"): it stays drawn,
# every mesh of it wears a see-through material cut above the given height, and closing it gives each mesh back its own.
#
#   ./run.sh --headless --script tests/shell_open_smoke.gd

func run() -> void:
	var shell := Node3D.new()
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.5, 0.4, 0.3)
	# A mountain as the game draws it: in the palette shader (MapProps); the second mesh in a plain material of its own.
	var painted: ShaderMaterial = Palette.shade(plain, Color.WHITE)
	var meshes: Array[MeshInstance3D] = []
	for i: int in range(2):
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		if i == 0:
			mesh.material_override = painted
		else:
			mesh.mesh.surface_set_material(0, plain)
		shell.add_child(mesh)
		meshes.append(mesh)
	WindowRoofs.open_shell(shell, true, 4.1)
	check(shell.visible, "an opened shell stays drawn")
	var faded := meshes[0].material_override as ShaderMaterial
	check(faded != null and faded.shader == Palette.FADE_SHADER, "a palette mesh of an opened shell wears its faded twin, its own stone colours")
	check(faded != null and float(faded.get_shader_parameter("opacity")) < 1.0, "an opened shell's walls are see-through")
	check(float(meshes[0].get_instance_shader_parameter("cut_y")) == 7.5, "an opened shell is cut above the floor's lid height")
	check(is_equal_approx(float(meshes[0].get_instance_shader_parameter("cut_below")), 4.15), "an opened shell's base over the floor is cut away")
	check(meshes[1].material_override is BaseMaterial3D and (meshes[1].material_override as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED,
		"a plain mesh of an opened shell is see-through")
	WindowRoofs.open_shell(shell, true, 7.6)
	check(float(meshes[0].get_instance_shader_parameter("cut_y")) == 11.0, "the cut follows the character's floor")
	WindowRoofs.open_shell(shell, false, 0.0)
	check(meshes[0].material_override == painted and meshes[1].material_override == null, "a closed shell has its own materials back")
	shell.free()
	print("PASS: an entered mountain is opened, lidless and see-through, and closed again")
	end_test(0)
