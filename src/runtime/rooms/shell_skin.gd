class_name ShellSkin
extends RefCounted

## Dresses a climbed piece in a cave like the walls beside it: their tone and what grows and lies on them.

## The catalogue's derived name for the looks already measured.
const KEPT: StringName = &"shell_skins"
## The view's meta name for the pieces still waiting for their look.
const ASKED: StringName = &"shell_skin_asked"
## How far from the way a wall point still counts, in units.
const NEAR: float = 5.0
## The shell materials whose points are read.
const SURFACES: Array[String] = ["cave|walls", "cave|high"]
## The shader parameter of the piece's tone.
const TONE: StringName = &"one_tone"
## The shader parameter of what lies over the piece: wet, moss, growth and crust.
const OVERLAYS: StringName = &"one_overlays"
## The shader parameter of the piece's crystal.
const CRYSTAL: StringName = &"one_crystal"
## The weights of a colour's lightness.
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
## A stored byte's full value.
const FULL: float = 255.0
## Where a stored tile's layer bytes begin, per point.
const LAYERS_AT: int = 11
## Where a stored tile's tones begin, per point.
const TONES_AT: int = 8
## How many custom arrays hold the layers.
const OVERLAY_PARTS: int = 3

## Gives `piece` the cave's rock with the look of the walls beside the way; where that is not measured yet and the view is
## built by plans, the piece is kept for wanted() and take().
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

## The derived entry's key of one way of one room.
static func key_of(id: String, direction: String) -> String:
	return id + "|" + direction

## A kept look as the typed values a material takes.
static func values_in(kept: Variant) -> Dictionary[StringName, Variant]:
	var values: Dictionary[StringName, Variant] = kept
	return values

## The job measuring the looks the view's pieces wait for; an empty Callable when none do.
static func wanted(view: MapRoomView, catalogue: MapCatalogue) -> Callable:
	if not view.has_meta(ASKED):
		return Callable()
	var jobs: Array[Array] = []
	for entry: Array in view.get_meta(ASKED):
		var place: Vector3 = entry[2]
		jobs.append([str(entry[1]), rows_near(catalogue, view.id, place), place])
	return make.bind(TileStore.of(catalogue), jobs)

## The job's work, safe off the main thread: each way's look from its tile rows.
static func make(file: TileStore, jobs: Array[Array]) -> Dictionary[String, Dictionary]:
	var made: Dictionary[String, Dictionary] = {}
	for job: Array in jobs:
		var rows: Array[Array] = job[1]
		var place: Vector3 = job[2]
		made[str(job[0])] = near_look(file, rows, place)
	return made

## Keeps the looks a job made and dresses the pieces that waited for them; a piece asked after wanted() ran stays waiting.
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

## The stored tile rows of the room's storey within NEAR of `at`.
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

## The look of the wall points within NEAR of `at` in those rows.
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

## Appends the tone and the layers of each point of `arrays` within NEAR of `at`.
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

## The stored byte as 0 to 1, 0 past the end.
static func byte_of(bytes: PackedByteArray, at: int) -> float:
	return bytes[at] / FULL if at < bytes.size() else 0.0

## The shader values of the points: their hue at the lightness of the open ones, and the mean of what covers them; empty without points.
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

## A tone's lightness.
static func light_of(tone: Color) -> float:
	return Vector3(tone.r, tone.g, tone.b).dot(LUMA)

## Decodes only what the look needs of a stored batch: positions, tones and layers.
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
