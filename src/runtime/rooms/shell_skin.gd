class_name ShellSkin
extends RefCounted

const KEPT: StringName = &"shell_skins"
const ASKED: StringName = &"shell_skin_asked"
const NEAR: float = 5.0
const SURFACES: Array[String] = ["cave|walls", "cave|high"]
const TONE: StringName = &"one_tone"
const OVERLAYS: StringName = &"one_overlays"
const CRYSTAL: StringName = &"one_crystal"
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const FULL: float = 255.0
const LAYERS_AT: int = 11
const TONES_AT: int = 8
const OVERLAY_PARTS: int = 3

static func wear(view: MapRoomView, piece: MeshInstance3D, direction: String, at: Vector3) -> void:
	var face: ShaderMaterial = view.built_facts.shell_face
	piece.material_override = face
	var catalogue: MapCatalogue = view.catalogue_of()
	var field: CaveRoomField = CaveRoomField.of(view)
	if face == null or field == null:
		return
	var key: String = key_of(view.id, direction)
	if catalogue.derived_get(KEPT, key) == null and view.plans == null:
		var place: Vector3 = field.to_rock * at
		catalogue.derived_keep(KEPT, key, near_look(TileStore.of(catalogue), rows_near(catalogue, view.id, place), place))
	var kept: Variant = catalogue.derived_get(KEPT, key)
	if kept != null:
		piece.material_override = Palette.with_values(face, values_in(kept))
		return
	var asked: Array = view.get_meta(ASKED, [])
	asked.append([piece, direction, field.to_rock * at])
	view.set_meta(ASKED, asked)

static func key_of(id: String, direction: String) -> String:
	return id + "|" + direction

static func values_in(kept: Variant) -> Dictionary[StringName, Variant]:
	var values: Dictionary[StringName, Variant] = kept
	return values

static func wanted(view: MapRoomView, catalogue: MapCatalogue) -> Callable:
	if not view.has_meta(ASKED):
		return Callable()
	var jobs: Array[Array] = []
	for entry: Array in view.get_meta(ASKED):
		var place: Vector3 = entry[2]
		jobs.append([str(entry[1]), rows_near(catalogue, view.id, place), place])
	return make.bind(TileStore.of(catalogue), jobs)

static func make(file: TileStore, jobs: Array[Array]) -> Dictionary[String, Dictionary]:
	var made: Dictionary[String, Dictionary] = {}
	for job: Array in jobs:
		var rows: Array[Array] = job[1]
		var place: Vector3 = job[2]
		made[str(job[0])] = near_look(file, rows, place)
	return made

static func take(view: MapRoomView, catalogue: MapCatalogue, made: Dictionary[String, Dictionary]) -> void:
	for direction: String in made:
		catalogue.derived_keep(KEPT, key_of(view.id, direction), made[direction])
	var waiting: Array = []
	for entry: Array in view.get_meta(ASKED, []):
		if not made.has(str(entry[1])):
			waiting.append(entry)
		elif is_instance_valid(entry[0]):
			var piece: MeshInstance3D = entry[0]
			PieceSurfaces.dress(piece, values_in(made[str(entry[1])]))
	if waiting.is_empty():
		view.remove_meta(ASKED)
	else:
		view.set_meta(ASKED, waiting)

static func rows_near(catalogue: MapCatalogue, id: String, at: Vector3) -> Array[Array]:
	var file: TileStore = TileStore.of(catalogue)
	var cells := file.frames[str(file.frame_of[id])]["storeys"].get(str(catalogue.layout.cell_of(id).z), {}) as Dictionary
	var rows: Array[Array] = []
	for tx: int in range(floori((at.x - NEAR) / file.tile), floori((at.x + NEAR) / file.tile) + 1):
		for tz: int in range(floori((at.z - NEAR) / file.tile), floori((at.z + NEAR) / file.tile) + 1):
			var cell: String = "%d,%d" % [tx, tz]
			if cells.has(cell):
				var row: Array = cells[cell]
				rows.append(row)
	return rows

static func near_look(file: TileStore, rows: Array[Array], at: Vector3) -> Dictionary[StringName, Variant]:
	var tones := PackedColorArray()
	var overlays := PackedColorArray()
	for row: Array in rows:
		var tile := TileStore.decode_tile(file.section(row), file, [TileStore.GEOMETRY] as Array[int], skin_arrays)
		for batch: Array in (tile.get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", []):
			if file.material_key(int(batch[1])) in SURFACES:
				var arrays: Array = batch[2]
				add_near(arrays, at, tones, overlays)
	return look_of(tones, overlays)

static func add_near(arrays: Array, at: Vector3, tones: PackedColorArray, overlays: PackedColorArray) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var drawn: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var parts: Array[PackedByteArray] = []
	for part: int in range(OVERLAY_PARTS):
		var bytes: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM0 + part] if arrays[Mesh.ARRAY_CUSTOM0 + part] != null else PackedByteArray()
		parts.append(bytes)
	for k: int in range(points.size()):
		if Vector2(points[k].x - at.x, points[k].z - at.z).length() > NEAR:
			continue
		tones.append(Color(minf(drawn[k].r, 1.0), minf(drawn[k].g, 1.0), minf(drawn[k].b, 1.0), byte_of(parts[2], k * 4)))
		overlays.append(Color(byte_of(parts[0], k * 4 + 3), byte_of(parts[1], k * 4), byte_of(parts[1], k * 4 + 1), byte_of(parts[1], k * 4 + 2)))

static func byte_of(bytes: PackedByteArray, at: int) -> float:
	return bytes[at] / FULL if at < bytes.size() else 0.0

static func look_of(tones: PackedColorArray, overlays: PackedColorArray) -> Dictionary[StringName, Variant]:
	var values: Dictionary[StringName, Variant] = {}
	if tones.is_empty():
		return values
	var luma: float = 0.0
	var hue := Vector3.ZERO
	var crystal: float = 0.0
	var over := Vector4.ZERO
	for k: int in range(tones.size()):
		luma += light_of(tones[k])
		hue += Vector3(tones[k].r, tones[k].g, tones[k].b)
		crystal += tones[k].a
		over += Vector4(overlays[k].r, overlays[k].g, overlays[k].b, overlays[k].a)
	luma /= tones.size()
	var open: float = 0.0
	var counted: int = 0
	for tone: Color in tones:
		if light_of(tone) >= luma - 0.001:
			open += light_of(tone)
			counted += 1
	var lifted: Vector3 = hue / tones.size() * (open / maxf(counted, 1.0) / maxf(luma, 0.001))
	values[TONE] = lifted.min(Vector3.ONE)
	values[OVERLAYS] = over / float(tones.size())
	values[CRYSTAL] = crystal / tones.size()
	return values

static func light_of(tone: Color) -> float:
	return Vector3(tone.r, tone.g, tone.b).dot(LUMA)

static func skin_arrays(raw: PackedByteArray, at: int, points: int, _count_indices: int, layer_count: int,
		base: Vector3i, _flags: int, _uv_base: Vector2i, _uv2_base: Vector2i) -> Array:
	var arrays: Array
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = TileStore.positions(raw, at, points, base)
	arrays[Mesh.ARRAY_COLOR] = TileStore.tones(raw, at + points * TONES_AT, points)
	var parts: Array[PackedByteArray] = TileStore.layer_bytes(raw, at + points * LAYERS_AT, points, layer_count)
	for part: int in parts.size():
		arrays[Mesh.ARRAY_CUSTOM0 + part] = parts[part]
	return arrays
