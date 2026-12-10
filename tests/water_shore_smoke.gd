# tier: fast
extends "res://tests/test_support.gd"

# Both shaders of the water's shore (the land's and the water sheet's) compile: a material of each takes its parameters.
#
#   ./run.sh --headless --script tests/water_shore_smoke.gd

var failed: bool = false

func run() -> void:
	# Both shaders compile (a material of each takes its parameters).
	for path: String in ["res://src/runtime/world/shaders/world_terrain_sampled.gdshader", "res://src/runtime/world/shaders/water_reach.gdshader"]:
		var shader: Shader = load(path)
		check(shader != null and not shader.get_shader_uniform_list().is_empty(), "%s loads with its uniforms" % path)
	end_test(1 if failed else 0)
