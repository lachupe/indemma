# tier: fast
extends "res://tests/test_support.gd"

const TOWNS: Array[String] = ["bree", "vale_ingrove", "lorien", "fornost", "tharbad"]
const DYE := Color(0.5, 0.3, 0.8)

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	for town: String in TOWNS:
		for level: String in ["", "_LOD1", "_LOD2"]:
			var path: String = "res://assets/house_parts/small_towns/%s%s.glb" % [town, level]
			var root: Node3D = (load(path) as PackedScene).instantiate()
			var mesh: Mesh = NatureMeshes.merged_mesh(root)
			check_eq(mesh.get_surface_count(), 2, path + " has a town and a ground")
			var grounds: int = 0
			for surface: int in range(mesh.get_surface_count()):
				var source := mesh.surface_get_material(surface) as StandardMaterial3D
				var drawn: ShaderMaterial = RoomTone.kit_surface(mesh, surface, DYE, 0.4)
				var tint: Color = drawn.get_shader_parameter("tint")
				if source.resource_name == RoomTone.TOWN_GROUND:
					grounds += 1
					check(tint.is_equal_approx(Color.WHITE), path + ": the ground keeps the land's own colour")
					check_eq(float(drawn.get_shader_parameter("saturation")), 1.0, path + ": the ground keeps its full colour")
				else:
					check(tint.is_equal_approx(DYE), path + ": the houses take the room's tint")
			check_eq(grounds, 1, path + " has one ground")
			root.free()
	print("Town ground smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
