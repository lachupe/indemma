extends "res://tools/capture_console.gd"

const OWN: Array[Array] = [
	["tee67-eye-n", "118667", Vector3(0.0, 1.75, 6.0), Vector3(0.0, 1.2, -8.0), 70.0],
	["tee67-eye-s", "118667", Vector3(0.0, 1.75, -6.0), Vector3(0.0, 1.2, 8.0), 70.0],
	["tee67-eye-arm", "118667", Vector3(-1.0, 1.75, 0.5), Vector3(8.0, 0.8, 0.0), 70.0],
	["tee67-low", "118667", Vector3(3.0, 0.5, 4.0), Vector3(0.0, 0.0, -2.0), 80.0],
	["tee68-eye-n", "118668", Vector3(0.0, 1.75, 6.0), Vector3(0.0, 1.2, -8.0), 70.0],
	["tee68-eye-s", "118668", Vector3(0.0, 1.75, -6.0), Vector3(0.0, 1.2, 8.0), 70.0],
	["tee68-eye-arm", "118668", Vector3(1.0, 1.75, 0.5), Vector3(-8.0, 0.8, 0.0), 70.0],
	["tee68-low", "118668", Vector3(-3.0, 0.5, 4.0), Vector3(0.0, 0.0, -2.0), 80.0],
	["thresh-e-a", "118667", Vector3(1.0, 1.75, 1.5), Vector3(9.0, -0.4, 0.0), 65.0],
	["thresh-e-b", "118667", Vector3(1.3, 1.75, 1.2), Vector3(9.0, -0.4, 0.3), 65.0],
	["thresh-e-low", "118667", Vector3(5.0, 0.35, 0.0), Vector3(9.0, 0.0, 0.0), 70.0],
	["thresh-w75-a", "118675", Vector3(-1.5, 1.75, 1.0), Vector3(-9.0, -0.4, 0.0), 65.0],
	["thresh-w75-b", "118675", Vector3(-1.2, 1.75, 0.7), Vector3(-9.0, -0.4, 0.3), 65.0],
	["thresh-w75-low", "118675", Vector3(-5.0, 0.35, 0.0), Vector3(-9.0, 0.0, 0.0), 70.0],
	["e64-a", "118664", Vector3(-1.0, 1.75, 1.0), Vector3(9.0, -0.4, 0.0), 65.0],
	["e64-b", "118664", Vector3(-0.7, 1.75, 0.7), Vector3(9.0, -0.4, 0.3), 65.0],
	["e64-low", "118664", Vector3(4.0, 0.35, 0.0), Vector3(9.0, 0.0, 0.0), 70.0],
	["in75-e", "118675", Vector3(-3.0, 1.75, 0.0), Vector3(8.0, 1.5, 0.0), 75.0],
	["in75-n", "118675", Vector3(0.0, 1.75, 3.0), Vector3(0.0, 1.5, -8.0), 75.0],
	["in75-s", "118675", Vector3(0.0, 1.75, -3.0), Vector3(0.0, 1.5, 8.0), 75.0],
	["in75-w", "118675", Vector3(3.0, 1.75, 0.0), Vector3(-8.0, 1.5, 0.0), 75.0],
	["in75-ne", "118675", Vector3(-2.0, 1.75, 3.0), Vector3(8.0, 1.5, -8.0), 75.0],
	["rock", "118675", Vector3(1.6, 1.75, 3.0), Vector3(7.5, 1.6, -0.6), 65.0],
	["rock-side", "118675", Vector3(-1.5, 1.75, -1.5), Vector3(6.6, 1.0, 0.8), 60.0],
	["rock-tip", "118675", Vector3(0.8, 1.75, 6.4), Vector3(5.4, 1.1, 0.9), 50.0],
	["bend", "118675", Vector3(-1.6, 1.75, 5.0), Vector3(5.2, 0.9, -1.6), 70.0],
]

func serve(_map_path: String, _plan: Dictionary, out: String, fixed: bool, _booted: int, _script_path: String, _inbox: String, _reload: bool) -> void:
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = 180.0
	console.fixed_step = fixed
	for line: String in ["#hud hide", "#hour 12.5", "#weather clear", "#mobs off"]:
		print(await console.run(line))
	for id: String in ["118667", "118668", "118675"]:
		print(await console.run("#view play-%s:%s:orbit:0:0.8:20" % [id, id]))
		print(await console.run("#view top-%s:%s:orbit:0:1.45:22" % [id, id]))
		told(id)
		probe(id)
	print(await console.run("#view wide:118667:orbit:0:0.8:44"))
	var here: String = ""
	for shot: Array in OWN:
		if here != str(shot[1]):
			here = str(shot[1])
			print(await console.run("#view eyes-%s:%s:eyes:0:0" % [here, here]))
			if here == "118664":
				probe(here)
		await own_shot(shot, out)
	print("Capture console: done, pictures in " + out)
	quit(0)

func told(id: String) -> void:
	var view: MapRoomView = app.window.view_of(id)
	print("ROOM ", id, " bridge ", view.bridge, " open ", view.open_sides, " doors ", view.doors, " styles ", view.boundary_styles, " actor ", view.to_local(app.actor.global_position))
	for node: Node in view.find_children("*", "Node3D", true, false):
		var thing := node as Node3D
		if thing.has_meta("pieces") or thing.name in ["ChasmWell", "BridgeModelDeck", "BridgeModel"]:
			print("  ", thing.name, " at ", view.to_local(thing.global_position), " ", thing.get_meta("pieces", ""))
	print("  fates ", view.get_meta(PropFates.META, {}))

func own_shot(shot: Array, out: String) -> void:
	var view: MapRoomView = app.window.view_of(str(shot[1]))
	var camera := Camera3D.new()
	camera.fov = float(shot[4])
	camera.near = 0.05
	view.add_child(camera)
	camera.position = shot[2]
	camera.look_at(view.to_global(shot[3] as Vector3), Vector3.UP)
	var before: Camera3D = root.get_camera_3d()
	camera.current = true
	for _frame: int in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, shot[0]])
	print("wrote %s, camera %s" % [shot[0], root.get_camera_3d() == camera])
	before.current = true
	camera.queue_free()

func probe(id: String) -> void:
	var view: MapRoomView = app.window.view_of(id)
	if view == null:
		print("PROBE ", id, " no view")
		return
	var to_room: Transform3D = view.global_transform.affine_inverse()
	var layers: Array[Node] = app.window.find_children("Side_*", "MultiMeshInstance3D", true, false)
	print("PROBE %s: %d side layers in the window" % [id, layers.size()])
	for line: Array in [["E", Vector3.RIGHT], ["N", Vector3.FORWARD]]:
		var normal: Vector3 = line[1]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var boxes: Array[Array] = []
		for node: Node in layers:
			var layer := node as MultiMeshInstance3D
			var multi: MultiMesh = layer.multimesh
			if multi == null or multi.mesh == null:
				continue
			for at: int in range(multi.instance_count):
				var pose: Transform3D = to_room * layer.global_transform * multi.get_instance_transform(at)
				var box: AABB = pose * multi.mesh.get_aabb()
				if absf(box.get_center().dot(normal) - Grid.SIZE / 2.0) > 3.0 or absf(box.get_center().dot(tangent)) > Grid.SIZE / 2.0 + 1.0:
					continue
				var across: Vector2 = Vector2(box.position.dot(tangent), box.end.dot(tangent))
				var lo: float = minf(minf(box.position.dot(tangent), box.end.dot(tangent)), minf(pose.origin.dot(tangent), pose.origin.dot(tangent)))
				var hi: float = maxf(box.position.dot(tangent), box.end.dot(tangent))
				boxes.append([snappedf(box.position.y, 0.1), lo, hi, str(layer.name), at])
				print("PROBE %s %s %s #%d room %s scale %s yaw %.1f mesh %s box %s across %s" % [id, line[0], layer.name, at, pose.origin, pose.basis.get_scale(),
						rad_to_deg(pose.basis.get_euler().y), multi.mesh.resource_name, box, across])
				print("   own aabb %s surfaces %d" % [multi.mesh.get_aabb(), multi.mesh.get_surface_count()])
				describe_material(layer.material_override)
		boxes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
		for k: int in range(1, boxes.size()):
			if boxes[k][0] == boxes[k - 1][0]:
				print("PROBE %s %s course %.1f: %s #%d to %s #%d gap %.3f (from %.3f to %.3f)" % [id, line[0], boxes[k][0], boxes[k - 1][3], boxes[k - 1][4], boxes[k][3], boxes[k][4],
						float(boxes[k][1]) - float(boxes[k - 1][2]), boxes[k - 1][2], boxes[k][1]])

func describe_material(material: Material) -> void:
	if material == null:
		return
	var shader_material := material as ShaderMaterial
	if shader_material == null or shader_material.shader == null:
		print("   material %s %s" % [material.get_class(), material.resource_name])
		return
	var said: Array[String] = []
	for entry: Dictionary in shader_material.shader.get_shader_uniform_list():
		var value: Variant = shader_material.get_shader_parameter(str(entry["name"]))
		if not value is Object:
			said.append("%s=%s" % [entry["name"], value])
	print("   shader %s %s" % [shader_material.shader.resource_path, ", ".join(said)])
