class_name FrameLandFile
extends RefCounted
## The reader of the land and water the bake made for each local frame of two storeys or more (data/world/frame_land.bin,
## bake/side_pieces/frame_land.py, FEAT.231): the header, a frame's points, the body a room stands in, the rock's ceiling (FIX.449). FrameLand
## (src/runtime/world/frame_land.gd) draws it. In the rooms layer, so that MapTerrain's sea look asks the bake's bodies.
##
## The file: b"Z" + zstd(raw) or b"D" + zlib(raw); raw = b"FLND" + u32 header length + the header (json) + the points. A frame's points are
## wide * per columns by deep * per rows, row 0 the north (bake/side_pieces/frame_land.py's header), planes one after another from the frame's `offset`:
## height i16 (hundredths of a unit, the frame's own units: storey * level_height + floor), kind u8 (open, room, rock, water, shell), face u8 (0 none,
## else 1 + the family's index in the header's `families`), water u8 (0 dry, else a body's id), storey i8 (the storey of the room the point took
## its height from, the frame's lowest where none: FrameLand cuts the land at the storey shown with it; schema 2). Schema 3 (FIX.652): the kind
## SHELL, the points the cave shell's rock owns, and the header's `shells`, the same points of a shell frame with no land, a bit each
## (shell_plane()). Schema 5 (FIX.974): `shells` holds a plane for each storey the frame has rooms on, by that storey's rooms alone
## ({"west", "north", "wide", "deep", "count", "storeys": {storey: offset}}); a file of another schema is refused.

const OPEN: int = 0
const ROOM: int = 1
const ROCK: int = 2
const WATER: int = 3
## A land's point the cave shell's rock owns (bake/side_pieces/frame_land.py shell_rock(), less a room's own and the strip past a mouth): the land draws
## none there (as_rock()); the surround reads the shell's rock from shell_plane() (FIX.652 option C).
const SHELL: int = 4
const SCHEMA: int = 5
const SCHEMA_OLDEST: int = 5
## The storey plane's index (plane_at_index()'s planes: 1 kind, 2 face, 3 water, 4 storey).
const STOREY_PLANE: int = 4
const CUT_RISE: float = 0.15

var header: Dictionary = {}
var body: PackedByteArray = PackedByteArray()
var reason: String = ""
var loaded: bool = false

const CAPS_MOST: int = 8
## Points a room's or a body's ceiling for the surround's rock reaches past it (cap_of()): a fine step of the surround's mesh
## (InstanceSurround.FINE), so that no triangle of it reaches from rock standing high over a room.
const CAP_REACH: int = 2
var _caps: Dictionary[String, Dictionary] = {}
var _caps_lock := Mutex.new()
const FILE: String = BakeFolder.FRAME_LAND
const HELD: StringName = &"frame_land"

static func of(catalogue: Object) -> FrameLandFile:
	if catalogue == null:
		return FrameLandFile.new()
	if not catalogue.has_meta(HELD):
		var made := FrameLandFile.new()
		made.read(MapBake.in_map(catalogue, FILE))
		catalogue.set_meta(HELD, made)
	return catalogue.get_meta(HELD) as FrameLandFile

static func has(catalogue: Object, frame: StringName) -> bool:
	return of(catalogue).has_frame(frame)

func has_frame(frame: StringName) -> bool:
	return loaded and (header.get("frames", {}) as Dictionary).has(str(frame))

## Reads `path`. False (with `reason`) where it is missing or not this format.
func read(path: String) -> bool:
	loaded = false
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if packed.size() < 9:
		reason = "cannot read " + path
		return false
	return from_packed(packed)

## Takes the file's bytes (a test's own as well).
func from_packed(packed: PackedByteArray) -> bool:
	loaded = false
	var raw: PackedByteArray
	var codec: String = char(packed[0]) if packed.size() > 0 else ""
	match codec:
		"Z":
			var frame: PackedByteArray = packed.slice(1)
			var size: int = zstd_size(frame)
			if size <= 0:
				reason = "the zstd frame does not say its size"
				return false
			raw = frame.decompress(size, FileAccess.COMPRESSION_ZSTD)
		"D": raw = packed.slice(1).decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
		_:
			reason = "unknown codec"
			return false
	return from_raw(raw)

## Takes the decompressed bytes.
func from_raw(raw: PackedByteArray) -> bool:
	loaded = false
	if raw.size() < 8 or raw.slice(0, 4).get_string_from_ascii() != "FLND":
		reason = "not a frame land file"
		return false
	var size: int = raw.decode_u32(4)
	var parsed: Variant = JSON.parse_string(raw.slice(8, 8 + size).get_string_from_utf8())
	if not parsed is Dictionary or int((parsed as Dictionary).get("schema", 0)) < SCHEMA_OLDEST or int((parsed as Dictionary).get("schema", 0)) > SCHEMA:
		reason = "unknown header or schema"
		return false
	header = parsed
	body = raw.slice(8 + size)
	loaded = true
	return true

## The frame's entry in the header ({} for none).
func entry(frame: StringName) -> Dictionary:
	return (header.get("frames", {}) as Dictionary).get(str(frame), {})

## The points a plane of a frame holds: 0 height (i16), then kind, face, water (u8), storey (i8, storey_at_index()).
func point_count(frame: StringName) -> int:
	return int(entry(frame).get("count", 0))

func cover_plane(frame: StringName) -> PackedByteArray:
	var e := entry(frame)
	var start := int(e.get("cover_offset", -1))
	return body.slice(start, start + point_count(frame)) if start >= 0 else PackedByteArray()

func slope_on(frame: StringName, shown: int) -> PackedByteArray:
	var e := entry(frame)
	var start := int(e.get("slope_offset", -1))
	if start < 0:
		return PackedByteArray()
	var count := point_count(frame)
	var slope := body.slice(start, start + count)
	var levels := int(e["offset"]) + 5 * count
	for k: int in slope.size():
		if body.decode_s8(levels + k) > shown:
			slope[k] = 0
	return slope

func height_at_index(frame: StringName, index: int) -> float:
	var e: Dictionary = entry(frame)
	return float(body.decode_s16(int(e["offset"]) + 2 * index)) / 100.0

func plane_at_index(frame: StringName, plane: int, index: int) -> int:
	var e: Dictionary = entry(frame)
	var count: int = int(e["count"])
	return body[int(e["offset"]) + 2 * count + (plane - 1) * count + index]

## The storey the land at a point stands for (the plane is signed).
func storey_at_index(frame: StringName, index: int) -> int:
	var e: Dictionary = entry(frame)
	return body.decode_s8(int(e["offset"]) + 2 * int(e["count"]) + (STOREY_PLANE - 1) * int(e["count"]) + index)

static func cut_level(head: Dictionary, shown: int) -> float:
	return float(shown) * TypedRead.num(head, "level_height", Grid.LEVEL_HEIGHT) + CUT_RISE

func kinds_on(frame: StringName, shown: int) -> PackedByteArray:
	var e := entry(frame)
	var count := int(e["count"])
	var at := int(e["offset"])
	var kinds := body.slice(at + 2 * count, at + 3 * count)
	var levels := at + 5 * count
	for k: int in count:
		if kinds[k] == ROCK and body.decode_s8(levels + k) > shown:
			kinds[k] = OPEN
	var shell := shell_plane(frame, shown)
	if not shell.is_empty():
		hill_as_rock(kinds, e, shell, shown)
	return kinds

func hill_as_rock(kinds: PackedByteArray, e: Dictionary, shell: Dictionary, shown: int) -> void:
	var per: int = shell["per"]
	var wide: int = int(e["wide"]) * per
	var heights: int = int(e["offset"])
	var levels: int = heights + 5 * int(e["count"])
	var cut: float = cut_level(header, shown) * 100.0
	var rock: PackedByteArray = shell["plane"]
	var rock_wide: int = shell["wide"]
	var rock_deep: int = shell["deep"]
	var west: float = shell["west"]
	var north: float = shell["north"]
	var right: int = roundi((float(e["west"]) - west) * per)
	var down: int = roundi((north - float(e["north"])) * per)
	for k: int in kinds.size():
		if kinds[k] != OPEN or body.decode_s8(levels + k) > shown or body.decode_s16(heights + 2 * k) <= cut:
			continue
		var i: int = k % wide + right
		var j: int = floori(float(k) / wide) + down
		if i < 0 or j < 0 or i >= rock_wide or j >= rock_deep or rock[j * rock_wide + i] == 1:
			kinds[k] = ROCK

func _cached(key: String) -> Variant:
	_caps_lock.lock()
	var kept: Variant = _caps.get(key)
	_caps_lock.unlock()
	return kept

func _keep(key: String, made: Dictionary) -> Dictionary:
	_caps_lock.lock()
	var kept: Dictionary = _caps.get_or_add(key, made)
	if _caps.size() > CAPS_MOST:
		_caps.erase(_caps.keys()[0])
	_caps_lock.unlock()
	return kept

func cap_of(frame: StringName, shown: int = 127) -> Dictionary:
	var key: String = "cap|%s|%d" % [frame, shown]
	var kept: Variant = _cached(key)
	if kept is Dictionary:
		return kept
	var e: Dictionary = entry(frame)
	if e.is_empty():
		return {}
	var per: int = int(header.get("per", 8))
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var count: int = int(e["count"])
	var at: int = int(e["offset"])
	var own := PackedFloat32Array()
	own.resize(count)
	own.fill(INF)
	var rock := PackedByteArray()
	rock.resize(count)
	var lo := Vector2i(wide, deep)
	var hi := Vector2i(-1, -1)
	var kinds := kinds_on(frame, shown)
	for k: int in range(count):
		var kind: int = kinds[k]
		if kind == ROOM or kind == WATER:
			own[k] = float(body.decode_s16(at + 2 * k)) / 100.0
		rock[k] = 1 if kind == ROCK or kind == SHELL else 0
	var across: PackedFloat32Array = own.duplicate()
	for k: int in range(count):
		if own[k] == INF:
			continue
		var i: int = k % wide
		var row: int = k - i
		for d: int in range(maxi(i - CAP_REACH, 0), mini(i + CAP_REACH, wide - 1) + 1):
			across[row + d] = minf(across[row + d], own[k])
	var cap: PackedFloat32Array = across.duplicate()
	for k: int in range(count):
		if across[k] == INF:
			continue
		var i: int = k % wide
		var j: int = k / wide
		for d: int in range(maxi(j - CAP_REACH, 0), mini(j + CAP_REACH, deep - 1) + 1):
			cap[d * wide + i] = minf(cap[d * wide + i], across[k])
		lo = Vector2i(mini(lo.x, i), mini(lo.y, maxi(j - CAP_REACH, 0)))
		hi = Vector2i(maxi(hi.x, i), maxi(hi.y, mini(j + CAP_REACH, deep - 1)))
	var said: Dictionary = {"west": float(e["west"]), "north": float(e["north"]), "per": per, "wide": wide, "deep": deep,
		"level_height": float(header.get("level_height", Grid.LEVEL_HEIGHT)), "cap": cap, "rock": rock,
		"box": Rect2i(lo, hi - lo + Vector2i.ONE) if hi.x >= 0 else Rect2i()}
	return _keep(key, said)

## A kind plane as the land draws it: a point of the shell's rock (SHELL) is rock, which the land leaves to others. In place.
static func as_rock(kinds: PackedByteArray) -> void:
	for k: int in range(kinds.size()):
		if kinds[k] == SHELL:
			kinds[k] = ROCK

func shell_plane(frame: StringName, storey: int) -> Dictionary:
	var key: String = "shell|%s|%d" % [frame, storey]
	var kept: Variant = _cached(key)
	if kept is Dictionary:
		return kept
	var said: Dictionary = {}
	var per: int = int(header.get("per", 8))
	var only: Variant = (header.get("shells", {}) as Dictionary).get(str(frame)) if loaded else null
	if only is Dictionary and ((only as Dictionary)["storeys"] as Dictionary).has(str(storey)):
		var s: Dictionary = only
		var count: int = int(s["count"])
		var at: int = int((s["storeys"] as Dictionary)[str(storey)])
		var bits: PackedByteArray = body.slice(at, at + (count + 7) / 8)
		var plane := PackedByteArray()
		plane.resize(count)
		for k: int in range(count):
			plane[k] = (bits[k >> 3] >> (7 - (k & 7))) & 1
		said = {"west": float(s["west"]), "north": float(s["north"]), "per": per, "wide": int(s["wide"]) * per, "deep": int(s["deep"]) * per, "plane": plane}
	return _keep(key, said)

func sea_level(frame: StringName) -> float:
	var lowest: float = NAN
	for found: Dictionary in entry(frame).get("bodies", []):
		if str(found.get("kind", "")) == "sea":
			lowest = float(found["level"]) if is_nan(lowest) else minf(lowest, float(found["level"]))
	return lowest

func wet_at(frame: StringName, lattice: Vector2, body_id: int) -> bool:
	var index: int = index_of(frame, lattice)
	return index >= 0 and plane_at_index(frame, 1, index) != ROCK and plane_at_index(frame, 3, index) == body_id

func way_out_cells(frame: StringName) -> Array:
	var found: Variant = (header.get("ways_out", {}) as Dictionary).get(str(frame)) if loaded else null
	return found as Array if found is Array else []

## The index of the point at a lattice position (the frame's cells, a room's rectangle plus 0.5), -1 off the land.
func index_of(frame: StringName, lattice: Vector2) -> int:
	var e: Dictionary = entry(frame)
	if e.is_empty():
		return -1
	var per: int = int(header.get("per", 8))
	var column: int = floori((lattice.x - float(e["west"])) * per)
	var row: int = floori((float(e["north"]) + 1.0 - lattice.y) * per)
	if column < 0 or row < 0 or column >= int(e["wide"]) * per or row >= int(e["deep"]) * per:
		return -1
	return row * int(e["wide"]) * per + column

func bed_at(frame: StringName, middle: Vector2) -> float:
	var index := index_of(frame, middle + Vector2(0.5, 0.5))
	return height_at_index(frame, index) if index >= 0 else NAN

func spot_at(frame: StringName, middle: Vector2) -> Dictionary:
	var index := index_of(frame, middle + Vector2(0.5, 0.5))
	if index < 0:
		return {}
	var body := body_at(frame, middle)
	return {"wet": not body.is_empty(), "y": height_at_index(frame, index) if body.is_empty() else float(body["level"])}

func slope_at(frame: StringName, middle: Vector2) -> float:
	var step: float = 1.0 / TypedRead.num(header, "per", 8.0)
	var first := middle + Vector2(0.5, 0.5) - Vector2.ONE * step * 0.5
	var e := entry(frame)
	var part := Vector2(fposmod(first.x - TypedRead.num(e, "west"), step), fposmod(first.y - TypedRead.num(e, "north"), step)) / step
	var total: float = 0.0
	var held: float = 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var index := index_of(frame, first + corner * step)
		if index < 0 or not plane_at_index(frame, 1, index) in [OPEN, WATER]:
			continue
		var share: float = lerpf(1.0 - part.x, part.x, corner.x) * lerpf(1.0 - part.y, part.y, corner.y)
		total += height_at_index(frame, index) * share
		held += share
	if held <= 0.0:
		return NAN
	var body := body_at(frame, middle)
	return total / held if body.is_empty() else maxf(total / held, TypedRead.num(body, "level"))

func banked_room(frame: StringName, id: String, rect: Rect2) -> bool:
	return has_frame(frame) and sheet_of(frame, id, rect) and body_at(frame, rect.get_center()).has("course")

func body_at(frame: StringName, middle: Vector2) -> Dictionary:
	var index: int = index_of(frame, middle + Vector2(0.5, 0.5))
	if index < 0:
		return {}
	var id: int = plane_at_index(frame, 3, index)
	if id == 0:
		return {}
	for found: Variant in entry(frame).get("bodies", []):
		if int((found as Dictionary).get("id", -1)) == id:
			return found
	return {}

static func sheet_room(layout: MapLayout, id: String) -> bool:
	var frame: StringName = layout.frame_of(id)
	var file: FrameLandFile = of(layout.catalogue())
	return file.has_frame(frame) and file.sheet_of(frame, id, layout.rect_of(id))

static func land_under_deck(layout: MapLayout, id: String) -> bool:
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return layout.ground != null and layout.ground.land_under_deck(id)
	var file: FrameLandFile = of(layout.catalogue())
	return file.has_frame(frame) and (file.water_under(frame, layout.rect_of(id)) or file.dike_under(frame, id))

func dike_under(frame: StringName, id: String) -> bool:
	return id in TypedRead.arr(entry(frame), "spans")

func beach_room(frame: StringName, id: String) -> bool:
	return id in TypedRead.arr(entry(frame), "beaches")

static func beach_floor(layout: MapLayout, id: String) -> bool:
	return of(layout.catalogue()).beach_room(layout.frame_of(id), id)

func water_under(frame: StringName, rect: Rect2) -> bool:
	return not body_at(frame, rect.get_center()).is_empty()

func sheet_of(frame: StringName, id: String, rect: Rect2) -> bool:
	return (body_at(frame, rect.position + rect.size * 0.5).get("rooms", []) as Array).has(id)

## Whether room `id` of a frame with a land lies in a body of the sea: the bake's body decides, never the words (RoomFloor.sea_look()).
static func sea_room(layout: MapLayout, id: String) -> bool:
	var rect: Rect2 = layout.rect_of(id)
	return str(of(layout.catalogue()).body_at(layout.frame_of(id), rect.position + rect.size * 0.5).get("kind", "")) == "sea"

static func zstd_size(frame: PackedByteArray) -> int:
	if frame.size() < 6 or frame.decode_u32(0) != 0xFD2FB528:
		return 0
	var descriptor: int = frame[4]
	var flag: int = descriptor >> 6
	var single: bool = ((descriptor >> 5) & 1) == 1
	var at: int = 5 + (0 if single else 1) + [0, 1, 2, 4][descriptor & 3]
	match flag:
		0: return int(frame[at]) if single else 0
		1: return frame.decode_u16(at) + 256
		2: return frame.decode_u32(at)
	return int(frame.decode_u64(at))
