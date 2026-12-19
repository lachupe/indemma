extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Draw = preload("res://tools/lib/house_lab_draw.gd")
const VIEWS: Dictionary[String, Array] = {
	"street": [200.0, 0.32], "back": [20.0, 0.45], "overhead": [180.0, 1.5], "low": [160.0, 0.08], "top": [180.0, 1.55],
	"corner": [225.0, 0.18], "underside": [200.0, -0.9], "section": [0.0, 0.12],
}

const MURAL_FOV: float = 60.0
const MURAL_ROOM: float = 1.4
const MURAL_NEAREST: float = 3.0
const MURAL_FOOT: float = 0.7
const EYE: float = 1.7

var stage: Node3D
var house: Node3D
var clean: bool = false
var roof_off: bool = false
var section: bool = false
var underside: bool = false
var dump: Dictionary = {}
var boxes: Dictionary = {}
var nodes: Dictionary = {}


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
	if not HeadlessWorld.argument("town").is_empty():
		await run_town(out, PackedStringArray(["town-top", "town-street", "town-corner"]) if HeadlessWorld.argument("views").is_empty() else names, factor)
		return
	var text: String = FileAccess.get_file_as_string(path)
	var doc: Dictionary = JSON.parse_string(text) as Dictionary
	if doc.is_empty():
		push_error("house_lab_view: no plan at %s" % path)
		quit(2)
		return
	var mode: String = ("clean" if clean else "debug") + ("-roofoff" if roof_off else "") + tag
	DirAccess.make_dir_recursive_absolute(out)
	var foot: Vector3 = Draw.door_foot(doc)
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
		if name == "murals":
			await murals(doc, file)
			continue
		var view: Array = VIEWS[name]
		await shoot(bounds, float(view[0]), float(view[1]), file)
	quit(0)


func run_town(out: String, names: PackedStringArray, factor: float) -> void:
	var path: String = HeadlessWorld.argument("town")
	dump = Draw.load_dump(Draw.ensure_dump("" if path == "auto" else path))
	if dump.is_empty():
		quit(2)
		return
	clean = HeadlessWorld.flag("clean")
	roof_off = HeadlessWorld.argument("roof", "on") == "off"
	var options: Dictionary = {"clean": clean, "roof_off": roof_off, "section": HeadlessWorld.flag("section")}
	var forced: Dictionary = {}
	for entry: String in HeadlessWorld.values("role"):
		forced[entry.get_slice(":", 0)] = entry.get_slice(":", 1)
	var tag: String = HeadlessWorld.argument("name", "")
	var mode: String = ("clean" if clean else "debug") + ("-roofoff" if roof_off else "") + ("-far" if factor != 1.0 else "") + tag
	DirAccess.make_dir_recursive_absolute(out)
	stage = Node3D.new()
	root.add_child(stage)
	Draw.build_ground(stage, dump)
	nodes = Draw.house_nodes(stage, dump, options)
	var whole := AABB()
	var first: bool = true
	for entry: Variant in dump["houses"] as Array:
		var h: Dictionary = entry as Dictionary
		var key: String = str(h["key"])
		var node: Node3D = nodes[key]
		if forced.has(key):
			Draw.draw_role(node, h, str(forced[key]), options)
		if factor != 1.0 and bool(h["outer"]):
			node.transform = Draw.scaled(node.transform, Draw.door_foot(h), factor)
		boxes[key] = node.transform * Draw.silhouette(h)
		whole = boxes[key] if first else whole.merge(boxes[key])
		first = false
	light()
	for name: String in names:
		var key: String = name.left(name.rfind("-"))
		var view: Array = VIEWS[name.right(name.length() - name.rfind("-") - 1)]
		var bounds: AABB = whole if key == "town" else boxes[key]
		var file: String = "%s/town-%s-%s.png" % [out, name, mode]
		await shoot(bounds, float(view[0]), float(view[1]), file)
	quit(0)


func murals(doc: Dictionary, file: String) -> void:
	var seen: Dictionary = {}
	for entry: Variant in doc["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		var picture: String = str(p.get("picture", ""))
		if picture == "" or seen.has(picture):
			continue
		seen[picture] = true
		var at: Vector3 = house.transform * Draw.vec(p["origin"])
		var size: Vector3 = Draw.vec(p["size"])
		var yaw: float = deg_to_rad(float(p["yaw"]))
		var front := Vector3(sin(yaw), 0.0, cos(yaw)) * signf(float(p.get("facing", 1.0)))
		var camera := Camera3D.new()
		camera.fov = MURAL_FOV
		stage.add_child(camera)
		var away: float = maxf(MURAL_NEAREST, maxf(size.x, size.y * 16.0 / 9.0) * MURAL_ROOM / (2.0 * tan(deg_to_rad(MURAL_FOV / 2.0))))
		var floor_y: float = at.y - size.y / 2.0 - MURAL_FOOT
		var cam_at: Vector3 = at + front * away
		camera.position = Vector3(cam_at.x, floor_y + EYE, cam_at.z)
		camera.look_at(at, Vector3.UP)
		camera.current = true
		for _frame: int in range(8):
			await process_frame
		await RenderingServer.frame_post_draw
		var name: String = file.replace(".png", "-%s.png" % picture)
		root.get_texture().get_image().save_png(name)
		print("wrote " + name)
		camera.queue_free()
		await process_frame


func through(doc: Dictionary, file: String) -> void:
	var n: int = 0
	for entry: Variant in doc["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		if str(p["role"]) != "clear" or n >= 6:
			continue
		var at: Vector3 = Draw.vec(p["origin"])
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
	house = Node3D.new()
	stage.add_child(house)
	var bounds: AABB = Draw.fill(house, doc, {"clean": clean, "roof_off": roof_off, "underside": underside, "section": section})
	if underside:
		return bounds
	var ground := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(bounds.size.x + 30.0, 0.2, bounds.size.z + 30.0)
	ground.mesh = plate
	ground.material_override = MaterialLibrary.standard(Color("6f7a5c"))
	var slope: float = float((doc["inputs"] as Dictionary).get("slope", 0.0))
	var plate_y: float = -0.41
	if slope != 0.0:
		var pivot: Vector3 = Draw.vec(doc["pivot_local"])
		var turn: float = deg_to_rad(float(doc["heading"]))
		var along := Vector3(cos(turn), 0.0, -sin(turn))
		plate_y = slope * (Vector3(bounds.get_center().x, 0.0, bounds.get_center().z).dot(along) + pivot.x) - 0.1
		ground.rotation = Vector3(0.0, turn, atan(slope))
	ground.position = Vector3(bounds.get_center().x, plate_y, bounds.get_center().z)
	stage.add_child(ground)
	return bounds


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
	camera.far = 600.0 + bounds.size.length() * 4.0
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
