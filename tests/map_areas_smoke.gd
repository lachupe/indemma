# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func check_atlas() -> void:
	var window := MapWindow.new()
	var rig := OrbitRig.new()
	rig.add_child(rig.camera)
	rig.camera.size = 1700.0
	window.current = "land"
	var map := MapCatalogue.new()
	window.catalogue = map
	map.room_table.add(room_record("land", {}))
	map.room_table.add(room_record("inn", {}))
	map.layout.frames.frame_of["inn"] = &"local"
	check(is_zero_approx(CameraController.atlas_amount(window, "land", rig, false, true)), "no atlas before the map is ready")
	window.horizon.built = true
	check(is_zero_approx(CameraController.atlas_amount(window, "land", rig, false, false)), "off at survey distance")
	check(is_zero_approx(CameraController.atlas_amount(window, "land", rig, true, true)), "no atlas in first person")
	check(is_equal_approx(CameraController.atlas_amount(window, "land", rig, false, true), 1.0), "open land at survey distance")
	rig.keep_share = 0.2
	check(is_zero_approx(CameraController.atlas_amount(window, "land", rig, false, true)), "obstruction keeps the view at Nearby")
	rig.keep_share = 1.0
	rig.camera.size = 340.0
	check(is_zero_approx(CameraController.atlas_amount(window, "land", rig, false, true)), "Nearby stays ordinary")
	rig.camera.size = 800.0
	var part: float = CameraController.atlas_amount(window, "land", rig, false, true)
	check(part > 0.0 and part < 1.0, "gradual transition beyond Nearby")
	check(is_zero_approx(CameraController.atlas_amount(window, "inn", rig, false, true)), "arrival before the window changes")
	window.current = "inn"
	check(is_zero_approx(CameraController.atlas_amount(window, "inn", rig, false, true)), "local room despite stale world frame")
	window.active_frame = &"local"
	window.horizon.frame = &"local"
	check(is_zero_approx(CameraController.atlas_amount(window, "inn", rig, false, true)), "inside the instance")
	window.current = "land"
	check(is_zero_approx(CameraController.atlas_amount(window, "land", rig, false, true)), "return before the window changes")
	window.active_frame = MapLayout.WORLD
	check(is_zero_approx(CameraController.atlas_amount(window, "land", rig, false, true)), "wait for the horizon frame")
	window.horizon.frame = MapLayout.WORLD
	check(is_equal_approx(CameraController.atlas_amount(window, "land", rig, false, true), part), "return restores the same strength")
	window.current = "missing"
	check(is_zero_approx(CameraController.atlas_amount(window, "missing", rig, false, true)), "unresolved room cannot default to the world")
	window.free()
	rig.free()

func run() -> void:
	check_atlas()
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
	for lighting: bool in [true, false]:
		terrain.set_land_lit(lighting)
		terrain.set_atlas_amount(0.78)
		check(is_equal_approx(float(material.get_shader_parameter("atlas_amount")), 0.78), "both terrain variants receive the blend")
		terrain.set_atlas_amount(0.0)
		check(is_zero_approx(float(material.get_shader_parameter("atlas_amount"))), "clearing the atlas reaches the material")
		check(is_equal_approx(float(material.get_shader_parameter("area_amount")), 0.5), "atlas leaves the map areas alone")
	terrain.free()
	if not failed:
		print("PASS: the map's areas: from a third of the whole map out, handed to the land's rings")
	end_test(1 if failed else 0)
