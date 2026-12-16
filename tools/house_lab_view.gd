extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DEBUG_COLOURS: Dictionary[String, String] = {
	"exterior": "e3d3a8", "interior": "6f9ccc", "frame": "5a3d2b", "solid": "8c8c8c", "cutaway": "b0482e",
	"detail": "f0c020", "clear": "30e0e0", "reserve": "e040c0",
}
const CLEAN_COLOURS: Dictionary[String, String] = {
	"exterior": "e8dfcc", "interior": "e8dfcc", "frame": "4a3526", "solid": "9a948a", "cutaway": "6b4a3a", "detail": "c8a040",
}
const SEE_THROUGH: Array[String] = ["clear", "reserve"]
const VIEWS: Array[Array] = [["street", 200.0, 0.32], ["back", 20.0, 0.45], ["overhead", 180.0, 1.5], ["low", 160.0, 0.08]]

var stage: Node3D
var clean: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if not HeadlessWorld.require_drawing("house_lab_view"):
		quit(2)
		return
	var path: String = HeadlessWorld.argument("plan")
	var out: String = HeadlessWorld.argument("out", HeadlessWorld.scratch())
	clean = HeadlessWorld.flag("clean")
	var text: String = FileAccess.get_file_as_string(path)
	var doc: Dictionary = JSON.parse_string(text) as Dictionary
	if doc.is_empty():
		push_error("house_lab_view: no plan at %s" % path)
		quit(2)
		return
	stage = Node3D.new()
	root.add_child(stage)
	var bounds: AABB = build(doc)
	light()
	var mode: String = "clean" if clean else "debug"
	DirAccess.make_dir_recursive_absolute(out)
	for view: Array in VIEWS:
		var file: String = "%s/%s-h%d-%s-%s.png" % [out, str(doc["fixture"]), int(doc["heading"]), mode, str(view[0])]
		await shoot(bounds, float(view[1]), float(view[2]), file)
	quit(0)


func build(doc: Dictionary) -> AABB:
	var bounds := AABB()
	var first: bool = true
	for entry: Variant in doc["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		var role: String = str(p["role"])
		if role == "anchor" or (clean and role in SEE_THROUGH):
			continue
		var node := MeshInstance3D.new()
		node.mesh = shape(str(p["shape"]), vec(p["size"]))
		node.material_override = material(role)
		node.rotation = Vector3(deg_to_rad(float(p["pitch"])), deg_to_rad(float(p["yaw"])), 0.0)
		node.position = vec(p["origin"])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if role in SEE_THROUGH else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		stage.add_child(node)
		var box: AABB = node.global_transform * node.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	if not clean:
		for entry: Variant in doc["markers"] as Array:
			marker(entry as Dictionary)
		for entry: Variant in doc["sockets"] as Array:
			dot(vec((entry as Dictionary)["at"]), 0.35, Color("ffe000"))
	var ground := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(bounds.size.x + 30.0, 0.2, bounds.size.z + 30.0)
	ground.mesh = plate
	ground.material_override = MaterialLibrary.standard(Color("6f7a5c"))
	ground.position = Vector3(bounds.get_center().x, -0.41, bounds.get_center().z)
	stage.add_child(ground)
	return bounds


func shape(kind: String, size: Vector3) -> Mesh:
	if kind == "prism":
		var prism := PrismMesh.new()
		prism.size = size
		return prism
	var box := BoxMesh.new()
	box.size = size
	return box


func material(role: String) -> Material:
	var table: Dictionary[String, String] = CLEAN_COLOURS if clean else DEBUG_COLOURS
	var made: Material = MaterialLibrary.standard(Color(table.get(role, "ff00ff")))
	return MaterialLibrary.see_through(made, 0.3) if role in SEE_THROUGH else made


func marker(m: Dictionary) -> void:
	var kind: String = str(m["kind"])
	if kind == "joint":
		dot(vec(m["at"]), 0.18, Color("101010"))
	elif kind == "pivot":
		dot(vec(m["at"]), 0.5, Color("ff2020"))
	elif kind == "axes":
		var at: Vector3 = vec(m["at"])
		var turn := Basis(Vector3.UP, deg_to_rad(float(m["yaw"])))
		bar(at, turn * Vector3.RIGHT * 2.0, Color("ff3030"))
		bar(at, Vector3.UP * 2.0, Color("30c030"))
		bar(at, turn * Vector3.BACK * 2.0, Color("3050ff"))


func dot(at: Vector3, radius: float, colour: Color) -> void:
	var node := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	node.mesh = ball
	node.material_override = MaterialLibrary.standard(colour)
	node.position = at
	stage.add_child(node)


func bar(at: Vector3, reach: Vector3, colour: Color) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.12, reach.length())
	node.mesh = box
	node.material_override = MaterialLibrary.standard(colour)
	stage.add_child(node)
	node.look_at_from_position(at + reach * 0.5, at + reach, Vector3.UP if absf(reach.normalized().y) < 0.9 else Vector3.RIGHT)


func light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(-35.0), 0.0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("c8d4e0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b0b0b0")
	env.ambient_light_energy = 0.6
	sky.environment = env
	stage.add_child(sky)


func shoot(bounds: AABB, bearing: float, pitch: float, file: String) -> void:
	var camera := Camera3D.new()
	camera.fov = 40.0
	camera.far = 600.0
	stage.add_child(camera)
	var centre: Vector3 = bounds.get_center()
	var reach: float = bounds.size.length() * 1.25 + 6.0
	var flat := Vector3(sin(deg_to_rad(bearing)), 0.0, cos(deg_to_rad(bearing)))
	var eye: Vector3 = centre + flat * cos(pitch) * reach + Vector3.UP * (sin(pitch) * reach + 1.6)
	camera.position = eye
	camera.look_at(centre, Vector3.UP if pitch < 1.4 else Vector3.FORWARD)
	camera.current = true
	for _frame: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(file)
	print("wrote " + file)
	camera.queue_free()
	await process_frame


func vec(value: Variant) -> Vector3:
	var a: Array = value as Array
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
