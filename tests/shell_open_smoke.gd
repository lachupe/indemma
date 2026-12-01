# tier: fast
extends "res://tests/test_support.gd"

# A prop that encloses the character's room (a Blue Mountains mountain, FEAT.285) is opened, not hidden, while the
# character is inside it (the user, 2026-12-01: "remove the \"lid\" and make walls semi transparent"): it stays drawn,
# every mesh of it wears a see-through material cut above the given height, and closing it gives each mesh back its own.
#
#   ./run.sh --headless --script tests/shell_open_smoke.gd

func run() -> void:
	var shell := Node3D.new()
	var own := StandardMaterial3D.new()
	own.albedo_color = Color(0.5, 0.4, 0.3)
	var meshes: Array[MeshInstance3D] = []
	for i: int in range(2):
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		mesh.material_override = own if i == 0 else null
		shell.add_child(mesh)
		meshes.append(mesh)
	WindowRoofs.open_shell(shell, true, 7.5)
	check(shell.visible, "an opened shell stays drawn")
	for mesh: MeshInstance3D in meshes:
		var cut := mesh.material_override as ShaderMaterial
		check(cut != null and float(cut.get_shader_parameter("cut_y")) == 7.5, "each mesh of an opened shell is cut above the floor's lid height")
		check(cut != null and float(cut.get_shader_parameter("alpha")) < 1.0, "an opened shell's walls are see-through")
	WindowRoofs.open_shell(shell, true, 11.0)
	check(float((meshes[0].material_override as ShaderMaterial).get_shader_parameter("cut_y")) == 11.0, "the cut follows the character's floor")
	WindowRoofs.open_shell(shell, false, 0.0)
	check(meshes[0].material_override == own and meshes[1].material_override == null, "a closed shell has its own materials back")
	shell.free()
	print("PASS: an entered mountain is opened, lidless and see-through, and closed again")
	end_test(0)
