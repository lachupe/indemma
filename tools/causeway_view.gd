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
	for line: Array in [["E", Vector3.RIGHT], ["N", Vector3.FORWARD]]:
		var normal: Vector3 = line[1]
		var shown: int = 0
		for node: Node in view.find_children("*", "VisualInstance3D", true, false):
			var thing := node as VisualInstance3D
			if thing is Label3D or not thing.is_visible_in_tree() or shown >= 400:
				continue
			var box: AABB = to_room * thing.global_transform * thing.get_aabb()
			var near: float = box.get_center().dot(normal)
			if absf(near - Grid.SIZE / 2.0) > 3.0:
				continue
			shown += 1
			print("PROBE %s %s %s %s box %s" % [id, line[0], view.get_path_to(thing), thing.get_class(), box])
			var here: Transform3D = to_room * thing.global_transform
			print("   world %s room %s scale %s yaw %.1f" % [thing.global_transform.origin, here.origin, here.basis.get_scale(), rad_to_deg(here.basis.get_euler().y)])
			if thing is MeshInstance3D:
				describe_mesh(thing as MeshInstance3D)
			elif thing is MultiMeshInstance3D:
				describe_multi(thing as MultiMeshInstance3D, to_room, normal)

func describe_mesh(node: MeshInstance3D) -> void:
	var mesh: Mesh = node.mesh
	if mesh == null:
		return
	print("   mesh %s path %s own aabb %s surfaces %d" % [mesh.resource_name, mesh.resource_path, mesh.get_aabb(), mesh.get_surface_count()])
	describe_material(node.material_override)
	for surface: int in range(mesh.get_surface_count()):
		describe_material(node.get_active_material(surface))

func describe_multi(node: MultiMeshInstance3D, to_room: Transform3D, normal: Vector3) -> void:
	var multi: MultiMesh = node.multimesh
	if multi == null or multi.mesh == null:
		return
	print("   multimesh %s count %d own aabb %s" % [multi.mesh.resource_name, multi.instance_count, multi.mesh.get_aabb()])
	describe_material(node.material_override)
	for at: int in range(multi.instance_count):
		var pose: Transform3D = to_room * node.global_transform * multi.get_instance_transform(at)
		if absf(pose.origin.dot(normal) - Grid.SIZE / 2.0) < 3.0:
			print("   inst %d room %s scale %s yaw %.1f" % [at, pose.origin, pose.basis.get_scale(), rad_to_deg(pose.basis.get_euler().y)])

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
