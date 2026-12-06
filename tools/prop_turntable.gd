extends SceneTree



const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DEFAULT_KINDS: String = "cobweb,cocoon,cocoon:ground,cocoon:eggs,corpse"
const BEARINGS: Array[int] = [0, 90, 180, 270]
const CLOSE_PITCH: float = 0.35
const PLAY_PITCH: float = 0.7
const PLAY_DISTANCE: float = 12.0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var out: String = HeadlessWorld.argument("out", "")
	var size: int = int(HeadlessWorld.argument("size", "800"))
	if out.is_empty():
		push_error("Give --out=")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(size, size)
	var stage := Node3D.new()
	root.add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("1c1d1f")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("8d8f95")
	environment.environment.ambient_light_energy = 0.7
	stage.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(-35.0), 0.0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color("5a5448")
	ground.mesh = plane
	ground.material_override = floor_material
	stage.add_child(ground)
	var wall := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(6.0, 4.0, 0.3)
	wall.mesh = slab
	wall.material_override = floor_material
	wall.position = Vector3(0.0, 2.0, -0.6)
	stage.add_child(wall)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	camera.near = 0.05
	camera.far = 200.0
	var taken: int = 0
	for spec: String in String(HeadlessWorld.argument("kinds", DEFAULT_KINDS)).split(","):
		var parts: PackedStringArray = spec.split(":")
		var view := RoomObjectView.new()
		stage.add_child(view)
		view.build(parts[0], parts[1] if parts.size() > 1 else "")
		var stem: String = spec.replace(":", "-")
		var middle := Vector3(0.0, 1.2, 0.0)
		for bearing: int in BEARINGS:
			place_camera(camera, middle, bearing, CLOSE_PITCH, 4.5)
			taken += await snap(out, "%s-%d" % [stem, bearing])
		place_camera(camera, middle, 20, PLAY_PITCH, PLAY_DISTANCE)
		taken += await snap(out, "%s-play" % stem)
		view.queue_free()
		await process_frame
	print("prop_turntable: %d pictures in %s" % [taken, out])
	quit(0)

func place_camera(camera: Camera3D, middle: Vector3, bearing: int, pitch: float, distance: float) -> void:
	var yaw: float = deg_to_rad(bearing)
	camera.position = middle + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	camera.look_at(middle)

func snap(out: String, name: String) -> int:
	for frame: int in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	return 1
