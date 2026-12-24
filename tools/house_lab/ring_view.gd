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
const CANOPY: Shader = preload("res://tools/house_lab/ring_canopy.gdshader")
const BLADES: Shader = preload("res://tools/house_lab/ring_blades.gdshader")
const TREE_TINT := Color(1.06, 1.03, 0.9)
const DOMES_TO: float = 480.0
const SECTORS: int = 12
const SHEET_FROM: float = 760.0
const SHEET_RINGS: int = 34
const LEAF_TINT := Color(1.12, 1.06, 0.72)
const CRYSTAL := Color(0.86, 0.94, 1.0)
const LEVEL_DISTANCES: Array[float] = [6.0, 20.0, 45.0, 90.0, 180.0]

var stage := Node3D.new()
var land: Dictionary = {}
var draw := SideKitDraw.new()
var triangles: int = 0
var stood: Dictionary[String, GeometryInstance3D] = {}
var slots: bool = false
var canopy: ShaderMaterial
var unbent: Dictionary[String, Mesh] = {}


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
	slots = TypedRead.flag(doc, "slots")
	lay_land()
	stand_pieces(TypedRead.arr(doc, "pieces"))
	hang_leaves(TypedRead.arr(doc, "leaves"))
	stand_houses(TypedRead.arr(doc, "houses"))
	stand_known(TypedRead.arr(doc, "known"))
	stand_figures(TypedRead.arr(doc, "figures"))
	hang_lights(TypedRead.arr(doc, "lights"))
	lay_water(TypedRead.arr(doc, "water"))
	lay_forest(TypedRead.dict(doc, "forest"))
	if doc.has("focus"):
		RenderingServer.global_shader_parameter_set(&"focus_point", triple(doc, "focus"))
	print("CHECK ring_view triangles %d" % triangles)
	var camera := Camera3D.new()
	camera.fov = 52.0
	camera.far = 12000.0 if doc.has("forest") else 900.0
	stage.add_child(camera)
	camera.current = true
	lighting.frame(20.0, 25.0, true)
	for _frame: int in 30:
		await process_frame
	lighting.process_mode = Node.PROCESS_MODE_DISABLED
	if canopy != null:
		canopy.set_shader_parameter("haze", lighting.shown.get("horizon", SkyModel.DAY_HORIZON))
	for view: String in HeadlessWorld.values("view"):
		var said: PackedFloat64Array = view.get_slice(":", 1).split_floats(",")
		var turned: float = said[5] if said.size() > 5 else 0.0
		lighting.sun.rotation_degrees = Vector3(-38.0, turned, 0.0)
		var eye := Vector3(said[0], 0.0, said[1])
		eye.y = height(eye) + EYE + (said[6] if said.size() > 6 else 0.0)
		var to := Vector3(said[2], said[3], said[4])
		RenderingServer.global_shader_parameter_set(&"canopy_open", said[7] if said.size() > 7 else 0.0)
		camera.position = eye
		camera.look_at(to, Vector3.UP)
		lighting.sun.directional_shadow_max_distance = 130.0
		for _frame: int in 24:
			await process_frame
		await RenderingServer.frame_post_draw
		var file: String = "%s/%s.png" % [out, view.get_slice(":", 0)]
		root.get_texture().get_image().save_png(file)
		print("wrote " + file)
	if HeadlessWorld.flag("levels"):
		await measure_levels(camera)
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
	if land.has("road"):
		var road := TypedRead.arr(land, "road")
		maps["road"] = Vector2(TypedRead.num_of(road[0]), TypedRead.num_of(road[1]))
	ground.material_override = MaterialLibrary.shaded_with(GROUND, maps)
	stage.add_child(ground)


func triple(row: Dictionary, field: String) -> Vector3:
	var said: Array = TypedRead.arr(row, field)
	return Vector3(TypedRead.num_of(said[0]), TypedRead.num_of(said[1]), TypedRead.num_of(said[2]))


func stand_pieces(rows: Array) -> void:
	var laid: Dictionary[String, Array] = {}
	var facts: Dictionary[String, Dictionary] = {}
	var wears: Dictionary[String, String] = {}
	var bends: Dictionary[String, float] = {}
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
			wears[name] = TypedRead.text(row, "wear")
			if row.has("bend"):
				bends[name] = TypedRead.num(row, "bend")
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
		if bends.has(name):
			unbent[name] = mesh
			mesh = bent(mesh, bends[name])
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = laid[name].size()
		for i: int in laid[name].size():
			var stand: Transform3D = laid[name][i]
			many.set_instance_transform(i, stand)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = worn_material(mesh, wears[name]) if not wears[name].is_empty() else draw.material_of(mesh, name, LOOK, SHADE, facts[name])
		if slots and wears[name].is_empty():
			(node.material_override as ShaderMaterial).shader = Palette.HOUSE_WALL
		stage.add_child(node)
		stood[name] = node
		var each: int = floori(mesh.get_faces().size() / 3.0)
		triangles += each * laid[name].size()
		var worn := node.material_override as ShaderMaterial
		print("CHECK piece %s x%d, %d triangles, %s" % [name, laid[name].size(), each, worn.shader.resource_path.get_file() if worn != null else "standard"])


func bent(mesh: Mesh, radius: float) -> ArrayMesh:
	var whole: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = whole[Mesh.ARRAY_NORMAL]
	for i: int in points.size():
		var turn := Basis(Vector3.UP, points[i].x / radius)
		points[i] = turn * Vector3(0.0, points[i].y, radius + points[i].z)
		normals[i] = turn * normals[i]
	var fresh: Array = []
	fresh.resize(Mesh.ARRAY_MAX)
	fresh[Mesh.ARRAY_VERTEX] = points
	fresh[Mesh.ARRAY_NORMAL] = normals
	fresh[Mesh.ARRAY_COLOR] = whole[Mesh.ARRAY_COLOR]
	fresh[Mesh.ARRAY_INDEX] = whole[Mesh.ARRAY_INDEX]
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fresh)
	return made


func worn_material(mesh: Mesh, wear: String) -> Material:
	if wear == "leaves":
		return leaf_material(mesh, LEAF_TINT)
	if wear == "mallorn":
		return leaf_material(NatureMeshes.mesh("trees_1119_mallorn"), TREE_TINT)
	if wear == "blades":
		return MaterialLibrary.shaded_with(BLADES, {})
	if wear == "turf":
		var maps: Dictionary = {"turf": true}
		for parameter: String in LandTable.GROUND_MAPS:
			maps[parameter] = load(LandTable.GROUND_MAPS[parameter]) as Texture
		return MaterialLibrary.shaded_with(GROUND, maps)
	var plain := StandardMaterial3D.new()
	plain.albedo_color = CRYSTAL
	plain.roughness = 0.1
	plain.emission_enabled = true
	plain.emission = CRYSTAL
	plain.emission_energy_multiplier = 1.6
	return plain


func leaf_material(mesh: Mesh, tint: Color) -> Material:
	return Palette.crowned(Palette.canopy(Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint, 1.0)), mesh, 0)


func stand_known(rows: Array) -> void:
	var known := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PIECES)), "pieces")
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var piece := TypedRead.text(row, "piece")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh == null:
			push_error("ring_view: no model %s" % piece)
			continue
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = leaf_material(mesh, TREE_TINT) if TypedRead.flag(TypedRead.dict(known, piece), "tree") \
				else Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Color.WHITE, 1.0)
		node.transform = Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")).scaled(Vector3.ONE * TypedRead.num(row, "size")), triple(row, "at"))
		stage.add_child(node)
		if not stood.has(piece):
			stood[piece] = node


func stand_figures(rows: Array) -> void:
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var scene := load("res://assets/%s.glb" % TypedRead.text(row, "file")) as PackedScene
		if scene == null:
			push_error("ring_view: no figure %s" % TypedRead.text(row, "file"))
			continue
		var figure := scene.instantiate() as Node3D
		figure.transform = Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")), triple(row, "at"))
		stage.add_child(figure)


func hang_lights(rows: Array) -> void:
	for said: Variant in rows:
		var at: Array = said
		var lamp := OmniLight3D.new()
		lamp.light_color = CRYSTAL
		lamp.light_energy = 0.8
		lamp.omni_range = 7.0
		lamp.position = Vector3(TypedRead.num_of(at[0]), TypedRead.num_of(at[1]), TypedRead.num_of(at[2]))
		stage.add_child(lamp)


func lay_water(rows: Array) -> void:
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		var ring := TypedRead.arr(row, "ring")
		var node := MeshInstance3D.new()
		node.mesh = ring_mesh(TypedRead.num_of(ring[0]), TypedRead.num_of(ring[1]))
		node.position.y = TypedRead.num(row, "level")
		stage.add_child(node)
		var flow := Vector4(0.5, 0.0, 0.5, 0.0)
		WaterShaders.bind_surface(node, MaterialLibrary.shaded_with(WaterShaders.surface_shader(), FrameLand.BODY_LOOK.merged({"flow_north": flow, "flow_south": flow})))


func ring_mesh(inner: float, outer: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 145:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 144.0)
		for reach: float in [inner, outer]:
			tool.set_color(Color.BLACK)
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(way.x, way.z) * reach)
			tool.add_vertex(way * reach)
		if i > 0:
			var at: int = i * 2
			for corner: int in [at - 2, at, at - 1, at, at + 1, at - 1]:
				tool.add_index(corner)
	return tool.commit()


func crown_spot(i: int, j: int, gap: float) -> Vector3:
	var lot: int = hash(Vector2i(i, j))
	return Vector3((i + 0.5 * posmod(j, 2) + 0.34 * ((lot & 255) / 255.0 - 0.5)) * gap, ((lot >> 16) & 255) / 255.0, (j * 0.866 + 0.34 * (((lot >> 8) & 255) / 255.0 - 0.5)) * gap)


func lay_forest(said: Dictionary) -> void:
	if said.is_empty():
		return
	var inner: float = TypedRead.num(said, "inner")
	var outer: float = TypedRead.num(said, "outer")
	var top: float = TypedRead.num(said, "top")
	var gap: float = TypedRead.num(said, "gap")
	var maps: Dictionary = {}
	for parameter: String in LandTable.GROUND_MAPS:
		maps[parameter] = load(LandTable.GROUND_MAPS[parameter]) as Texture
	var bed := MeshInstance3D.new()
	bed.mesh = ring_mesh(inner * 0.55, inner + 40.0)
	bed.position.y = TypedRead.num(said, "floor") - 0.1
	bed.material_override = MaterialLibrary.shaded_with(GROUND, maps)
	stage.add_child(bed)
	var tools: Array[SurfaceTool] = []
	var counts := PackedInt32Array()
	for sector: int in SECTORS * 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools.append(tool)
		counts.append(0)
	var swell := FastNoiseLite.new()
	swell.seed = 7
	swell.frequency = 0.004
	var rows: int = ceili(SHEET_FROM / gap / 0.866)
	for j: int in range(-rows, rows + 1):
		for i: int in range(-rows, rows + 1):
			var heart: Vector3 = crown_spot(i, j, gap)
			var far: float = Vector2(heart.x, heart.z).length()
			if far < inner or far > SHEET_FROM:
				continue
			var tone: float = heart.y
			var high: float = top + 5.0 * (tone - 0.5) + 5.0 * swell.get_noise_2d(heart.x, heart.z)
			var sector: int = posmod(floori((atan2(heart.x, heart.z) / TAU) * SECTORS), SECTORS)
			var tool: SurfaceTool = tools[sector]
			var first: int = counts[sector]
			tool.set_color(Color(tone, 0.0, 0.0, 1.0))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(heart.x, high, heart.z))
			var odd: int = posmod(j, 2)
			var round_: Array[Vector2i] = [Vector2i(i + 1, j), Vector2i(i + odd, j + 1), Vector2i(i - 1 + odd, j + 1), Vector2i(i - 1, j), Vector2i(i - 1 + odd, j - 1), Vector2i(i + odd, j - 1)]
			for k: int in 6:
				var one: Vector3 = crown_spot(round_[k].x, round_[k].y, gap)
				var two: Vector3 = crown_spot(round_[(k + 1) % 6].x, round_[(k + 1) % 6].y, gap)
				var rim: Vector3 = (heart + one + two) / 3.0
				rim.y = 0.0
				var out: Vector3 = (rim - Vector3(heart.x, 0.0, heart.z)).normalized()
				var next: int = (k + 1) % 6
				var domed: bool = far < DOMES_TO
				tool.set_color(Color(tone, 0.0, 0.0, 0.0))
				tool.set_normal((out + Vector3.UP * 0.35).normalized())
				tool.add_vertex(Vector3(rim.x, high - 0.4 * gap, rim.z))
				if domed:
					var bulge: float = 0.6 + 0.16 * (crown_spot(i * 7 + k, j, gap).y - 0.5)
					tool.set_color(Color(tone, 0.0, 0.0, 0.75))
					tool.set_normal((out * 0.75 + Vector3.UP).normalized())
					tool.add_vertex(Vector3(heart.x, 0.0, heart.z).lerp(rim, bulge) + Vector3.UP * (high - 0.09 * gap))
				var ways: Array[int] = [1 + k, 1 + next]
				if domed:
					ways = [2 + 2 * k, 2 + 2 * next]
					for corner: int in [2 + 2 * k, 1 + 2 * k, 1 + 2 * next, 2 + 2 * k, 1 + 2 * next, 2 + 2 * next]:
						tool.add_index(first + corner)
				for corner: int in [0, ways[0], ways[1]]:
					tool.add_index(first + corner)
			counts[sector] += 13 if far < DOMES_TO else 7
	var span: int = 12
	for sector: int in SECTORS:
		var tool: SurfaceTool = tools[SECTORS + sector]
		for ring: int in SHEET_RINGS + 1:
			var reach: float = SHEET_FROM * 0.975 * pow(outer / SHEET_FROM, float(ring) / SHEET_RINGS)
			for step: int in span + 1:
				var way: float = TAU * (sector + float(step) / span) / SECTORS
				var spot := Vector3(sin(way) * reach, 0.0, cos(way) * reach)
				tool.set_color(Color(0.5, 1.0, 0.0, 1.0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(spot + Vector3.UP * (top - 2.5 + 5.0 * swell.get_noise_2d(spot.x, spot.z) + 60.0 * pow(reach / outer, 2.0)))
				if ring > 0 and step > 0:
					var at: int = ring * (span + 1) + step
					for corner: int in [at - span - 2, at - span - 1, at, at - span - 2, at, at - 1]:
						tool.add_index(corner)
	canopy = MaterialLibrary.shaded_with(CANOPY, {"river": TypedRead.num(said, "river")})
	var spent: int = 0
	for index: int in tools.size():
		var node := MeshInstance3D.new()
		node.mesh = tools[index].commit()
		node.material_override = canopy
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(node)
		var faces: int = floori(node.mesh.get_faces().size() / 3.0)
		spent += faces
		print("CHECK canopy sector %d, %d triangles" % [index, faces])
	triangles += spent
	print("CHECK canopy %d triangles to %d m" % [spent, roundi(outer)])


func primitives() -> int:
	for _frame: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)


func measure_levels(camera: Camera3D) -> void:
	stage.visible = false
	for node: Node in stage.get_children():
		if node is VisualInstance3D:
			(node as VisualInstance3D).visible = false
	stage.visible = true
	camera.position = Vector3(0.0, 500.0, 0.0)
	camera.rotation = Vector3.ZERO
	var empty: int = await primitives()
	for name: String in stood:
		var held: GeometryInstance3D = stood[name]
		var mesh: Mesh = (held as MeshInstance3D).mesh if held is MeshInstance3D else (held as MultiMeshInstance3D).multimesh.mesh
		if unbent.has(name):
			mesh = unbent[name]
		var one := MeshInstance3D.new()
		one.mesh = mesh
		one.material_override = held.material_override
		stage.add_child(one)
		var box: AABB = mesh.get_aabb()
		one.position = Vector3(0.0, 500.0, 0.0) - box.get_center()
		var line := PackedStringArray()
		for far: float in LEVEL_DISTANCES:
			camera.position = Vector3(0.0, 500.0, box.size.length() * 0.5 + far)
			line.append("%d m %d" % [roundi(far), await primitives() - empty])
		one.free()
		print("CHECK levels %s: %d whole; drawn at %s" % [name.get_file(), floori(mesh.get_faces().size() / 3.0), ", ".join(line)])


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
