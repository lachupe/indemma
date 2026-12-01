extends SceneTree

# Before/after pictures of the Meshy overgrown watchtower (building:overgrown-watchtower), the model EntranceModels
# "ruined_tower" picks, each alone on a plain ground under a noon light, from two sides. Off screen only:
#
#   xvfb-run -a -s "-screen 0 1024x1024x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/overgrown_tower_capture.gd -- --out=<folder> --before=<GLB before the recolour> --after=<GLB>
#
# Writes OUT/before-1.png, before-2.png, after-1.png, after-2.png. The GLBs are read from disk as they are.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		return null
	return doc.generate_scene(state) as Node3D

func run() -> void:
	var out: String = HeadlessWorld.argument("out", "")
	root.size = Vector2i(1024, 1024)
	var stage := Node3D.new()
	root.add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("9aa3a6")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("c9ccc4")
	environment.environment.ambient_light_energy = 0.6
	stage.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(-35.0), 0.0)
	stage.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200.0, 200.0)
	ground.mesh = plane
	stage.add_child(ground)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	for name: String in ["before", "after"]:
		var model: Node3D = load_glb(HeadlessWorld.argument(name, ""))
		if model == null:
			push_error("cannot load " + name)
			continue
		stage.add_child(model)
		var box := AABB()
		var first := true
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var instance := node as MeshInstance3D
			var part: AABB = instance.global_transform * instance.get_aabb()
			box = part if first else box.merge(part)
			first = false
		model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		var reach: float = maxf(box.size.length(), 0.01)
		var middle := Vector3(0.0, box.size.y * 0.5, 0.0)
		camera.near = reach * 0.01
		camera.far = reach * 20.0
		var views: Array[Vector3] = [Vector3(0.75, 0.35, 1.0), Vector3(-1.0, 0.25, 0.4)]
		for i: int in range(views.size()):
			camera.position = middle + views[i].normalized() * reach * 1.1
			camera.look_at(middle)
			for frame: int in range(4):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s-%d.png" % [out, name, i + 1])
		model.queue_free()
		await process_frame
	print("overgrown_tower_capture: done in ", out)
	quit(0)
