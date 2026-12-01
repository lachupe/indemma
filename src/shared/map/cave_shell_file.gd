class_name CaveShellFile
extends RefCounted
## The bake's cave shells (bake/cave_shell/step.py, FEAT.212 proof of concept): one rock hollow a storey for the places it lists, cut into
## tiles packed one by one. Only the header stays in memory; a tile is read and unpacked on a worker when it is wanted (CaveShellDraw).
## No file: nothing owns a room and the game draws as it always did.
## Every section is read through the handle the header was read from (FIX.657): a landing or a store pull renames a new file over the
## name while the game runs, and the old header's offsets read in the new file found no shell (no walls, no rock) and decoded past the
## ends of what they unpacked. The open handle keeps the file the header describes. Every unpacked section is also held to its stated
## size and every record to the section's end: what does not fit is left out with a warning that says why, never read out of bounds.

const NAME: String = "cave_shell.bin"
const HEADER: int = 8
const MAGIC: String = "CSH7"
## The file before FEAT.453: its points carry no surfaces (POINT_BYTES_OLD), so the shell draws the land's rock everywhere until rebaked.
const MAGIC_OLD: String = "CSH5"
## Bytes a point (bake/cave_shell/packing.py POINT_BYTES): position 6, normal 2, tone 3, surfaces LAYER_BYTES.
const POINT_BYTES: int = 19
const POINT_BYTES_OLD: int = 11
const LAYER_BYTES: int = 8
## Bytes a point by the file's magic (packing.py POINT_BYTES_OF): CSH6 had four overlays (no dirt), CSH5 no surfaces; each still reads.
const POINT_BYTES_OF: Dictionary[String, int] = {MAGIC: POINT_BYTES, "CSH6": 18, MAGIC_OLD: POINT_BYTES_OLD}
## A batch's surfaces, in its mesh's CUSTOM0 (the layer that weighs most, the next, how much of the first shows, wet) and CUSTOM1 (moss,
## organic, mineral, dirt): four bytes each, which the shell's shader reads as 0..1 (cave_shell_top.gdshader).
const LAYER_FORMAT: int = (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
const TONE_STEPS: float = 128.0
const QUANTUM: float = 64.0

var frames: Dictionary = {}
var owned: Dictionary[String, bool] = {}
var path: String = ""
var start: int = 0
var tile: float = 128.0
## "room:side" -> the leaf of a door that is the cave's own rock (a boulder): it stands in the shell's opening, with no frame.
var doors: Dictionary = {}
## "room" -> {"up" | "down" -> the bake's record of the way: at, facing, way, size, opening, hidden} (bake/cave_shell/ways.py written()).
var ways: Dictionary[String, Dictionary] = {}
## Each shell room's frame, and the frames' room maps once read (field_of()), under `_fields_lock`.
var frame_of: Dictionary[String, String] = {}
var _fields: Dictionary[String, Dictionary] = {}
var _fields_lock := Mutex.new()
## Each shell room's rock colour.
var rock_of: Dictionary[String, String] = {}
## The names of the formations a room's pieces number (CaveFormations).
var formation_kinds: Array = []
## The surfaces' names in the order of the points' layer bytes (bake/cave_shell/tone.py LAYERS; "" the land's rock), from the header.
var layers: Array = [""]
## Bytes a point in this file's tiles: POINT_BYTES, or POINT_BYTES_OLD for a file before FEAT.453.
var point_bytes: int = POINT_BYTES
## The file the header was read from, kept open: sections come from it, whatever is renamed over `path` later. Seek and read under the lock.
var opened: FileAccess = null
var _read_lock := Mutex.new()
## The faults already reported, so that a broken file warns once a kind.
var _warned: Dictionary[String, bool] = {}

## The shells of `catalogue`'s map, read once and kept on it: known from the first room built, before the edge table has loaded.
static func of(catalogue: Object) -> CaveShellFile:
	if catalogue == null:
		return CaveShellFile.new()
	if not catalogue.has_meta(&"cave_shells"):
		catalogue.set_meta(&"cave_shells", read())
	return catalogue.get_meta(&"cave_shells") as CaveShellFile

## The header of the bake folder's file (or of the file at `named`), or an empty one.
static func read(named: String = "") -> CaveShellFile:
	var file := CaveShellFile.new()
	if named.is_empty():
		named = BakeFolder.named(NAME)
	if not FileAccess.file_exists(named):
		return file
	var handle: FileAccess = FileAccess.open(named, FileAccess.READ)
	var magic: String = handle.get_buffer(4).get_string_from_ascii() if handle != null and handle.get_length() >= HEADER else ""
	if not POINT_BYTES_OF.has(magic):
		push_warning("CaveShellFile: %s is not a shell file" % named)
		return file
	file.point_bytes = POINT_BYTES_OF[magic]
	var length: int = handle.get_32()
	var header: Variant = JSON.parse_string(handle.get_buffer(length).get_string_from_utf8())
	if not header is Dictionary:
		return file
	file.frames = (header as Dictionary).get("frames", {})
	file.tile = float((header as Dictionary).get("tile", 128.0))
	file.formation_kinds = (header as Dictionary).get("formations", [])
	file.layers = (header as Dictionary).get("layers", [""])
	file.path = named
	file.start = HEADER + length
	file.opened = handle
	for frame: String in file.frames:
		for room: Variant in file.frames[frame]["rooms"]:
			file.owned[str(room)] = true
			file.rock_of[str(room)] = str(file.frames[frame]["rock"])
			file.frame_of[str(room)] = frame
		file.doors.merge(file.frames[frame].get("doors", {}) as Dictionary)
		for room: Variant in (file.frames[frame].get("ways", {}) as Dictionary):
			file.ways[str(room)] = (file.frames[frame]["ways"] as Dictionary)[room]
	return file

## What frame `frame`'s rock is drawn as: its colour, the key CaveShellDraw makes its materials by. Each point's surface (ice, hewn...)
## is in its tile's layer bytes (FEAT.453), its colour against the frame's in its tone.
func look_of(frame: String) -> String:
	return str((frames.get(frame, {}) as Dictionary).get("rock", "6a6058"))

## The heart of vast place `place` in `frame`: {x, y (plan units), up (over the floor), range, veils}, {} for none.
func hall_of(frame: String, place: String) -> Dictionary:
	if not frames.has(frame):
		return {}
	return ((frames[frame] as Dictionary).get("halls", {}) as Dictionary).get(place, {})

## Where the bake stands room `id`'s way `direction` ("up" | "down"), as the layout's anchor fields: {at, size, facing, way}, units east and north of the
## room's middle; {} where the bake wrote none (RoomLayout.placed_own() then uses its own rules). The one reader of the header's `ways`.
func way_spot(id: String, direction: String) -> Dictionary:
	var record: Variant = (ways.get(id, {}) as Dictionary).get(direction)
	if not record is Dictionary:
		return {}
	var row: Dictionary = record
	var at: Variant = row.get("at")
	var size: Variant = row.get("size")
	if not (at is Array and (at as Array).size() == 2 and size is Array and (size as Array).size() == 2 and row.has("facing") and row.has("way")):
		return {}
	return {"at": [float(at[0]), float(at[1])], "size": [float(size[0]), float(size[1])], "facing": float(row["facing"]), "way": str(row["way"])}

## Whether the bake left room `id`'s way `direction` whole (a hidden way: no opening cut until it is found).
func way_hidden(id: String, direction: String) -> bool:
	return bool(((ways.get(id, {}) as Dictionary).get(direction, {}) as Dictionary).get("hidden", false))

## The leaf of the rock door on room `id`'s side named `side`, "" for none.
func door_leaf(id: String, side: String) -> String:
	return str((doors.get("%s:%s" % [id, side], {}) as Dictionary).get("leaf", ""))

## The opening that door fills: half its width, its top, half its depth.
func door_clear(id: String, side: String) -> Vector3:
	var clear: Array = (doors.get("%s:%s" % [id, side], {}) as Dictionary).get("clear", [1.5, 2.6, 0.8])
	return Vector3(float(clear[0]), float(clear[1]), float(clear[2]))

## What room `id` is really like (CaveRoomField), null for a room with no map (not the shell's, or one of water). Any thread.
func field_of(id: String) -> CaveRoomField:
	if not frame_of.has(id):
		return null
	var frame: String = frame_of[id]
	_fields_lock.lock()
	if not _fields.has(frame):
		_fields[frame] = read_fields(frames[frame]["fields"] as Array)
	var field: CaveRoomField = _fields[frame].get(id) as CaveRoomField
	_fields_lock.unlock()
	return field

## A frame's block of room maps (bake/cave_shell/packing.py pack_fields()).
func read_fields(row: Array) -> Dictionary:
	var out: Dictionary = {}
	var raw: PackedByteArray = section(row)
	if raw.size() < 4:
		return out
	var at: int = 4
	for index: int in range(raw.decode_u32(0)):
		if at + 16 > raw.size():
			fault("a room map's head runs past its block's end")
			break
		var field := CaveRoomField.new()
		var id: String = str(raw.decode_u32(at))
		field.columns = raw.decode_u16(at + 4)
		field.rows = raw.decode_u16(at + 6)
		field.west = raw.decode_float(at + 8)
		field.north = raw.decode_float(at + 12)
		at += 16
		var cells: int = field.columns * field.rows
		if at + cells * 3 + 2 > raw.size():
			fault("a room map's cells run past its block's end")
			break
		field.depths = raw.slice(at, at + cells)
		field.floors = raw.slice(at + cells, at + cells * 3)
		at += cells * 3
		var pieces: int = raw.decode_u16(at)
		if at + 2 + pieces * CaveRoomField.PIECE > raw.size():
			fault("a room map's formations run past its block's end")
			break
		field.pieces = raw.slice(at + 2, at + 2 + pieces * CaveRoomField.PIECE)
		at += 2 + pieces * CaveRoomField.PIECE
		if field.columns < 2 or field.rows < 2:
			fault("a room map smaller than 2 by 2 cells (room %s)" % id)
			continue   # CaveRoomField reads a cell and the one past it: a room with none such is a room with no map
		out[id] = field
	return out

## Whether the shell draws room `id`'s walls and ceiling.
func owns(id: String) -> bool:
	return owned.has(id)

## Says once why part of the file is left out.
func fault(why: String) -> void:
	_read_lock.lock()
	var first: bool = not _warned.has(why)
	_warned[why] = true
	_read_lock.unlock()
	if first:
		push_warning("CaveShellFile: %s in %s: that part of the shell is left out" % [why, path])

## Any thread: one section of the file ([offset, packed, raw] of the header), unpacked from the file the header came from, exactly `raw`
## bytes; empty, with the reason said once, where it cannot be.
func section(row: Array) -> PackedByteArray:
	if opened == null or row.size() < 3:
		return PackedByteArray()
	var packed: int = int(row[1])
	var size: int = int(row[2])
	_read_lock.lock()
	var held: int = opened.get_length()
	var bytes := PackedByteArray()
	if start + int(row[0]) + packed <= held:
		opened.seek(start + int(row[0]))
		bytes = opened.get_buffer(packed)
	_read_lock.unlock()
	if bytes.size() != packed:
		fault("a section past the file's end")
		return PackedByteArray()
	var raw: PackedByteArray = bytes.decompress(size, FileAccess.COMPRESSION_ZSTD) if size > 0 else PackedByteArray()
	if raw.size() != size:
		fault("a section that does not unpack to the size its header gives")
		return PackedByteArray()
	return raw

## Any thread: one tile ([offset, packed, raw] of the header) as [[batch, mesh arrays]...], [] where it cannot be read.
func batches_of(row: Array) -> Array:
	return decode_tile(section(row), self)

## Adds a decoded batch's arrays to `mesh` as a surface, its surfaces' bytes (CUSTOM0, CUSTOM1) in LAYER_FORMAT where it has them.
static func add_batch(mesh: ArrayMesh, arrays: Array) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, LAYER_FORMAT if arrays[Mesh.ARRAY_CUSTOM0] != null else 0)

## A tile's raw bytes (bake/cave_shell/packing.py pack_tile()) as [[batch, mesh arrays]...]: the batches that lie whole in `raw` and index
## only their own points; the first that does not ends the tile, and `file` (if any) says why. A file before FEAT.453 has no surfaces.
static func decode_tile(raw: PackedByteArray, file: CaveShellFile = null) -> Array:
	var out: Array = []
	var at: int = 0
	var size: int = file.point_bytes if file != null else POINT_BYTES
	while at < raw.size():
		var why: String = batch_fault(raw, at, size)
		if not why.is_empty():
			if file != null:
				file.fault(why)
			break
		var points: int = raw.decode_u32(at + 1)
		var count: int = raw.decode_u32(at + 5)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions(raw, at + 21, points, Vector3i(raw.decode_s32(at + 9), raw.decode_s32(at + 13), raw.decode_s32(at + 17)))
		arrays[Mesh.ARRAY_NORMAL] = normals(raw, at + 21 + points * 6, points)
		arrays[Mesh.ARRAY_COLOR] = tones(raw, at + 21 + points * 8, points)
		if size > POINT_BYTES_OLD:
			var surfaces: Array[PackedByteArray] = layer_bytes(raw, at + 21 + points * 11, points, size - POINT_BYTES_OLD)
			arrays[Mesh.ARRAY_CUSTOM0] = surfaces[0]
			arrays[Mesh.ARRAY_CUSTOM1] = surfaces[1]
		var index: PackedInt32Array = indices(raw, at + 21 + points * size, count, points)
		if index.size() != count:
			if file != null:
				file.fault("a batch's triangles name points it does not have")
			break
		arrays[Mesh.ARRAY_INDEX] = index
		out.append([raw[at], arrays])
		at += 21 + points * size + count * 2
	return out

## Why the batch at `at` of a tile's bytes (`size` bytes a point) cannot be read, "" when it lies whole in them.
static func batch_fault(raw: PackedByteArray, at: int, size: int = POINT_BYTES) -> String:
	if at + 21 > raw.size():
		return "a batch's head runs past its tile's end"
	var points: int = raw.decode_u32(at + 1)
	var count: int = raw.decode_u32(at + 5)
	if points <= 0 or points > 0xFFFF or count % 3 != 0:
		return "a batch with no points, too many, or a broken triangle"
	if at + 21 + points * size + count * 2 > raw.size():
		return "a batch's points or triangles run past its tile's end"
	return ""

## The points of a batch: three axes, each its low bytes then its high bytes, steps from the point before.
static func positions(raw: PackedByteArray, at: int, points: int, base: Vector3i) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(points)
	var x: int = 0
	var y: int = 0
	var z: int = 0
	for k: int in range(points):
		x = (x + (raw[at + k] | raw[at + points + k] << 8)) & 0xFFFF
		y = (y + (raw[at + points * 2 + k] | raw[at + points * 3 + k] << 8)) & 0xFFFF
		z = (z + (raw[at + points * 4 + k] | raw[at + points * 5 + k] << 8)) & 0xFFFF
		out[k] = Vector3((base.x + x) / QUANTUM, (base.y + y) / QUANTUM, (base.z + z) / QUANTUM)
	return out

## The normals of a batch: two octahedral bytes each, steps from the one before.
static func normals(raw: PackedByteArray, at: int, points: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(points)
	var a: int = 0
	var b: int = 0
	for k: int in range(points):
		a = (a + raw[at + k]) & 0xFF
		b = (b + raw[at + points + k]) & 0xFF
		var u: float = (a - 256 if a > 127 else a) / 127.0
		var v: float = (b - 256 if b > 127 else b) / 127.0
		var up: float = 1.0 - absf(u) - absf(v)
		if up < 0.0:
			var folded: float = (1.0 - absf(v)) * (1.0 if u >= 0.0 else -1.0)
			v = (1.0 - absf(u)) * (1.0 if v >= 0.0 else -1.0)
			u = folded
		out[k] = Vector3(u, up, v).normalized()
	return out

## What each point's rock is multiplied by: three bytes, steps from the point before.
static func tones(raw: PackedByteArray, at: int, points: int) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(points)
	var r: int = 0
	var g: int = 0
	var b: int = 0
	for k: int in range(points):
		r = (r + raw[at + k]) & 0xFF
		g = (g + raw[at + points + k]) & 0xFF
		b = (b + raw[at + points * 2 + k]) & 0xFF
		out[k] = Color(r / TONE_STEPS, g / TONE_STEPS, b / TONE_STEPS)
	return out

## The surfaces of a batch's points: `planes` planes (LAYER_BYTES; 7 in a CSH6 file, its dirt 0), each steps from the point before, as
## [CUSTOM0, CUSTOM1] of four bytes a point.
static func layer_bytes(raw: PackedByteArray, at: int, points: int, planes: int = LAYER_BYTES) -> Array[PackedByteArray]:
	var first := PackedByteArray()
	var second := PackedByteArray()
	first.resize(points * 4)
	second.resize(points * 4)
	var run: PackedInt32Array = PackedInt32Array()
	run.resize(LAYER_BYTES)
	for k: int in range(points):
		for c: int in range(planes):
			run[c] = (run[c] + raw[at + points * c + k]) & 0xFF
		first[k * 4] = run[0]
		first[k * 4 + 1] = run[1]
		first[k * 4 + 2] = run[2]
		first[k * 4 + 3] = run[3]
		second[k * 4] = run[4]
		second[k * 4 + 1] = run[5]
		second[k * 4 + 2] = run[6]
		second[k * 4 + 3] = run[7]
	return [first, second]

## The indices of a batch: low bytes then high bytes, steps from the index before. Empty where one names a point past `points`.
static func indices(raw: PackedByteArray, at: int, count: int, points: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(count)
	var index: int = 0
	for k: int in range(count):
		index = (index + (raw[at + k] | raw[at + count + k] << 8)) & 0xFFFF
		if index >= points:
			return PackedInt32Array()
		out[k] = index
	return out
