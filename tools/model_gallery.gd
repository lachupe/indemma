extends SceneTree

# Model gallery sheets for a purely aesthetic review: per sheet, rows of today's code-drawn piece beside the candidate models,
# each scaled into one cell and labelled.
#
#     ./run.sh --script tools/model_gallery.gd -- --spec=SHEETS.json --out=DIR
#
# SHEETS.json: {"sheets": [{"name", "title", "rows": [{"label", "items": [ITEM, ...]}]}]}. An ITEM is {"glb": "res://..."} or
# {"code": "stand_in", "kind", "seed"}, {"code": "barrier_rock", "variant", "light"}, {"code": "growth_stem", "kind", "variant"},
# {"code": "wall_piece", "piece", "look"}, {"code": "low_wall", "style"}, with an optional "label". Writes DIR/NAME.png per sheet.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const CELL: float = 4.0
const FIT: float = 3.2
const SIZE := Vector2i(1920, 1080)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(HeadlessWorld.argument("spec")))
	var out: String = HeadlessWorld.argument("out")
	if not spec is Dictionary or out.is_empty():
		push_error("model_gallery: --spec=FILE (a JSON with sheets) and --out=DIR are needed")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = SIZE
	var failed: int = 0
	for sheet: Dictionary in (spec as Dictionary).get("sheets", []):
		var stage := Node3D.new()
		root.add_child(stage)
		failed += lay_sheet(stage, sheet)
		await frames(6)
		var path: String = out.path_join("%s.png" % sheet["name"])
		root.get_texture().get_image().save_png(path)
		print("model_gallery: wrote %s" % path)
		stage.queue_free()
		await frames(2)
	quit(1 if failed > 0 else 0)

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame
	await RenderingServer.frame_post_draw

func lay_sheet(stage: Node3D, sheet: Dictionary) -> int:
	var rows: Array = sheet.get("rows", [])
	var widest: int = 1
	for row: Dictionary in rows:
		widest = maxi(widest, (row.get("items", []) as Array).size())
	var failed: int = 0
	for r: int in range(rows.size()):
		var row: Dictionary = rows[r]
		var z: float = r * CELL * 1.25
		stage.add_child(label(str(row.get("label", "")), Vector3(-CELL * 1.0, 0.3, z), 1.2, Color(1.0, 0.85, 0.5)))
		var items: Array = row.get("items", [])
		for i: int in range(items.size()):
			var item: Dictionary = items[i]
			var at := Vector3(i * CELL, 0.0, z)
			var piece: Node3D = make(item)
			if piece == null:
				failed += 1
				print("model_gallery: MISSING %s in %s" % [item_name(item), sheet["name"]])
				stage.add_child(label("MISSING\n" + item_name(item), at + Vector3.UP, 0.6, Color(1.0, 0.3, 0.3)))
				continue
			stage.add_child(piece)
			fit(piece, at)
			var colour := Color(0.75, 0.9, 1.0) if item.has("code") else Color(1, 1, 1)
			stage.add_child(label(str(item.get("label", item_name(item))), at + Vector3(0, -0.05, CELL * 0.42), 0.5, colour))
	var across: float = (widest - 1) * CELL
	var deep: float = maxf(rows.size() - 1, 0) * CELL * 1.25
	stage.add_child(label(str(sheet.get("title", sheet["name"])), Vector3(across / 2.0, 0.2, -CELL * 0.95), 1.1, Color(1, 1, 1), false))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(across + CELL * 4.0, deep + CELL * 4.0)
	ground.mesh = plane
	ground.position = Vector3(across / 2.0, -0.01, deep / 2.0)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.32, 0.33, 0.31)
	ground.material_override = grey
	stage.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.13, 0.14, 0.16)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.56, 0.6)
	env.environment.ambient_light_energy = 0.7
	stage.add_child(env)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var middle := Vector3(across / 2.0 - CELL * 0.4, 0.0, deep / 2.0 - CELL * 0.15)
	camera.size = maxf((across + CELL * 3.0) * float(SIZE.y) / float(SIZE.x), (deep + CELL * 3.6) * 0.8)
	camera.position = middle + Vector3(0, 60.0, 45.0)
	stage.add_child(camera)
	camera.look_at(middle, Vector3.UP)
	camera.current = true
	return failed

func item_name(item: Dictionary) -> String:
	if item.has("glb"):
		return str(item["glb"]).get_file().get_basename()
	var parts: PackedStringArray = ["code: " + str(item["code"])]
	for key: String in ["kind", "piece", "look", "style", "variant", "seed"]:
		if item.has(key):
			parts.append(str(item[key]))
	return " ".join(parts)

func make(item: Dictionary) -> Node3D:
	if item.has("glb"):
		var scene: PackedScene = load(str(item["glb"])) as PackedScene if ResourceLoader.exists(str(item["glb"])) else null
		return scene.instantiate() as Node3D if scene != null else null
	var mesh: Mesh = null
	match str(item["code"]):
		"stand_in":
			mesh = StandIns.mesh(str(item["kind"]), int(item.get("seed", 0)))
		"barrier_rock":
			mesh = BarrierRocks.mesh(int(item.get("variant", 0)), bool(item.get("light", false)))
		"growth_stem":
			mesh = GrowthStems.mesh(str(item["kind"]), int(item.get("variant", 0)))
		"wall_piece":
			mesh = WallPieces.mesh(str(item["piece"]), str(item.get("look", "")))
		"low_wall":
			mesh = LowWallRun.mesh(str(item["style"]))
	if mesh == null:
		return null
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	match str(item["code"]):
		"barrier_rock":
			shown.material_override = BarrierRocks.material()
		"stand_in":
			shown.material_override = MaterialLibrary.standard(StandIns.TINT[str(item["kind"])])
		"growth_stem":
			shown.material_override = MaterialLibrary.standard(GrowthStems.tone_of(str(item["kind"])))
	return shown

func fit(piece: Node3D, at: Vector3) -> void:
	var box: AABB = bounds(piece, Transform3D.IDENTITY)
	var largest: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	var scale: float = FIT / largest if largest > 0.001 else 1.0
	piece.scale = Vector3.ONE * scale
	var centre: Vector3 = box.get_center() * scale
	piece.position = at - Vector3(centre.x, box.position.y * scale, centre.z)

func bounds(node: Node, frame: Transform3D) -> AABB:
	var here: Transform3D = frame * ((node as Node3D).transform if node is Node3D else Transform3D.IDENTITY)
	var box := AABB()
	var any: bool = false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		box = here * (node as MeshInstance3D).mesh.get_aabb()
		any = true
	for child: Node in node.get_children():
		var inner: AABB = bounds(child, here)
		if inner.size != Vector3.ZERO:
			box = inner if not any else box.merge(inner)
			any = true
	return box

func label(text: String, at: Vector3, size: float, colour: Color, wrap: bool = true) -> Label3D:
	var shown := Label3D.new()
	shown.text = text.replace("_", " ")
	if wrap:
		shown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		shown.width = CELL / (0.01 * size)
	shown.position = at
	shown.pixel_size = 0.01 * size
	shown.font_size = 64
	shown.outline_size = 12
	shown.modulate = colour
	shown.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shown.no_depth_test = true
	return shown
