extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DEBUG_COLOURS: Dictionary[String, String] = {
	"exterior": "e3d3a8", "interior": "6f9ccc", "frame": "5a3d2b", "solid": "8c8c8c", "cutaway": "b0482e",
	"detail": "f0c020", "clear": "30e0e0", "reserve": "e040c0", "leaf": "2f8f3f", "furnishing": "c07830",
}
const CLEAN_COLOURS: Dictionary[String, String] = {
	"plaster": "e8dfcc", "rubble": "9a948a", "timber": "4a3526", "plank": "6a4a30", "glass": "3a4a58", "boards": "8a6a48",
	"stone": "8f8f8a", "shingle": "6b4a3a", "ridge": "5a3a2c", "lead": "707880", "paint": "c8a040", "iron": "303030",
	"oak": "7a5a38", "earth": "6f7a5c",
}
const SEE_THROUGH: Array[String] = ["clear", "reserve"]
const VIEWS: Dictionary[String, Array] = {
	"street": [200.0, 0.32], "back": [20.0, 0.45], "overhead": [180.0, 1.5], "low": [160.0, 0.08], "top": [180.0, 1.55],
	"corner": [225.0, 0.18], "underside": [200.0, -0.9], "section": [0.0, 0.12],
}

var stage: Node3D
var house: Node3D
var clean: bool = false
var roof_off: bool = false
var section: bool = false
var underside: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if not HeadlessWorld.require_drawing("house_lab_view"):
		quit(2)
		return
	var path: String = HeadlessWorld.argument("plan")
	var out: String = HeadlessWorld.argument("out", HeadlessWorld.scratch())
	clean = HeadlessWorld.flag("clean")
	roof_off = HeadlessWorld.argument("roof", "on") == "off"
	var names: PackedStringArray = HeadlessWorld.argument("views", "street,back,overhead,low").split(",")
	var factor: float = float(HeadlessWorld.argument("factor", "1"))
	var tag: String = HeadlessWorld.argument("name", "")
	var text: String = FileAccess.get_file_as_string(path)
	var doc: Dictionary = JSON.parse_string(text) as Dictionary
	if doc.is_empty():
		push_error("house_lab_view: no plan at %s" % path)
		quit(2)
		return
	var mode: String = ("clean" if clean else "debug") + ("-roofoff" if roof_off else "") + tag
	DirAccess.make_dir_recursive_absolute(out)
	var foot: Vector3 = door_foot(doc)
	for name: String in names:
		section = name == "section"
		underside = name == "underside"
		if stage != null:
			stage.free()
		stage = Node3D.new()
		root.add_child(stage)
		var bounds: AABB = build(doc)
		light()
		house.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * factor), foot - foot * factor)
		var file: String = "%s/%s-h%d-%s-%s.png" % [out, str(doc["fixture"]), int(doc["heading"]), mode, name]
		if name == "through":
			await through(doc, file)
			continue
		var view: Array = VIEWS[name]
		await shoot(bounds, float(view[0]), float(view[1]), file)
	quit(0)


func door_foot(doc: Dictionary) -> Vector3:
	for entry: Variant in doc["doors"] as Array:
		var d: Dictionary = entry as Dictionary
		if bool(d.get("exterior", false)):
			return vec(d["foot"])
	for entry: Variant in doc["markers"] as Array:
		if str((entry as Dictionary)["key"]) == "pivot":
			return vec((entry as Dictionary)["at"])
	return Vector3.ZERO


func through(doc: Dictionary, file: String) -> void:
	var n: int = 0
	for entry: Variant in doc["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		if str(p["role"]) != "clear" or n >= 6:
			continue
		var at: Vector3 = vec(p["origin"])
		var yaw: float = deg_to_rad(float(p["yaw"]))
		var normal := Vector3(sin(yaw), 0.0, cos(yaw))
		var camera := Camera3D.new()
		camera.fov = 60.0
		stage.add_child(camera)
		camera.position = at + normal * 7.0 + Vector3.UP * 0.4
		camera.look_at(at - normal * 4.0, Vector3.UP)
		camera.current = true
		for _frame: int in range(8):
			await process_frame
		await RenderingServer.frame_post_draw
		var name: String = file.replace(".png", "-%d.png" % n)
		root.get_texture().get_image().save_png(name)
		print("wrote " + name)
		camera.queue_free()
		n += 1
		await process_frame


func build(doc: Dictionary) -> AABB:
	var bounds := AABB()
	var first: bool = true
	house = Node3D.new()
	stage.add_child(house)
	for entry: Variant in doc["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		var role: String = str(p["role"])
		if role == "anchor" or (clean and role in SEE_THROUGH):
			continue
		if roof_off and str(p.get("group", "")) == "lid":
			continue
		if underside and str(p.get("group", "")) != "lid":
			continue
		var node := MeshInstance3D.new()
		node.mesh = shape(str(p["shape"]), vec(p["size"]), float(p.get("apex", 0.5)))
		node.material_override = material(role, str(p.get("material", "")))
		node.rotation = Vector3(deg_to_rad(float(p["pitch"])), deg_to_rad(float(p["yaw"])), deg_to_rad(float(p.get("roll", 0.0))))
		node.position = vec(p["origin"])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if role in SEE_THROUGH else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		house.add_child(node)
		var box: AABB = node.global_transform * node.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	if section:
		var cut: float = bounds.get_center().z
		for child: Node in house.get_children():
			var mesh := child as MeshInstance3D
			if mesh != null and mesh.position.z > cut:
				mesh.queue_free()
	if not clean:
		for entry: Variant in doc["markers"] as Array:
			marker(entry as Dictionary)
		for entry: Variant in doc["sockets"] as Array:
			dot(vec((entry as Dictionary)["at"]), 0.35, Color("ffe000"))
	if underside:
		return bounds
	var ground := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(bounds.size.x + 30.0, 0.2, bounds.size.z + 30.0)
	ground.mesh = plate
	ground.material_override = MaterialLibrary.standard(Color("6f7a5c"))
	var slope: float = float((doc["inputs"] as Dictionary).get("slope", 0.0))
	ground.position = Vector3(bounds.get_center().x, -0.41, bounds.get_center().z)
	if slope != 0.0:
		var pivot: Vector3 = vec(doc["pivot_local"])
		var turn: float = deg_to_rad(float(doc["heading"]))
		var along := Vector3(cos(turn), 0.0, -sin(turn))
		var height: float = slope * (Vector3(bounds.get_center().x, 0.0, bounds.get_center().z).dot(along) + pivot.x)
		ground.position.y = height - 0.1
		ground.rotation = Vector3(0.0, turn, atan(slope))
	stage.add_child(ground)
	return bounds


func shape(kind: String, size: Vector3, apex: float) -> Mesh:
	if kind == "prism":
		var prism := PrismMesh.new()
		prism.size = size
		prism.left_to_right = apex
		return prism
	var box := BoxMesh.new()
	box.size = size
	return box


func material(role: String, kind: String) -> Material:
	var by_material: bool = clean or role == "cutaway"
	var colour: String = CLEAN_COLOURS.get(kind, "ff00ff") if by_material else DEBUG_COLOURS.get(role, "ff00ff")
	var made: Material = MaterialLibrary.standard(Color(colour))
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
	house.add_child(node)


func bar(at: Vector3, reach: Vector3, colour: Color) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.12, reach.length())
	node.mesh = box
	node.material_override = MaterialLibrary.standard(colour)
	house.add_child(node)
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
