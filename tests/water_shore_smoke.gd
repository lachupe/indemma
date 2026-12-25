# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	for path: String in [
		"res://src/runtime/world/shaders/world_terrain_sampled.gdshader",
		"res://src/runtime/world/shaders/water_reach.gdshader",
		"res://src/runtime/world/shaders/water_reach_ssr.gdshader",
		"res://src/runtime/world/shaders/water_surface.gdshader",
		"res://src/runtime/world/shaders/water_surface_ssr.gdshader",
	]:
		var shader: Shader = load(path)
		check(shader != null and not shader.get_shader_uniform_list().is_empty(), "%s loads with its uniforms" % path)

	var surface_mesh := MeshInstance3D.new()
	var surface := ShaderMaterial.new()
	WaterShaders.bind_surface(surface_mesh, surface)
	surface.set_shader_parameter("body", 1.0)
	surface.set_shader_parameter("open_sea", 1.0)
	surface.set_shader_parameter("sea_color", GroundKinds.SEA_COLOUR)
	root.add_child(surface_mesh)

	var reach_node: Node3D = load("res://src/runtime/world/water_reaches.gd").new()
	var reach: ShaderMaterial = reach_node.get("material") as ShaderMaterial
	reach.set_shader_parameter("near_rect", Vector4(10.0, 20.0, 32.0, 1.0))
	root.add_child(reach_node)

	for ssr: bool in [true, false, true]:
		WaterShaders.sync_tree(self, ssr)
		check(surface.shader == (WaterShaders.SURFACE_SSR if ssr else WaterShaders.SURFACE_PLAIN),
			"water_surface swaps to ssr=%s" % ssr)
		check(reach.shader == (WaterShaders.REACH_SSR if ssr else WaterShaders.REACH_PLAIN),
			"water_reach swaps to ssr=%s" % ssr)
		check(is_equal_approx(float(surface.get_shader_parameter("body")), 1.0)
			and is_equal_approx(float(surface.get_shader_parameter("open_sea")), 1.0)
			and (surface.get_shader_parameter("sea_color") as Color).is_equal_approx(GroundKinds.SEA_COLOUR),
			"water_surface preserves parameters across shader swap")
		check((reach.get_shader_parameter("near_rect") as Vector4).is_equal_approx(Vector4(10.0, 20.0, 32.0, 1.0))
			and (reach.get_shader_parameter("sea_color") as Color).is_equal_approx(GroundKinds.SEA_COLOUR)
			and (reach.get_shader_parameter("deep_sea_color") as Color).is_equal_approx(GroundKinds.DEEP_SEA_COLOUR),
			"water_reach preserves parameters across shader swap")
		for material: ShaderMaterial in [surface, reach]:
			check(material.get_shader_parameter("wave_tile") == WaterShaders.WAVES,
				"%s reads the prepared waves with ssr=%s" % [material.shader.resource_path.get_file(), ssr])
			check(material.shader.get_shader_uniform_list().any(func(each: Dictionary) -> bool: return each["name"] == "wave_tile"),
				"%s has the prepared waves' picture with ssr=%s" % [material.shader.resource_path.get_file(), ssr])
	surface_mesh.queue_free()
	reach_node.queue_free()
	check(GraphicsSettings.water_ssr_steps("high", "gl_compatibility") == 0,
		"Compatibility keeps plain water with zero SSR steps")
	end_test(1 if failed else 0)
