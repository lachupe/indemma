extends SceneTree
## Puts a split Meshy kit back together from its index.json and saves four pictures: front and top, each with and
## without the item numbers (the numbers tools/meshy_kit/split.py gave, which --merge and --drop use). Run through
## tools/meshy_kit/preview.sh, which draws it off-screen; it renders, so ask the user first (AGENTS.md "Verify").

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var dir: String = OS.get_environment("KITSHOT_DIR").trim_suffix("/") + "/"
	var out: String = OS.get_environment("KITSHOT_OUT")
	get_root().size = Vector2i(1920, 1080)
	var world := Node3D.new()
	get_root().add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.82, 0.82, 0.80)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	world.add_child(sun)
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "index.json"))
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var labels: Array[Label3D] = []
	for item: Dictionary in index["items"]:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(dir + str(item["file"]), state) != OK:
			print("FAIL ", item["file"])
			continue
		var node: Node3D = doc.generate_scene(state)
		var size := Vector3(item["size_xyz_m"][0], item["size_xyz_m"][1], item["size_xyz_m"][2])
		node.position = Vector3(item["kit_centre_xz"][0], item["kit_bottom_y"], item["kit_centre_xz"][1])
		world.add_child(node)
		lo = lo.min(node.position - Vector3(size.x / 2, 0, size.z / 2))
		hi = hi.max(node.position + Vector3(size.x / 2, size.y, size.z / 2))
		var label := Label3D.new()
		label.text = str(int(item.get("n", labels.size() + 1)))
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.fixed_size = true
		label.pixel_size = 0.0009
		label.font_size = 26
		label.outline_size = 8
		label.modulate = Color(1, 0.95, 0.4)
		label.outline_modulate = Color(0, 0, 0)
		label.position = node.position + Vector3(0, size.y + 0.03, 0)
		world.add_child(label)
		labels.append(label)
	var centre: Vector3 = (lo + hi) / 2
	var span: float = maxf(hi.x - lo.x, hi.z - lo.z)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(span * 2.2, span * 2.2)
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(centre.x, lo.y - 0.002, centre.z)
	world.add_child(floor_mesh)
	var camera := Camera3D.new()
	camera.fov = 40
	world.add_child(camera)
	for shot: Array in [["front", Vector3(0, 0.8, 1.2)], ["top", Vector3(0, 1.5, 0.3)]]:
		camera.position = centre + (shot[1] as Vector3) * span * 1.05
		camera.look_at(centre)
		for numbered: bool in [true, false]:
			for label: Label3D in labels:
				label.visible = numbered
			for i: int in 8:
				await RenderingServer.frame_post_draw
			var path: String = "%s/kit_%s%s.png" % [out, shot[0], "_numbered" if numbered else ""]
			get_root().get_texture().get_image().save_png(path)
			print("saved ", path)
	print("CHECK done")
	quit()
