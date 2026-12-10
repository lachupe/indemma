# tier: fast
extends "res://tests/test_support.gd"

# The map's areas from far out (the user, 2026-10-11: "Tint + outline areas", "But only from far distance", "up from 1/3
# of full map distance"), synthetic, no map:
#   - CameraController.amount_at(): nothing below a third of the whole-map view's camera size, so nothing at any play
#     zoom (the rig's max_zoom, 52, is far under it), all of it at the whole map;
#   - WorldTerrain.set_area_amount() hands the strength to the rings' materials, and only when it changes;
#   - world_terrain.gdshader declares the uniforms it is given.
#
#   ./run.sh --headless --script tests/map_areas_smoke.gd

var failed: bool = false

func run() -> void:
	var whole: float = 900.0
	check(is_zero_approx(CameraController.amount_at(52.0, whole)) and is_zero_approx(CameraController.amount_at(whole / 3.0, whole)),
		"nothing at the closest map zooms nor at a third of the whole map")
	check(is_equal_approx(CameraController.amount_at(whole, whole), 1.0) and CameraController.amount_at(whole * 0.66, whole) > 0.3
		and CameraController.amount_at(whole * 0.66, whole) < 0.9, "all at the whole map, part way between")
	check(is_zero_approx(CameraController.amount_at(500.0, -1.0)), "nothing while the whole map is not known")
	var terrain: Node3D = preload("res://src/runtime/world/world_terrain.gd").new()
	var material := ShaderMaterial.new()
	material.shader = load("res://src/runtime/world/shaders/world_terrain_sampled.gdshader")
	terrain.materials.append(material)
	terrain.set_area_amount(0.5)
	check(is_equal_approx(float(material.get_shader_parameter("area_amount")), 0.5), "the rings are given the strength")
	var names: Array = material.shader.get_shader_uniform_list().map(func(u: Dictionary) -> String: return str(u["name"]))
	check("area_amount" in names and "area_tint" in names and "area_line" in names, "the shader has its uniforms")
	terrain.free()
	if not failed:
		print("PASS: the map's areas: from a third of the whole map out, handed to the land's rings")
	end_test(1 if failed else 0)
