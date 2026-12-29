# tier: fast
extends "res://tests/test_support.gd"

func run() -> void:
	var shell := Node3D.new()
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.5, 0.4, 0.3)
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
	shell.set_meta("shell_box", AABB(Vector3(2.0, 0.0, 5.0), Vector3(4.0, 8.0, 6.0)))
	WindowRoofs.open_shell(shell, true, 4.1)
	check(shell.visible, "an opened shell stays drawn")
	var faded := meshes[0].material_override as ShaderMaterial
	check(faded != null and faded.shader == Palette.SHELL_SHADER, "a palette mesh of an opened shell wears its shell twin, its own stone colours, without the lining")
	check(worn(meshes[0], &"shell_middle") == Vector2(4.0, 8.0), "the lining is told by the middle of the shell's box")
	check(faded != null and float(faded.get_shader_parameter("opacity")) < 1.0, "an opened shell's walls are see-through")
	check(is_equal_approx(float(worn(meshes[0], &"cut_y")), 4.1 + WindowRoofs.LID_OVER), "an opened shell is cut above the floor's lid height")
	check(is_equal_approx(float(worn(meshes[0], &"cut_below")), 4.1 + WindowRoofs.BASE_UNDER), "an opened shell's base over the floor is cut away")
	check(meshes[1].material_override is BaseMaterial3D and (meshes[1].material_override as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED,
		"a plain mesh of an opened shell is see-through")
	WindowRoofs.open_shell(shell, true, 7.6)
	check(is_equal_approx(float(worn(meshes[0], &"cut_y")), 7.6 + WindowRoofs.LID_OVER), "the cut follows the character's floor")
	WindowRoofs.open_shell(shell, false, 0.0)
	check(meshes[0].material_override == painted and meshes[1].material_override == null, "a closed shell has its own materials back")
	check(painted.get_shader_parameter(&"cut_y") == null and painted.get_shader_parameter(&"cut_below") == null,
		"opening a shell leaves the shared material uncut")
	shell.free()
	check_mountain_shell_bases()
	print("PASS: an entered mountain is opened, lidless and see-through, and closed again")
	end_test(0)

func worn(mesh: MeshInstance3D, parameter: StringName) -> Variant:
	var material := mesh.material_override as ShaderMaterial
	return material.get_shader_parameter(parameter) if material != null else null

func check_mountain_shell_bases() -> void:
	var rules: Dictionary = JsonFile.fixed("res://data/props/rules.json")
	var statue: Dictionary = (rules.get("kinds", {}) as Dictionary).get("statue", {}) as Dictionary
	var appearances: Dictionary = statue.get("appearances", {}) as Dictionary
	var checked: int = 0
	for key: String in appearances:
		if not key.begins_with("bm_"):
			continue
		var entry: Dictionary = appearances[key] as Dictionary
		var piece: String = str(entry.get("piece", ""))
		var height: float = float(entry.get("height", 0.0))
		var mesh: Mesh = NatureMeshes.mesh(piece)
		check(mesh != null, "mountain shell mesh loads: %s" % piece)
		if mesh == null:
			continue
		var scale: float = NatureKit.scale_for(piece, height)
		var base_y: float = NatureKit.base_of(piece)
		var highest_flat: float = 0.0
		for surface: int in range(mesh.get_surface_count()):
			var arrays: Array = mesh.surface_get_arrays(surface)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var step_count: int = indices.size() if not indices.is_empty() else verts.size()
			for i: int in range(0, step_count, 3):
				var a: Vector3 = (verts[indices[i]] if not indices.is_empty() else verts[i])
				var b: Vector3 = (verts[indices[i + 1]] if not indices.is_empty() else verts[i + 1])
				var c: Vector3 = (verts[indices[i + 2]] if not indices.is_empty() else verts[i + 2])
				var pa := Vector3(a.x * scale, (a.y - base_y) * scale, a.z * scale)
				var pb := Vector3(b.x * scale, (b.y - base_y) * scale, b.z * scale)
				var pc := Vector3(c.x * scale, (c.y - base_y) * scale, c.z * scale)
				var cross: Vector3 = (pb - pa).cross(pc - pa)
				var area: float = cross.length() * 0.5
				if area <= 1.0:
					continue
				var ny: float = absf(cross.y) / (2.0 * area)
				var ymax: float = maxf(pa.y, maxf(pb.y, pc.y))
				if ny > 0.85 and ymax < 1.0 and ymax > highest_flat:
					highest_flat = ymax
		check(highest_flat < WindowRoofs.BASE_UNDER,
			"BASE_UNDER (%.3f) clears %s flat base plate (max %.3f m)" % [WindowRoofs.BASE_UNDER, piece, highest_flat])
		checked += 1
	check(checked >= 3, "all three Blue Mountains shells were checked")
