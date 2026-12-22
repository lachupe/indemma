# tier: capture
extends "res://tests/test_support.gd"

const SIDE: int = 256
const ROCK_COLOUR: Color = Color(0.3843, 0.3843, 0.3686, 1.0)

var failed: bool = false

func run() -> void:
	if RenderingServer.get_rendering_device() == null or DisplayServer.get_name() == "headless":
		skip("SKIPPED, not checked: rock floor rendering requires a rendering device (%s)" % DisplayServer.get_name())
		return
	RenderingServer.global_shader_parameter_set("ground_fine", false)
	var rock_land: Dictionary = await measure_floor(2, 0, "rock_land")
	var rock_built: Dictionary = await measure_floor(3, 7, "rock_built")
	var flat_grass: Dictionary = await measure_floor(0, 0, "")
	var white := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	var unbound: Dictionary = await measure_floor(2, 0, "rock_land_white_tile", ImageTexture.create_from_image(white))
	print("rock_floor_detail_smoke: land(2,0)=%s built(3,7)=%s grass(0,0)=%s white_tile(2,0)=%s" % [rock_land, rock_built, flat_grass, unbound])
	check(float(rock_land["edge"]) >= 0.014,
		"terrain_type 2 rock floor shows crisp local rock detail with ground_fine off (edge=%.4f)" % float(rock_land["edge"]))
	check(float(rock_land["span"]) >= 0.09,
		"terrain_type 2 rock floor shows rock tonal relief with ground_fine off (span=%.4f)" % float(rock_land["span"]))
	check(float(rock_built["edge"]) >= 0.014,
		"floor_kind 7 rock floor shows crisp local rock detail with ground_fine off (edge=%.4f)" % float(rock_built["edge"]))
	check(float(rock_land["edge"]) > float(flat_grass["edge"]) * 2.0,
		"rock floor has markedly higher fine relief than smooth grass (rock=%.4f grass=%.4f)" % [float(rock_land["edge"]), float(flat_grass["edge"])])
	check(absf(float(rock_land["mean"]) - float(unbound["mean"])) >= 0.02,
		"the rock floor's grain comes from the bound noise tile, not the unbound white default (mean %.4f, white tile %.4f)" \
			% [float(rock_land["mean"]), float(unbound["mean"])])
	end_test(1 if failed else 0)

func measure_floor(terrain_type: int, floor_kind: int, tag: String, noise: Texture2D = null) -> Dictionary:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIDE, SIDE)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.05, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.31, 0.29)
	env.ambient_light_energy = 0.65
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	viewport.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 35.0, 0.0)
	sun.light_energy = 1.4
	viewport.add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.8, 0.0)
	lamp.light_color = Color(1.0, 0.78, 0.52)
	lamp.light_energy = 1.6
	lamp.omni_range = 10.0
	viewport.add_child(lamp)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 14.0, 9.0)
	camera.look_at_from_position(camera.position, Vector3.ZERO, Vector3.UP)
	camera.fov = 45.0
	viewport.add_child(camera)
	var material := MapTerrain.ground_material(MapTerrain.LAND_SHADER)
	material.set_shader_parameter("terrain_type", terrain_type)
	material.set_shader_parameter("floor_kind", floor_kind)
	material.set_shader_parameter("ground_color", ROCK_COLOUR)
	material.set_shader_parameter("map_origin", Vector2(5248.0, 1040.0))
	material.set_shader_parameter("room_scale", Vector2.ONE)
	if noise != null:
		material.set_shader_parameter(MapTerrain.FLOOR_NOISE_PARAM, noise)
	var quad := MeshInstance3D.new()
	var arrays: Array = GroundProducer.flat_arrays([Rect2(-8.0, -8.0, 16.0, 16.0)], 0.0)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	quad.mesh = mesh
	quad.material_override = material
	viewport.add_child(quad)
	root.add_child(viewport)
	await settle(4)
	var image: Image = viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var out_dir: String = out_argument()
	if not out_dir.is_empty() and not tag.is_empty():
		image.save_png(out_dir.path_join(tag + ".png"))
	viewport.queue_free()
	return image_metrics(image)

func out_argument() -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--out="):
			return entry.trim_prefix("--out=")
	return ""

func image_metrics(image: Image) -> Dictionary:
	var margin: int = SIDE / 5
	var lumas: Array[float] = []
	var edge_sum: float = 0.0
	var edge_count: int = 0
	var luma_sum: float = 0.0
	for y: int in range(margin, SIDE - margin):
		for x: int in range(margin, SIDE - margin):
			var c: Color = image.get_pixel(x, y)
			var l: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			lumas.append(l)
			luma_sum += l
			var cx: Color = image.get_pixel(x + 2, y)
			var cy: Color = image.get_pixel(x, y + 2)
			var lx: float = cx.r * 0.299 + cx.g * 0.587 + cx.b * 0.114
			var ly: float = cy.r * 0.299 + cy.g * 0.587 + cy.b * 0.114
			edge_sum += absf(l - lx) + absf(l - ly)
			edge_count += 2
	lumas.sort()
	var n: int = lumas.size()
	var p10: float = lumas[int(n * 0.10)]
	var p90: float = lumas[int(n * 0.90)]
	return {"edge": edge_sum / float(maxi(edge_count, 1)), "span": p90 - p10, "p10": p10, "p90": p90, "mean": luma_sum / float(maxi(n, 1))}
