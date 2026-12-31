class_name MallornCity
extends Node3D

const TURF: Shader = preload("res://src/runtime/world/shaders/city_turf.gdshader")
const BLADES: Shader = preload("res://src/runtime/world/shaders/turf_blades.gdshader")
const CANOPY: Shader = preload("res://src/runtime/world/shaders/far_canopy.gdshader")
const RIVER: Shader = preload("res://src/runtime/world/shaders/far_river.gdshader")
const PICTURES: Shader = preload("res://src/runtime/world/shaders/far_tree_pictures.gdshader")
const PICTURE_SIZE := Vector2(23.0, 30.6)
const MASS_TINTS: Dictionary[String, Color] = {"mass": Color(1.19, 1.21, 1.33), "mass_deep": Color(1.22, 1.16, 1.17), "mass_green": Color(0.96, 1.13, 1.14)}
const LIT: String = "crystal"
const CRYSTAL := Color(0.86, 0.94, 1.0)
const LEAF_LIGHT := Vector3(0.09, 0.13, 0.07)
const DECK_NEAR: float = 48.0
const STAND_USEC: int = 1500
const RANGE_MARGIN: float = 2.0
const OWNER: StringName = &"mallorn_city"

var city: String = ""
var frame: StringName = &""
var _jobs := JobQueue.new()
var _left: Array[RefCounted] = []
var _hazed: Array[ShaderMaterial] = []
var _haze := Color.TRANSPARENT
var _decks: Node3D
var _parts: Node3D
var _awaiting: int = 0
var _inner: Array[Node3D] = []
var _looks_down: bool = false
var _thinned: Dictionary[String, Mesh] = {}
var _threaded: bool = false


func follow(space: StringName, origin: Vector3i, catalogue: MapCatalogue, threaded: bool) -> void:
	var row := MallornFrames.row_of(space)
	visible = not row.is_empty()
	if row.is_empty():
		drop()
		return
	position = MallornFrames.middle_of(row, origin)
	_looks_down = TypedRead.num(row, "down") > 0.0
	for ground: Node3D in _inner:
		ground.visible = _looks_down
	var wanted := TypedRead.text(row, MallornFrames.CITY)
	if wanted != city:
		drop()
		city = wanted
		if threaded:
			_jobs.run(OWNER, _jobs.stamp(OWNER), CityBatches.make.bind(city), take)
		else:
			take(CityBatches.make(city))
			stand_some(-1)
	if frame != space or _decks == null:
		frame = space
		hang_decks(catalogue)


func drop() -> void:
	_jobs.bump(OWNER)
	city = ""
	frame = &""
	_left.clear()
	_hazed.clear()
	_haze = Color.TRANSPARENT
	_decks = null
	_parts = null
	_awaiting = 0
	_inner.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


func finish() -> void:
	_jobs.drain()
	_jobs.poll(1 << 30)
	stand_some(-1)


func _exit_tree() -> void:
	_jobs.drain()


func _process(_delta: float) -> void:
	FrameBudget.begin(OWNER)
	_jobs.poll(1)
	if not _left.is_empty():
		var began: int = Time.get_ticks_usec()
		stand_some(began + mini(STAND_USEC, FrameBudget.left_now(OWNER)))
		FrameBudget.charge(OWNER, Time.get_ticks_usec() - began)
	FrameBudget.end(OWNER)


func waiting() -> bool:
	return _jobs.busy(OWNER) or not _left.is_empty() or _awaiting > 0


func parts() -> Node3D:
	if _parts == null:
		_parts = Node3D.new()
		_parts.name = "Parts"
		add_child(_parts, true)
	return _parts


func take(made: Variant) -> void:
	_left.assign(made as Array)
	_left.reverse()


func stand_some(until: int) -> void:
	_threaded = until >= 0
	while not _left.is_empty():
		var next: RefCounted = _left.pop_back()
		if next is CityBatches.Batch:
			stand(next as CityBatches.Batch, parts())
		elif next is CityBatches.Sheet:
			lay(next as CityBatches.Sheet)
		if until >= 0 and Time.get_ticks_usec() >= until:
			return


func haze(tone: Color) -> void:
	if tone.is_equal_approx(_haze):
		return
	_haze = tone
	for material: ShaderMaterial in _hazed:
		material.set_shader_parameter(&"haze", tone)


func hazed(material: ShaderMaterial) -> ShaderMaterial:
	if not material in _hazed:
		_hazed.append(material)
		if _haze.a > 0.0:
			material.set_shader_parameter(&"haze", _haze)
	return material


func stand(batch: CityBatches.Batch, under: Node3D) -> void:
	var mesh: Mesh
	var material: Material
	if batch.wear == "picture":
		mesh = QuadMesh.new()
		var drawn := MaterialLibrary.shaded_with(PICTURES, {"span": PICTURE_SIZE})
		var files: PackedStringArray = picture_files(batch.file)
		KitLoad.into(drawn, &"shader_parameter/colours", files[0])
		KitLoad.into(drawn, &"shader_parameter/facings", files[1])
		material = hazed(drawn)
	else:
		mesh = TreeDeck.mesh_of(MallornFlet.FOLDER + batch.file.get_file())
		if mesh == null:
			push_warning("MallornCity: no model %s" % batch.file)
			return
		if ModelMeshes.is_stand_in(mesh):
			if under == _parts:
				_awaiting += 1
			KitLoad.when_in(KitLoad.paths_of(mesh), stand_late.bind(batch, under.get_instance_id()), gave_up.bind(batch, under.get_instance_id()))
			return
		material = worn(mesh, batch.wear, batch.curve)
		if not batch.clear.is_empty():
			mesh = thinned(mesh, batch, under)
			if mesh == null:
				return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = batch.custom
	many.mesh = mesh
	many.instance_count = batch.count()
	many.buffer = batch.poses
	if batch.box.has_volume():
		many.custom_aabb = batch.box
	var node := DrawReach.batch(many, batch.largest)
	node.name = batch.file.get_file()
	node.material_override = material
	node.position = batch.middle
	DrawReach.band(node, batch.from, batch.until, RANGE_MARGIN)
	node.layers = RenderLayers.OUTSIDE_LAYER
	node.set_meta(&"decorative", true)
	if not batch.shadow:
		DrawReach.none(node)
	under.add_child(node, true)


func thinned(mesh: Mesh, batch: CityBatches.Batch, under: Node3D) -> Mesh:
	var key := "%s %s" % [batch.file, batch.stood]
	if _thinned.has(key):
		return _thinned[key]
	if not _threaded:
		_thinned[key] = CityBatches.cleared(mesh, batch.stood, batch.clear)
		return _thinned[key]
	var surfaces := CityBatches.surfaces_of(mesh)
	_jobs.run(OWNER, _jobs.stamp(OWNER), CityBatches.kept_of.bind(surfaces, batch.stood, batch.clear), stand_thinned.bind(key, mesh, surfaces, batch, under.get_instance_id()))
	return null


func stand_thinned(kept: Array[PackedInt32Array], key: String, mesh: Mesh, surfaces: Array[Array], batch: CityBatches.Batch, id: int) -> void:
	_thinned[key] = CityBatches.thinned(mesh, surfaces, kept)
	var under := instance_from_id(id) as Node3D
	if under != null and not under.is_queued_for_deletion():
		stand(batch, under)


func stand_late(batch: CityBatches.Batch, id: int) -> void:
	var under := instance_from_id(id) as Node3D
	if under == null or under.is_queued_for_deletion():
		return
	if under == _parts:
		_awaiting -= 1
	stand(batch, under)


func gave_up(batch: CityBatches.Batch, id: int) -> void:
	push_error("MallornCity: the model %s did not load and is not drawn" % batch.file)
	var under := instance_from_id(id) as Node3D
	if under != null and under == _parts and not under.is_queued_for_deletion():
		_awaiting -= 1


func lay(sheet: CityBatches.Sheet) -> void:
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, sheet.arrays)
	var node := MeshInstance3D.new()
	node.name = sheet.kind.capitalize()
	node.mesh = made
	node.layers = RenderLayers.OUTSIDE_LAYER
	node.set_meta(&"decorative", true)
	DrawReach.none(node)
	parts().add_child(node, true)
	if sheet.inner:
		node.visible = _looks_down
		_inner.append(node)
	match sheet.kind:
		"turf":
			node.material_override = turf(Vector3(0.0, 1.0, 1000.0))
		"country":
			node.material_override = hazed(MaterialLibrary.shaded_with(CANOPY, {}))
		"river":
			node.material_override = hazed(MaterialLibrary.shaded_with(RIVER, {}))
		_:
			var flow := Vector4(0.5, 0.0, 0.5, 0.0)
			WaterShaders.bind_surface(node, MaterialLibrary.shaded_with(WaterShaders.surface_shader(), WaterShaders.BODY_LOOK.merged({"flow_north": flow, "flow_south": flow})))


static func turf(curve: Vector3) -> ShaderMaterial:
	var made := MaterialLibrary.shaded_with(TURF, {"curve": curve})
	for parameter: String in LandTable.GROUND_MAPS:
		KitLoad.into(made, StringName("shader_parameter/" + parameter), LandTable.GROUND_MAPS[parameter])
	return made


static func worn(mesh: Mesh, wear: String, curve: Vector3 = Vector3(0.0, 1.0, 1000.0)) -> Material:
	match wear:
		"turf":
			return turf(curve)
		"blades":
			return MaterialLibrary.shaded_with(BLADES, {"curve": curve})
		"sprays":
			return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Color.WHITE, 1.0)
		LIT:
			return MaterialLibrary.standard(CRYSTAL, 0.1, 0, 0.0, CRYSTAL, 1.6)
	if MASS_TINTS.has(wear):
		return leaves(mesh, MASS_TINTS[wear])
	return HouseScans.piece_material(mesh)


static func leaves(mesh: Mesh, tint: Color) -> Material:
	var material := Palette.crowned(Palette.canopy(Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Palette.COUNTRY * tint)), mesh, 0) as ShaderMaterial
	material.set_shader_parameter(&"through", LEAF_LIGHT)
	return material


func hang_decks(catalogue: MapCatalogue) -> void:
	if _decks != null:
		_decks.queue_free()
	var hung := Node3D.new()
	hung.name = "Decks"
	add_child(hung, true)
	_decks = hung
	var frames := TypedRead.dict(MallornFrames.table(), "frames")
	var flets := TypedRead.dict(MallornFrames.table(), "flets")
	for id: String in flets:
		var row := TypedRead.dict(flets, id)
		var own := StringName(TypedRead.text(row, "frame"))
		if own == frame or not catalogue.layout.realised(id) or not catalogue.drawn(id):
			continue
		var at := RectIndex.room_transform(catalogue.layout, id, own).origin - MallornFrames.middle_of(TypedRead.dict(frames, str(own)), Vector3i.ZERO)
		var near := CityBatches.Batch.new()
		near.file = "house_parts/lorien/flet-deck"
		near.until = DECK_NEAR
		near.middle = at + Vector3.UP * TreeDeck.TOP
		near.add(Transform3D.IDENTITY)
		var far := CityBatches.Batch.new()
		far.file = "house_parts/lorien/deck-far"
		far.from = DECK_NEAR
		far.middle = near.middle
		far.add(Transform3D.IDENTITY)
		stand(near, hung)
		stand(far, hung)
		var arms := arms_of(row)
		if arms != null:
			arms.middle += at + Vector3.UP * TreeDeck.TOP
			stand(arms, hung)
		if row.has("stands"):
			var hall := CityBatches.Batch.new()
			hall.file = "house_parts/lorien/" + TypedRead.text(row, "stands")
			hall.middle = near.middle
			hall.add(Transform3D.IDENTITY)
			stand(hall, hung)


static func arms_of(row: Dictionary) -> CityBatches.Batch:
	var corner := TypedRead.arr(row, "trunk")
	if corner.is_empty():
		return null
	var toward := MallornFrames.pair(corner)
	var arms := CityBatches.Batch.new()
	arms.file = "house_parts/lorien/flet-arms"
	arms.until = DECK_NEAR * 2.0
	arms.middle = Vector3(toward.x, 0.0, toward.y) * Grid.SIZE * 0.5
	arms.add(Transform3D(Basis(Vector3.UP, MallornFlet.arms_turn(toward)), Vector3.ZERO))
	return arms


static func city_files() -> PackedStringArray:
	var cities: Dictionary[String, bool] = {}
	for row: Dictionary in TypedRead.dict(MallornFrames.table(), "frames").values():
		var path: String = TypedRead.text(row, MallornFrames.CITY)
		if not path.is_empty():
			cities[path] = true
	return PackedStringArray(cities.keys())


static func picture_files(picture: String) -> PackedStringArray:
	return PackedStringArray(["res://assets/%s.png" % picture, "res://assets/%s-normal.png" % picture])


static func pictures() -> PackedStringArray:
	var out := PackedStringArray()
	for path: String in city_files():
		var forest: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.read(path)), "forest")
		var picture: String = TypedRead.text(forest, "picture")
		if not picture.is_empty():
			out.append_array(picture_files(picture))
	return out


static func worn_models() -> Array[CityBatches.Batch]:
	var seen: Dictionary[String, bool] = {}
	var found: Array[CityBatches.Batch] = []
	for path: String in city_files():
		for made: RefCounted in CityBatches.make(path):
			var one := made as CityBatches.Batch
			if one == null or one.wear == "picture" or seen.has(one.file + "|" + one.wear):
				continue
			seen[one.file + "|" + one.wear] = true
			found.append(one)
	return found


static func warm_drawn() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var points := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK])
	var up := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	var tones := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	var order := PackedInt32Array([0, 1, 2])
	for shader: Shader in [TURF, CANOPY, RIVER]:
		var made := ArrayMesh.new()
		GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, CityBatches.surface(points, up, PackedColorArray() if shader == RIVER else tones, order))
		var node := MeshInstance3D.new()
		node.mesh = made
		node.material_override = turf(Vector3(0.0, 1.0, 1000.0)) if shader == TURF else MaterialLibrary.shaded_with(shader, {})
		out.append({"piece": node})
	var stream: Array = CityBatches.surface(points, up, tones, order)
	stream[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
	var water := MeshInstance3D.new()
	var sheet := ArrayMesh.new()
	GpuReadback.add_held(sheet, Mesh.PRIMITIVE_TRIANGLES, stream)
	water.mesh = sheet
	water.material_override = MaterialLibrary.shaded(WaterShaders.SURFACE_PLAIN)
	out.append({"piece": water, "needs": {"feature": FeatureGroups.WATER_PLAIN}})
	for one: CityBatches.Batch in worn_models():
		var mesh := TreeDeck.mesh_of(one.file)
		if mesh == null:
			continue
		var model := MeshInstance3D.new()
		model.mesh = mesh
		model.material_override = worn(mesh, one.wear, one.curve)
		out.append({"piece": model, "bare": true})
	var card := QuadMesh.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = card
	many.instance_count = 1
	var pictures := DrawReach.batch(many, many.instance_count)
	pictures.material_override = MaterialLibrary.shaded_with(PICTURES, {})
	out.append({"piece": pictures})
	return out
