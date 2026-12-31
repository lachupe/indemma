class_name MiniatureMeshes

const PATH: String = "res://data/render/miniature_levels.json"
const UNSEEN: float = 0.05
const BODY: String = "body"
const KEPT: StringName = &"miniature_meshes"

class Part:
	extends RefCounted

	var piece: String
	var named: String
	var mesh: Mesh
	var placed: Transform3D
	var source: Material
	var shrink: float = 1.0
	var body: int = -1
	var scene: PackedScene = null
	var entry: Dictionary = {}

	func _init(of_piece: String, called: String, row: Array) -> void:
		piece = of_piece
		named = called
		mesh = row[0]
		placed = row[1]
		source = row[2]

class Step:
	extends RefCounted

	var key: float
	var indices: PackedInt32Array

	func _init(from: float, listed: PackedInt32Array) -> void:
		key = from
		indices = listed

class Sheet:
	extends RefCounted

	var source: Material
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var rows: Array[Array] = []
	var bodies := PackedInt32Array()
	var boxes: Dictionary[int, AABB] = {}
	var arrays: Array = []
	var levels: Dictionary = {}

static func kept() -> Dictionary:
	var loop: MainLoop = Engine.get_main_loop()
	if not loop.has_meta(KEPT):
		loop.set_meta(KEPT, {})
	return loop.get_meta(KEPT)

static func of(id: String, parts: Callable) -> Array:
	var meshes: Array = ModelMeshes.keep(kept(), id, func() -> Array:
		var laid: Array[Part] = parts.call()
		return merged(laid))
	return meshes

static func has(id: String) -> bool:
	return kept().has(id)

static func adopt(id: String, meshes: Array[Mesh]) -> void:
	if not kept().has(id):
		kept()[id] = meshes

static func merged(parts: Array[Part]) -> Array[Mesh]:
	name_sources(parts)
	var meshes: Array[Mesh] = []
	for sheet: Sheet in sheets_of(parts):
		meshes.append(mesh_of(sheet))
	return meshes

static func name_sources(parts: Array[Part]) -> void:
	for part: Part in parts:
		if part.named == BODY and part.mesh is ArrayMesh and not keeps_own_levels(part.mesh as ArrayMesh):
			part.scene = KitLoad.scene(NatureKit.path_of(part.piece), &"kit.load")
			part.entry = NatureKit.entry_of(part.piece)

static func sheets_of(parts: Array[Part]) -> Array[Sheet]:
	var sheets: Dictionary[String, Sheet] = {}
	var files: Dictionary[String, ArrayMesh] = {}
	for part: Part in parts:
		var steps: Array[Step] = steps_of(part, files)
		var arrays: Array = GpuReadback.arrays(part.mesh, 0)
		var key: String = "%d|%s" % [part.source.get_instance_id() if part.source != null else 0, carried(arrays)]
		if not sheets.has(key):
			sheets[key] = Sheet.new()
			sheets[key].source = part.source
		lay(sheets[key], arrays, part.placed, steps, part.body)
	var laid: Array[Sheet] = []
	for sheet: Sheet in sheets.values():
		press(sheet)
		laid.append(sheet)
	return laid

static func carried(arrays: Array) -> String:
	return "%s%s%s" % [arrays[Mesh.ARRAY_NORMAL] != null, arrays[Mesh.ARRAY_TANGENT] != null, arrays[Mesh.ARRAY_TEX_UV] != null]

static func steps_of(part: Part, files: Dictionary[String, ArrayMesh]) -> Array[Step]:
	var arrays: Array = GpuReadback.arrays(part.mesh, 0)
	var whole := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		whole = arrays[Mesh.ARRAY_INDEX]
	else:
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		whole = PackedInt32Array(range(points.size()))
	var steps: Array[Step] = [Step.new(0.0, whole)]
	var measured: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), part.piece), part.named)
	var levels: Dictionary = own_levels(part, files)
	var keys: Array = levels.keys()
	keys.sort()
	for key: float in keys:
		var indices: PackedInt32Array = levels[key]
		var count: String = str(indices.size() / 3)
		if not measured.has(count):
			continue
		var apart: float = TypedRead.num(measured, count) * part.shrink
		if apart <= UNSEEN:
			steps = [Step.new(0.0, indices)]
		else:
			steps.append(Step.new(maxf(key * part.shrink, apart), indices))
	return steps

static func keeps_own_levels(mesh: ArrayMesh) -> bool:
	return not mesh.has_meta(FarLevels.MADE) and not GpuReadback.held_levels(mesh, 0).is_empty()

static func own_levels(part: Part, files: Dictionary[String, ArrayMesh]) -> Dictionary:
	var mesh := part.mesh as ArrayMesh
	if mesh == null:
		return {}
	if keeps_own_levels(mesh):
		return GpuReadback.held_levels(mesh, 0)
	if part.named != BODY:
		return GpuReadback.levels_at(mesh, 0)
	if not files.has(part.piece):
		files[part.piece] = file_mesh(part)
	var file: ArrayMesh = files[part.piece]
	if file == null or file.get_surface_count() != mesh.get_surface_count() or file.surface_get_array_len(0) != mesh.surface_get_array_len(0):
		return {}
	return GpuReadback.levels_at(file, 0)

static func file_mesh(part: Part) -> ArrayMesh:
	var root: Node3D = part.scene.instantiate() as Node3D if part.scene != null else null
	if root == null:
		return null
	var mesh := NatureMeshes.merged_mesh(GemLeaves.body_of(root, part.entry)) as ArrayMesh
	root.free()
	return mesh

static func lay(sheet: Sheet, arrays: Array, placed: Transform3D, steps: Array[Step], body: int) -> void:
	var points: PackedVector3Array = placed * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var upright: Basis = placed.basis.inverse().transposed()
	var slots := PackedInt32Array()
	slots.resize(points.size())
	slots.fill(-1)
	var before: int = sheet.points.size()
	var row: Array[Step] = []
	for step: Step in steps:
		var indices := PackedInt32Array()
		indices.resize(step.indices.size())
		for at: int in range(step.indices.size()):
			var from: int = step.indices[at]
			if slots[from] < 0:
				slots[from] = sheet.points.size()
				sheet.points.append(points[from])
				if not normals.is_empty():
					sheet.normals.append((upright * normals[from]).normalized())
				if not tangents.is_empty():
					var along: Vector3 = (placed.basis * Vector3(tangents[from * 4], tangents[from * 4 + 1], tangents[from * 4 + 2])).normalized()
					sheet.tangents.append_array(PackedFloat32Array([along.x, along.y, along.z, tangents[from * 4 + 3]]))
				if not uvs.is_empty():
					sheet.uvs.append(uvs[from])
			indices[at] = slots[from]
		row.append(Step.new(step.key, indices))
	sheet.rows.append(row)
	if body >= 0:
		note_body(sheet, body, before)

static func note_body(sheet: Sheet, body: int, before: int) -> void:
	var count: int = sheet.points.size() - before
	if count == 0:
		return
	var box := AABB(sheet.points[before], Vector3.ZERO)
	for at: int in range(before, sheet.points.size()):
		box = box.expand(sheet.points[at])
	var known: AABB = sheet.boxes.get(body, box)
	sheet.boxes[body] = box.merge(known)
	sheet.bodies.append_array(PackedInt32Array([body, before, count]))

static func press(sheet: Sheet) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = sheet.points
	if not sheet.normals.is_empty():
		arrays[Mesh.ARRAY_NORMAL] = sheet.normals
	if not sheet.tangents.is_empty():
		arrays[Mesh.ARRAY_TANGENT] = sheet.tangents
	if not sheet.uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = sheet.uvs
	var whole: PackedInt32Array = drawn_at(sheet, 0.0)
	arrays[Mesh.ARRAY_INDEX] = whole
	var last: int = whole.size()
	for key: float in step_keys(sheet):
		var indices: PackedInt32Array = drawn_at(sheet, key)
		if indices.size() <= last * FarLevels.KEEP_SHARE:
			sheet.levels[key] = indices
			last = indices.size()
	sheet.arrays = arrays

static func mesh_of(sheet: Sheet) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	GpuReadback.add_surface(mesh, Mesh.PRIMITIVE_TRIANGLES, sheet.arrays, [], sheet.levels)
	mesh.surface_set_material(0, sheet.source)
	if not sheet.boxes.is_empty():
		mesh.set_meta(SettlementHouses.BODIES, sheet.bodies)
		mesh.set_meta(SettlementHouses.BOXES, sheet.boxes)
	return mesh

static func step_keys(sheet: Sheet) -> Array[float]:
	var keys: Array[float] = []
	for row: Array[Step] in sheet.rows:
		for step: Step in row:
			if step.key > 0.0 and not keys.has(step.key):
				keys.append(step.key)
	keys.sort()
	return keys

static func drawn_at(sheet: Sheet, key: float) -> PackedInt32Array:
	var drawn := PackedInt32Array()
	for row: Array[Step] in sheet.rows:
		var chosen: Step = row[0]
		for step: Step in row:
			if step.key <= key:
				chosen = step
		drawn.append_array(chosen.indices)
	return drawn
