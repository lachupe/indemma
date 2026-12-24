extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const GROUND: Shader = preload("res://tools/house_lab/ring_ground.gdshader")
const TURF: Shader = preload("res://tools/house_lab/turf.gdshader")
const SCENE: String = "res://tools/house_lab/bree_ring_view.json"
const GATES: String = "res://data/props/gate_assembly.json"
const PIECES: String = "res://data/props/imported_pieces.json"
const CROWNS: String = "res://data/house_kit/bree_crowns.json"
const LOOK: Array = ["", -1.0, "", [1.0, 1.0, 1.0]]
const SHADE: int = 2
const EYE: float = 1.7
const MIDDLE_FROM: float = 30.0
const FAR_FROM: float = 75.0

var stage := Node3D.new()
var land: Dictionary = {}
var draw := SideKitDraw.new()
var triangles: int = 0
var stood: Array[Dictionary] = []
var looks: Dictionary[String, Material] = {}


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
	land = TypedRead.dict(doc, "land")
	lay_land()
	stand_pieces(TypedRead.arr(doc, "pieces"))
	hang_leaves(TypedRead.arr(doc, "leaves"))
	stand_houses(TypedRead.arr(doc, "houses"))
	stand_parts(TypedRead.arr(doc, "parts"))
	stand_trees(TypedRead.arr(doc, "trees"))
	stand_props(TypedRead.arr(doc, "props"))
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
		lighting.sun.rotation_degrees = Vector3(-38.0, turned, 0.0)
		var eye := Vector3(said[0], 0.0, said[1])
		eye.y = height(eye) + EYE + (said[6] if said.size() > 6 else 0.0)
		var to := Vector3(said[2], said[3], said[4])
		camera.position = eye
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
	var wide := TypedRead.int_val(x[2])
	var long := TypedRead.int_val(z[2])
	var points := PackedVector3Array()
	var tones := PackedColorArray()
	var order := PackedInt32Array()
	for j: int in long:
		for i: int in wide:
			var at: int = j * wide + i
			points.append(Vector3(TypedRead.num_of(x[0]) + i * TypedRead.num_of(x[1]), TypedRead.num_of(deep[at]) / 100.0, TypedRead.num_of(z[0]) + j * TypedRead.num_of(z[1])))
			tones.append(Color(TypedRead.num_of(soil[at]) / 9.0, 0.0, 0.0))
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
			known[file] = [near, bolder(near)]
			held.free()
			print("CHECK part %s, %d triangles, %d at the middle level" % [file, count_of(near), count_of(known[file][1] as Mesh)])
		var node := MeshInstance3D.new()
		node.transform = Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")), triple(row, "at"))
		stage.add_child(node)
		stood.append({"node": node, "meshes": known[file], "levels": TypedRead.arr(row, "levels").map(TypedRead.int_val), "about": triple(row, "about"), "look": TypedRead.dict(row, "look")})


func count_of(mesh: Mesh) -> int:
	return floori(mesh.get_faces().size() / 3.0) if mesh.get_surface_count() > 0 else 0


func bolder(mesh: ArrayMesh) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for at: int in range(0, order.size(), 3):
			if tones[order[at]].a > 0.5:
				kept.append_array([order[at], order[at + 1], order[at + 2]])
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(made.get_surface_count() - 1, mesh.surface_get_material(surface))
	return made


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
		node.mesh = meshes[1 if level == 2 else 0]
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
		if kind == "turf":
			var maps: Dictionary = {}
			for parameter: String in LandTable.GROUND_MAPS:
				maps[parameter] = load(LandTable.GROUND_MAPS[parameter]) as Texture
			looks[key] = MaterialLibrary.shaded_with(TURF, maps)
		else:
			looks[key] = HouseKitCrown._crown_material(kind, paint)
	return looks[key]


func stand_trees(rows: Array) -> void:
	var colours: Array = Palette.for_room({})
	var tint: Color = colours[0]
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var mesh: Mesh = NatureMeshes.mesh(TypedRead.text(row, "piece"))
		if mesh == null:
			push_error("ring_view: no tree %s" % TypedRead.text(row, "piece"))
			continue
		var node := MeshInstance3D.new()
		node.mesh = mesh
		for surface: int in mesh.get_surface_count():
			var own: ShaderMaterial = Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, tint, TypedRead.num_of(colours[1]))
			node.set_surface_override_material(surface, TreeStand.crown_material(own, "", mesh, surface))
		var share: float = TypedRead.num(row, "height") / mesh.get_aabb().size.y
		node.transform = Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")) * Basis.from_scale(Vector3.ONE * share), triple(row, "at"))
		stage.add_child(node)
		triangles += count_of(mesh)


func stand_props(rows: Array) -> void:
	var known := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PIECES)), "pieces")
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var piece := TypedRead.text(row, "piece")
		var made := load(TypedRead.text(TypedRead.dict(known, piece), "path", "res://assets/%s.glb" % piece)) as PackedScene
		if made == null:
			push_error("ring_view: no prop %s" % piece)
			continue
		var node := made.instantiate() as Node3D
		var bounds := AABB()
		var parts: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
		for found: Node in parts:
			var part := found as MeshInstance3D
			var held: AABB = part.transform * part.mesh.get_aabb()
			bounds = held if found == parts[0] else bounds.merge(held)
			triangles += count_of(part.mesh)
		var share: float = TypedRead.num(row, "height") / bounds.size.y
		var middle := bounds.get_center()
		node.transform = Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")) * Basis.from_scale(Vector3.ONE * share), triple(row, "at")) * Transform3D(Basis.IDENTITY, -Vector3(middle.x, bounds.position.y, middle.z))
		stage.add_child(node)
