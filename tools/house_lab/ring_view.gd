extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const GROUND: Shader = preload("res://tools/house_lab/ring_ground.gdshader")
const SCENE: String = "res://tools/house_lab/bree_ring_view.json"
const GATES: String = "res://data/props/gate_assembly.json"
const PIECES: String = "res://data/props/imported_pieces.json"
const CROWNS: String = "res://data/house_kit/bree_crowns.json"
const LOOK: Array = ["", -1.0, "", [1.0, 1.0, 1.0]]
const SHADE: int = 2
const EYE: float = 1.7
const MIDDLE_FROM: float = 30.0
const FAR_FROM: float = 75.0
const NIGHT_HOUR: float = 23.0
const NIGHT_MOON: float = 0.8
const DECK_PLANKS: int = 24
const DECK_JOISTS: int = 6
const DECK_GAP: float = 0.05

var stage := Node3D.new()
var land: Dictionary = {}
var draw := SideKitDraw.new()
var triangles: int = 0
var torches: Array[OmniLight3D] = []
var stood: Array[Dictionary] = []
var looks: Dictionary[String, Material] = {}
var hung: Array[Dictionary] = []


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if not HeadlessWorld.require_drawing("ring_view"):
		quit(2)
		return
	var out: String = HeadlessWorld.argument("out", HeadlessWorld.scratch())
	DirAccess.make_dir_recursive_absolute(out)
	var doc: Dictionary = TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string(HeadlessWorld.argument("scene", SCENE))))
	if doc.is_empty():
		push_error("ring_view: no scene")
		quit(2)
		return
	KitLoad.mode = KitLoad.Mode.OFFLINE
	root.add_child(stage)
	var lighting := MapLighting.new()
	stage.add_child(lighting)
	var weather := WeatherState.new()
	weather.known = true
	weather.light = "sun"
	lighting.bind(null, weather)
	land = TypedRead.dict(doc, "land")
	lay_land()
	stand_pieces(TypedRead.arr(doc, "pieces"))
	hang_leaves(TypedRead.arr(doc, "leaves"))
	stand_houses(TypedRead.arr(doc, "houses"))
	lay_decks(TypedRead.arr(doc, "decks"))
	stand_torches(TypedRead.arr(doc, "lights"))
	stand_growth(TypedRead.arr(doc, "growth"), TypedRead.dict(doc, "tone"))
	stand_parts(TypedRead.arr(doc, "parts"))
	stand_trees(TypedRead.arr(doc, "trees"))
	stand_props(TypedRead.arr(doc, "props"))
	for said: Variant in TypedRead.arr(doc, "lamps"):
		PropLights.attach_porch(stage, vector_of(said))
	print("CHECK ring_view triangles %d" % triangles)
	var camera := Camera3D.new()
	camera.fov = 52.0
	camera.far = 900.0
	stage.add_child(camera)
	camera.current = true
	lighting.frame(20.0, 25.0, true)
	for _frame: int in 30:
		await process_frame
	lighting.process_mode = Node.PROCESS_MODE_DISABLED
	for view: String in HeadlessWorld.values("view"):
		if view.ends_with(",night") and lighting.clock == null:
			await fall_dark(lighting)
		var said: PackedFloat64Array = view.get_slice(":", 1).split_floats(",")
		var turned: float = said[5] if said.size() > 5 else 0.0
		var night: bool = said.size() > 8 and said[8] > 0.5
		lighting.gloom = said[9] if said.size() > 9 else 0.0
		lighting.first_person = lighting.gloom > 0.0
		lighting.hours = {"daylight": 0.0 if night else 1.0, "twilight": 0.0, "warmth": 0.0, "moon": 0.7 if night else 0.0}
		lighting.snap(BakedRooms.OPEN)
		for torch: OmniLight3D in torches:
			torch.visible = night
		turn_leaves(said[7] if said.size() > 7 else float(HeadlessWorld.argument("open", "62")))
		lighting.sun.rotation_degrees = Vector3(-55.0 if night else -38.0, turned, 0.0)
		var eye := Vector3(said[0], 0.0, said[1])
		eye.y = height(eye) + EYE + (said[6] if said.size() > 6 else 0.0)
		var to := Vector3(said[2], said[3], said[4])
		camera.position = eye
		if lighting.clock != null:
			lighting.carry(eye)
			lighting.apply_lamps(1.0)
		camera.look_at(to, Vector3.UP)
		show_levels(view, eye)
		lighting.sun.directional_shadow_max_distance = 130.0
		for _frame: int in 24:
			await process_frame
		await RenderingServer.frame_post_draw
		var file: String = "%s/%s.png" % [out, view.get_slice(":", 0).get_slice("@", 0)]
		root.get_texture().get_image().save_png(file)
		print("wrote " + file)
	print("CHECK ring_view done, texture memory %d MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20))
	quit(0)


func height(at: Vector3) -> float:
	var x: Array = land["x"]
	var z: Array = land["z"]
	var deep: Array = land["height"]
	var wide := TypedRead.int_val(x[2])
	var i := clampi(roundi((at.x - TypedRead.num_of(x[0])) / TypedRead.num_of(x[1])), 0, wide - 1)
	var j := clampi(roundi((at.z - TypedRead.num_of(z[0])) / TypedRead.num_of(z[1])), 0, TypedRead.int_val(z[2]) - 1)
	return TypedRead.num_of(deep[j * wide + i]) / 100.0


func lay_land() -> void:
	var x: Array = land["x"]
	var z: Array = land["z"]
	var deep: Array = land["height"]
	var soil: Array = land["soil"]
	var litter: Array = TypedRead.arr(land, "litter")
	var mud: Array = TypedRead.arr(land, "mud")
	var ash: Array = TypedRead.arr(land, "ash")
	var wide := TypedRead.int_val(x[2])
	var long := TypedRead.int_val(z[2])
	var points := PackedVector3Array()
	var tones := PackedColorArray()
	var order := PackedInt32Array()
	for j: int in long:
		for i: int in wide:
			var at: int = j * wide + i
			points.append(Vector3(TypedRead.num_of(x[0]) + i * TypedRead.num_of(x[1]), TypedRead.num_of(deep[at]) / 100.0, TypedRead.num_of(z[0]) + j * TypedRead.num_of(z[1])))
			tones.append(Color(TypedRead.num_of(soil[at]) / 9.0, TypedRead.num_of(litter[at]) / 9.0 if at < litter.size() else 0.0,
					TypedRead.num_of(mud[at]) / 9.0 if at < mud.size() else 0.0, 1.0 - (TypedRead.num_of(ash[at]) / 9.0 if at < ash.size() else 0.0)))
			if i > 0 and j > 0:
				order.append_array([at - wide - 1, at - wide, at, at - wide - 1, at, at - 1])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: int in points.size():
		tool.set_color(tones[at])
		tool.add_vertex(points[at])
	for at: int in order:
		tool.add_index(at)
	tool.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = tool.commit()
	var maps: Dictionary = {}
	for parameter: String in LandTable.GROUND_MAPS:
		maps[parameter] = load(LandTable.GROUND_MAPS[parameter]) as Texture
	ground.material_override = MaterialLibrary.shaded_with(GROUND, maps)
	stage.add_child(ground)


func fall_dark(lighting: MapLighting) -> void:
	lighting.clock = WorldClock.new()
	stage.add_child(lighting.clock)
	lighting.clock.set_preview(NIGHT_HOUR, NIGHT_MOON)
	lighting.process_mode = Node.PROCESS_MODE_INHERIT
	for _step: int in 40:
		lighting.advance(0.25)
	await process_frame
	lighting.process_mode = Node.PROCESS_MODE_DISABLED


func triple(row: Dictionary, field: String) -> Vector3:
	return vector_of(TypedRead.arr(row, field))


func vector_of(value: Variant) -> Vector3:
	var said: Array = value
	return Vector3(TypedRead.num_of(said[0]), TypedRead.num_of(said[1]), TypedRead.num_of(said[2]))


func stand_pieces(rows: Array) -> void:
	var laid: Dictionary[String, Array] = {}
	var facts: Dictionary[String, Dictionary] = {}
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var file := TypedRead.text(row, "file")
		var name: String = "kit:" + file
		if row.has("cut"):
			name += ":cut:%.3f:%.3f" % [TypedRead.num(row, "width"), TypedRead.num(row, "cut")]
		elif TypedRead.flag(row, "mirror"):
			name += ":m"
		if row.has("finish"):
			name += "|finish"
		if not laid.has(name):
			laid[name] = []
			facts[name] = {"path": "res://assets/%s.glb" % file, "own": [1.0, 1.0, 1.0], "mirror": TypedRead.flag(row, "mirror")}
			if row.has("finish"):
				facts[name]["finish"] = row["finish"]
			if row.has("cut"):
				facts[name].merge({"cut": row["cut"], "width": row["width"], "height": row["height"]})
		laid[name].append(Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")), triple(row, "at"))
				* Transform3D(Basis.from_scale(triple(row, "scale")), triple(row, "mid")))
	for name: String in laid:
		var mesh: Mesh = draw.mesh_of(name.trim_suffix("|finish"), facts[name])
		if mesh == null:
			push_error("ring_view: no mesh %s" % name)
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = laid[name].size()
		for i: int in laid[name].size():
			var stand: Transform3D = laid[name][i]
			many.set_instance_transform(i, stand)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = (WayLid.finished(mesh, facts[name]["finish"]) if facts[name].has("finish")
				else draw.material_of(mesh, name.trim_suffix("|finish"), LOOK, SHADE, facts[name]))
		stage.add_child(node)
		var each: int = floori(mesh.get_faces().size() / 3.0)
		triangles += each * laid[name].size()
		print("CHECK piece %s x%d, %d triangles, levels %s, %s" % [name, laid[name].size(), each, levels_of(mesh), (node.material_override as ShaderMaterial).shader.resource_path.get_file()])


func stand_growth(rows: Array, said_tone: Dictionary) -> void:
	if rows.is_empty():
		return
	var tone := RoomTone.new()
	var colours: Array = Palette.for_room(said_tone)
	tone.id = TypedRead.text(said_tone, "id")
	tone.region = TypedRead.text(said_tone, "region")
	tone.tint = colours[0]
	tone.saturation = TypedRead.num_of(colours[1])
	var laid: Dictionary[String, Array] = {}
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var kind := TypedRead.text(row, "kind")
		var at := triple(row, "at")
		var key: String = "%s:%d:%d" % [kind, floori(at.x / Grid.SIZE), floori(at.z / Grid.SIZE)]
		if not laid.has(key):
			laid[key] = []
		var tall: float = TypedRead.num(row, "height") / NatureKit.height_of(kind)
		laid[key].append(Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")).scaled(Vector3.ONE * tall), at))
	var told: Dictionary[String, bool] = {}
	for key: String in laid:
		var kind: String = key.get_slice(":", 0)
		var look: Array = DressingLook.of(tone, kind, false, Color.WHITE)
		var mesh: Mesh = look[DressingLook.SHOWN]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = laid[key].size()
		var middle := Vector3.ZERO
		for stand: Transform3D in laid[key]:
			middle += stand.origin / laid[key].size()
		for i: int in laid[key].size():
			var stand: Transform3D = laid[key][i]
			many.set_instance_transform(i, stand.translated(-middle))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = look[DressingLook.MATERIAL]
		node.position = middle
		stage.add_child(node)
		if not told.has(kind):
			told[kind] = true
			print("CHECK growth %s size %s, model waits %s" % [kind, mesh.get_aabb().size, ModelMeshes.is_stand_in(mesh)])


func hang_leaves(rows: Array) -> void:
	var gates := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(GATES)), "assemblies")
	var known := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PIECES)), "pieces")
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var leaves := TypedRead.dict(TypedRead.dict(gates, TypedRead.text(row, "gate")), "leaves")
		var path := TypedRead.text(TypedRead.dict(known, TypedRead.text(leaves, "piece")), "path")
		var mesh: Mesh = WayObject.own_gate_mesh({"path": path})
		if mesh == null:
			push_error("ring_view: no leaf %s" % path)
			continue
		var frame := Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")), triple(row, "at"))
		for side: String in ["left", "right"]:
			var leaf := TypedRead.dict(leaves, side)
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = WayObject.ring_material(mesh, SHADE, true)
			var hinge := triple(leaf, "hinge")
			hinge.z = 0.0
			hung.append({"node": node, "frame": frame, "hinge": hinge, "axis": triple(leaf, "axis"), "stretch": triple(leaf, "stretch"), "offset": triple(leaves, "offset")})
			stage.add_child(node)
			triangles += floori(mesh.get_faces().size() / 3.0)
		print("CHECK leaf %s, levels %s" % [path.get_file(), levels_of(mesh)])


func turn_leaves(degrees: float) -> void:
	for leaf: Dictionary in hung:
		var node: MeshInstance3D = leaf["node"]
		var frame: Transform3D = leaf["frame"]
		var hinge: Vector3 = leaf["hinge"]
		var axis: Vector3 = leaf["axis"]
		var stretch: Vector3 = leaf["stretch"]
		var offset: Vector3 = leaf["offset"]
		node.transform = frame * Transform3D(Basis(axis, deg_to_rad(degrees)) * Basis.from_scale(stretch), hinge) * Transform3D(Basis.IDENTITY, offset)


func levels_of(mesh: Mesh) -> String:
	var said: PackedStringArray = []
	for surface: int in mesh.get_surface_count():
		var facts: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
		var wide: int = 2 if TypedRead.int_of(facts, "vertex_count") <= 65536 else 4
		said.append("full %d" % floori(TypedRead.int_of(facts, "index_count") / 3.0))
		for level: Dictionary in TypedRead.arr(facts, "lods"):
			var order: PackedByteArray = level["index_data"]
			said.append("%d at %.3f m" % [floori(order.size() / (3.0 * wide)), TypedRead.num(level, "edge_length")])
	return ", ".join(said)


func stand_trees(rows: Array) -> void:
	var told: Dictionary[String, bool] = {}
	var colours: Array = Palette.for_room({})
	var tint: Color = colours[0]
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var piece := TypedRead.text(row, "piece")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh == null:
			push_error("ring_view: no tree %s" % piece)
			continue
		var node := MeshInstance3D.new()
		node.mesh = mesh
		for surface: int in mesh.get_surface_count():
			var own: ShaderMaterial = Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, tint, TypedRead.num_of(colours[1]))
			node.set_surface_override_material(surface, RoomTrees.model_material(mesh, surface, tint, TypedRead.num_of(colours[1])) if TypedRead.flag(row, "watch")
				else TreeStand.crown_material(own, "", mesh, surface))
		var share: float = TypedRead.num(row, "height") / mesh.get_aabb().size.y
		node.transform = Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")) * Basis.from_scale(Vector3.ONE * share), triple(row, "at"))
		stage.add_child(node)
		triangles += floori(mesh.get_faces().size() / 3.0)
		if not told.has(piece):
			told[piece] = true
			print("CHECK tree %s, levels %s" % [piece, levels_of(mesh)])


func lay_decks(rows: Array) -> void:
	var boards: Array[StandardMaterial3D] = [MaterialLibrary.standard(Color(0.24, 0.17, 0.11)), MaterialLibrary.standard(Color(0.16, 0.11, 0.07))]
	var plank := BoxMesh.new()
	plank.size = Vector3(Grid.SIZE / DECK_PLANKS - DECK_GAP, 0.12, Grid.SIZE)
	var joist := BoxMesh.new()
	joist.size = Vector3(Grid.SIZE, 0.3, 0.3)
	joist.material = boards[1]
	for said: Variant in rows:
		var middle := triple(TypedRead.dict_of(said), "at")
		for i: int in DECK_PLANKS:
			var across: float = (i + 0.5) * Grid.SIZE / DECK_PLANKS - Grid.SIZE / 2.0
			stand_timber(plank, middle + Vector3(across, -0.06, 0.0), boards[i % boards.size()])
		for i: int in DECK_JOISTS:
			var along: float = (i + 0.5) * Grid.SIZE / DECK_JOISTS - Grid.SIZE / 2.0
			stand_timber(joist, middle + Vector3(0.0, -0.27, along), joist.material)


func stand_timber(mesh: Mesh, at: Vector3, look: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.position = at
	stage.add_child(node)


func stand_torches(rows: Array) -> void:
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var torch := OmniLight3D.new()
		torch.position = triple(row, "at")
		torch.omni_range = TypedRead.num(row, "range")
		torch.light_energy = TypedRead.num(row, "energy")
		torch.light_color = Color(1.0, 0.62, 0.3)
		torch.shadow_enabled = true
		torch.visible = false
		stage.add_child(torch)
		torches.append(torch)


func stand_houses(rows: Array) -> void:
	var crowns := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(CROWNS)), "crowns")
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var file := TypedRead.text(row, "plan")
		var key: String = file.get_file().get_basename() if not file.is_empty() else TypedRead.text(row, "crown")
		var plan := TypedRead.dict(row, "plan_data").duplicate()
		if not plan.is_empty():
			key = TypedRead.text(plan, "key")
		else:
			plan = TypedRead.dict_of(JsonFile.fixed(file)).duplicate() if not file.is_empty() else TypedRead.dict(crowns, key).duplicate()
		if plan.is_empty():
			push_error("ring_view: no house %s" % key)
			continue
		plan["placements"] = TypedRead.arr(plan, "placements") + TypedRead.arr(plan, "miniature_ground")
		var house := MapRoof.new()
		house.name = "House" + key.validate_node_name()
		house.position = triple(row, "at")
		house.scale = Vector3.ONE * TypedRead.num(row, "scale", 1.0)
		stage.add_child(house)
		HouseKitCrown.draw_plans(house, key, [{"crown": plan, "shift": Vector3.ZERO}])
		var each: int = 0
		for node: MeshInstance3D in house.pieces:
			each += floori(node.mesh.get_faces().size() / 3.0)
		triangles += each
		print("CHECK house %s, %d draws, %d triangles" % [key.left(60), house.pieces.size(), each])


func stand_parts(rows: Array) -> void:
	var known: Dictionary[String, Array] = {}
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var file := TypedRead.text(row, "file")
		if not known.has(file):
			var scene := load("res://assets/%s.glb" % file) as PackedScene
			var held: Node = scene.instantiate() if scene != null else null
			var parts: Array[Node] = held.find_children("*", "MeshInstance3D", true, false) if held != null else []
			if held is MeshInstance3D:
				parts.append(held)
			if parts.is_empty():
				push_error("ring_view: no part %s" % file)
				continue
			var near := (parts[0] as MeshInstance3D).mesh as ArrayMesh
			known[file] = [near]
			held.free()
			print("CHECK part %s, %d triangles" % [file, count_of(near)])
		var node := MeshInstance3D.new()
		node.transform = Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")), triple(row, "at"))
		stage.add_child(node)
		stood.append({"node": node, "meshes": known[file], "levels": TypedRead.arr(row, "levels").map(TypedRead.int_val), "about": triple(row, "about"), "look": TypedRead.dict(row, "look")})


func count_of(mesh: Mesh) -> int:
	return floori(mesh.get_faces().size() / 3.0) if mesh.get_surface_count() > 0 else 0


func show_levels(view: String, eye: Vector3) -> void:
	var stated: int = view.get_slice(":", 0).get_slice("@", 1).to_int() if view.get_slice(":", 0).contains("@") else 0
	var drawn: int = 0
	for part: Dictionary in stood:
		var about: Vector3 = part["about"]
		var away: float = about.distance_to(eye)
		var level: int = stated if stated > 0 else (1 if away < MIDDLE_FROM else (2 if away < FAR_FROM else 3))
		var levels: Array = part["levels"]
		var node: MeshInstance3D = part["node"]
		node.visible = level in levels
		if not node.visible:
			continue
		var meshes: Array = part["meshes"]
		node.mesh = meshes[0]
		var look: Dictionary = part["look"]
		for surface: int in node.mesh.get_surface_count():
			node.set_surface_override_material(surface, look_for(TypedRead.arr(look, node.mesh.surface_get_material(surface).resource_name)))
		drawn += count_of(node.mesh)
	if not stood.is_empty():
		print("CHECK view %s, parts %d triangles" % [view.get_slice(":", 0), drawn])


func look_for(said: Array) -> Material:
	var kind := TypedRead.text_of(said[0])
	var paint := TypedRead.text_of(said[1])
	var key: String = kind + ":" + paint
	if not looks.has(key):
		looks[key] = HouseKitCrown.crown_material(kind, paint)
	return looks[key]


func stand_props(rows: Array) -> void:
	var known := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PIECES)), "pieces")
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var piece := TypedRead.text(row, "piece")
		var path: String = TypedRead.text(TypedRead.dict(known, piece), "path") if known.has(piece) else "res://assets/%s.glb" % piece
		var made := load(path) as PackedScene
		if made == null:
			push_error("ring_view: no prop %s" % piece)
			continue
		var node := made.instantiate() as Node3D
		var bounds := AABB()
		var first: bool = true
		for found: Node in node.find_children("*", "MeshInstance3D", true, false):
			var part := found as MeshInstance3D
			var held: AABB = part.transform * part.mesh.get_aabb()
			bounds = held if first else bounds.merge(held)
			first = false
			dye(part, TypedRead.text(row, "tint"))
			triangles += floori(part.mesh.get_faces().size() / 3.0)
		var high: float = TypedRead.num(row, "height")
		var share: float = high / bounds.size.y if high > 0.0 else 1.0
		var middle := bounds.get_center() if high > 0.0 else Vector3.ZERO
		var foot: float = bounds.position.y if high > 0.0 else 0.0
		var seat := Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")) * Basis.from_scale(Vector3.ONE * share), triple(row, "at"))
		node.transform = seat * Transform3D(Basis.IDENTITY, -Vector3(middle.x, foot, middle.z))
		stage.add_child(node)


func dye(part: MeshInstance3D, tint: String) -> void:
	if not tint.begins_with("#"):
		return
	for surface: int in part.mesh.get_surface_count():
		var own := part.mesh.surface_get_material(surface) as BaseMaterial3D
		if own != null:
			var dyed := own.duplicate() as BaseMaterial3D
			dyed.albedo_color = Color(tint)
			part.set_surface_override_material(surface, dyed)
