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

var stage := Node3D.new()
var land: Dictionary = {}
var draw := SideKitDraw.new()
var triangles: int = 0
var torches: Array[OmniLight3D] = []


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
		var said: PackedFloat64Array = view.get_slice(":", 1).split_floats(",")
		var turned: float = said[5] if said.size() > 5 else 0.0
		var night: bool = said.size() > 7 and said[7] > 0.5
		lighting.gloom = said[8] if said.size() > 8 else 0.0
		lighting.first_person = lighting.gloom > 0.0
		lighting.hours = {"daylight": 0.0 if night else 1.0, "twilight": 0.0, "warmth": 0.0, "moon": 0.7 if night else 0.0}
		lighting.snap(BakedRooms.OPEN)
		for torch: OmniLight3D in torches:
			torch.visible = night
		lighting.sun.rotation_degrees = Vector3(-55.0 if night else -38.0, turned, 0.0)
		var eye := Vector3(said[0], 0.0, said[1])
		eye.y = height(eye) + EYE + (said[6] if said.size() > 6 else 0.0)
		var to := Vector3(said[2], said[3], said[4])
		camera.position = eye
		camera.look_at(to, Vector3.UP)
		lighting.sun.directional_shadow_max_distance = 130.0
		for _frame: int in 24:
			await process_frame
		await RenderingServer.frame_post_draw
		var file: String = "%s/%s.png" % [out, view.get_slice(":", 0)]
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


func triple(row: Dictionary, field: String) -> Vector3:
	var said: Array = TypedRead.arr(row, field)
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
		if not laid.has(name):
			laid[name] = []
			facts[name] = {"path": "res://assets/%s.glb" % file, "own": [1.0, 1.0, 1.0], "mirror": TypedRead.flag(row, "mirror")}
			if row.has("cut"):
				facts[name].merge({"cut": row["cut"], "width": row["width"], "height": row["height"]})
		laid[name].append(Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")), triple(row, "at"))
				* Transform3D(Basis.from_scale(triple(row, "scale")), triple(row, "mid")))
	for name: String in laid:
		var mesh: Mesh = draw.mesh_of(name, facts[name])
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
		node.material_override = draw.material_of(mesh, name, LOOK, SHADE, facts[name])
		stage.add_child(node)
		var each: int = floori(mesh.get_faces().size() / 3.0)
		triangles += each * laid[name].size()
		print("CHECK piece %s x%d, %d triangles, %s" % [name, laid[name].size(), each, (node.material_override as ShaderMaterial).shader.resource_path.get_file()])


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
	var open: float = deg_to_rad(float(HeadlessWorld.argument("open", "62")))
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
			node.transform = frame * Transform3D(Basis(triple(leaf, "axis"), open) * Basis.from_scale(triple(leaf, "stretch")), hinge) \
					* Transform3D(Basis.IDENTITY, triple(leaves, "offset"))
			stage.add_child(node)
			triangles += floori(mesh.get_faces().size() / 3.0)


func lay_decks(rows: Array) -> void:
	var boards := StandardMaterial3D.new()
	boards.albedo_color = Color(0.2, 0.15, 0.11)
	boards.roughness = 1.0
	var slab := BoxMesh.new()
	slab.size = Vector3(Grid.SIZE, 0.3, Grid.SIZE)
	slab.material = boards
	for said: Variant in rows:
		var node := MeshInstance3D.new()
		node.mesh = slab
		node.position = triple(TypedRead.dict_of(said), "at") - Vector3(0.0, 0.15, 0.0)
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
		var key := TypedRead.text(row, "crown")
		var plan := TypedRead.dict(crowns, key).duplicate()
		plan["placements"] = TypedRead.arr(plan, "placements") + TypedRead.arr(plan, "miniature_ground")
		var house := MapRoof.new()
		house.name = "House" + key
		house.position = triple(row, "at")
		stage.add_child(house)
		HouseKitCrown.draw_plans(house, key, [{"crown": plan, "shift": Vector3.ZERO}])
