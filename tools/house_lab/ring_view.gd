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
const RingForest = preload("res://tools/house_lab/ring_forest.gd")
const BLADES: Shader = preload("res://tools/house_lab/ring_blades.gdshader")
const TREE_TINT := Color(1.06, 1.03, 0.9)
const TREE_TINTS: Dictionary[String, Color] = {"mallorn": TREE_TINT, "mallorn_deep": Color(1.07, 0.97, 0.79), "mallorn_green": Color(0.82, 0.95, 0.78)}
const MASS_TINTS: Dictionary[String, Color] = {"mass": Color(1.07, 1.09, 1.2), "mass_deep": Color(1.1, 1.04, 1.05), "mass_green": Color(0.86, 1.02, 1.03)}
const TREE_PICTURE: Texture2D = preload("res://assets/house_parts/lorien/mallorn-tree.jpg")
const MANY_FLETS: int = 20
const CRYSTAL := Color(0.86, 0.94, 1.0)
const LEVEL_DISTANCES: Array[float] = [6.0, 20.0, 45.0, 90.0, 180.0]

var stage := Node3D.new()
var land: Dictionary = {}
var draw := SideKitDraw.new()
var triangles: int = 0
var stood: Dictionary[String, GeometryInstance3D] = {}
var forest := RingForest.new()
var unbent: Dictionary[String, Mesh] = {}
var curved: Dictionary[String, Mesh] = {}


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
	stand_known(TypedRead.arr(doc, "known"))
	stand_figures(TypedRead.arr(doc, "figures"))
	hang_lights(TypedRead.arr(doc, "lights"))
	lay_water(TypedRead.arr(doc, "water"))
	stand_flets(TypedRead.dict(doc, "flets"), stage)
	forest.lay(TypedRead.dict(doc, "forest"), stage, worn_material)
	triangles += forest.triangles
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
	forest.haze(lighting.shown.get("horizon", SkyModel.DAY_HORIZON) as Color)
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
		var root_id: RID = root.get_viewport_rid()
		print("wrote %s, %d triangles in %d draws" % [file, RenderingServer.viewport_get_render_info(root_id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
				RenderingServer.viewport_get_render_info(root_id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	if HeadlessWorld.flag("levels"):
		await measure_levels(camera)
		await measure_flets(TypedRead.dict(doc, "flets"), camera)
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


func stand_pieces(rows: Array, under: Node3D = null) -> Array[GeometryInstance3D]:
	var made: Array[GeometryInstance3D] = []
	var laid: Dictionary[String, Array] = {}
	var facts: Dictionary[String, Dictionary] = {}
	var wears: Dictionary[String, String] = {}
	var bends: Dictionary[String, float] = {}
	for said: Variant in rows:
		var row := TypedRead.dict_of(said)
		if row.has("far"):
			stand_switched(row)
			continue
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
		laid[name].append(place_of(row))
	for name: String in laid:
		var mesh: Mesh = draw.mesh_of(name, facts[name])
		if mesh == null:
			push_error("ring_view: no mesh %s" % name)
			continue
		if bends.has(name):
			mesh = shaped(name, mesh, bends[name])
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
		(under if under != null else stage).add_child(node)
		made.append(node)
		var first: bool = not stood.has(name)
		if first:
			stood[name] = node
		var each: int = floori(mesh.get_faces().size() / 3.0)
		triangles += each * laid[name].size()
		var worn := node.material_override as ShaderMaterial
		if not first:
			continue
		print("CHECK piece %s x%d, %d triangles, %s" % [name, laid[name].size(), each, worn.shader.resource_path.get_file() if worn != null else "standard"])
	return made


func place_of(row: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")), triple(row, "at")) * Transform3D(Basis.from_scale(triple(row, "scale")), triple(row, "mid"))


func stand_switched(row: Dictionary) -> void:
	var wear := TypedRead.text(row, "wear")
	var limit: float = TypedRead.num(row, "switch")
	for file: String in [TypedRead.text(row, "file"), TypedRead.text(row, "far")]:
		var name: String = "kit:" + file
		var mesh: Mesh = draw.mesh_of(name, {"path": "res://assets/%s.glb" % file, "own": [1.0, 1.0, 1.0], "mirror": false})
		if mesh == null:
			push_error("ring_view: no mesh %s" % name)
			continue
		var node := MeshInstance3D.new()
		node.mesh = shaped(name, mesh, TypedRead.num(row, "bend"))
		node.material_override = worn_material(mesh, wear)
		node.transform = place_of(row)
		if file == TypedRead.text(row, "far"):
			node.visibility_range_begin = limit
		else:
			node.visibility_range_end = limit
			triangles += floori(mesh.get_faces().size() / 3.0)
		stage.add_child(node)
		if not stood.has(name):
			stood[name] = node


func shaped(name: String, mesh: Mesh, radius: float) -> Mesh:
	if not unbent.has(name):
		unbent[name] = mesh
		curved[name] = bent(mesh, radius)
	return curved[name]


func stand_flets(said: Dictionary, under: Node3D, far_meshes: bool = true) -> void:
	for spot: Variant in TypedRead.arr(said, "stand"):
		var at: Array = spot
		var size: float = TypedRead.num_of(at[4])
		var flet := Node3D.new()
		flet.transform = Transform3D(Basis(Vector3.UP, TypedRead.num_of(at[3])).scaled(Vector3.ONE * size), Vector3(TypedRead.num_of(at[0]), TypedRead.num_of(at[1]), TypedRead.num_of(at[2])))
		under.add_child(flet)
		var near: Array[GeometryInstance3D] = stand_pieces(TypedRead.arr(said, "near"), flet)
		if not far_meshes:
			continue
		var middle: Array[GeometryInstance3D] = stand_pieces(TypedRead.arr(said, "mid"), flet)
		var far: Array[GeometryInstance3D] = stand_pieces(TypedRead.arr(said, "far"), flet)
		for part: GeometryInstance3D in near:
			part.visibility_parent = part.get_path_to(middle[0])
		for part: GeometryInstance3D in middle:
			part.visibility_range_begin = TypedRead.num(said, "near_to")
			part.visibility_parent = part.get_path_to(far[0])
		for part: GeometryInstance3D in far:
			part.visibility_range_begin = TypedRead.num(said, "mid_to")


func measure_flets(said: Dictionary, camera: Camera3D) -> void:
	if said.is_empty():
		return
	camera.position = Vector3(0.0, 519.7, 12.0)
	camera.rotation = Vector3.ZERO
	var empty: int = await primitives()
	var rows: Array = []
	for i: int in MANY_FLETS:
		rows.append([(i % 4 - 1.5) * 34.0, 500.0, -14.0 - floori(i / 4.0) * 40.0, i * 1.3, 0.8])
	var many: Dictionary = said.merged({"stand": rows}, true)
	for far_meshes: bool in [false, true]:
		var place := Node3D.new()
		stage.add_child(place)
		stand_flets(many, place, far_meshes)
		var drawn: int = await primitives() - empty
		print("CHECK %d flets %s: %d triangles in %d draws" % [MANY_FLETS, "with far meshes" if far_meshes else "all whole", drawn,
				root.get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)])
		place.free()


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
	if wear == "sprays" or MASS_TINTS.has(wear):
		return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, MASS_TINTS[wear] if MASS_TINTS.has(wear) else Color.WHITE, 1.0)
	if TREE_TINTS.has(wear):
		var bark := StandardMaterial3D.new()
		bark.resource_name = "mallorn"
		bark.albedo_texture = TREE_PICTURE
		return Palette.crowned(Palette.canopy(Palette.shade(bark, TREE_TINTS[wear], 1.0)), NatureMeshes.mesh("trees_1119_mallorn"), 0)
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


func primitives() -> int:
	for _frame: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)


func measure_levels(camera: Camera3D) -> void:
	stage.visible = false
	for node: Node in stage.get_children():
		if node is Node3D and not node is Camera3D and not node is MapLighting:
			(node as Node3D).visible = false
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
