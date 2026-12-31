class_name FrameLandFile
extends RefCounted
const LapSpy_frame_land_file = preload("res://tools/lap_spy.gd")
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
	LapSpy_frame_land_file.lap("frame_land_file:44")
	if catalogue == null:
		LapSpy_frame_land_file.lap("frame_land_file:45")
		return FrameLandFile.new()
	LapSpy_frame_land_file.lap("frame_land_file:46")
	if not catalogue.has_meta(HELD):
		LapSpy_frame_land_file.lap("frame_land_file:47")
		var made := FrameLandFile.new()
		LapSpy_frame_land_file.lap("frame_land_file:48")
		made.read(MapBake.in_map(catalogue, FILE))
		LapSpy_frame_land_file.lap("frame_land_file:49")
		catalogue.set_meta(HELD, made)
	LapSpy_frame_land_file.lap("frame_land_file:50")
	return catalogue.get_meta(HELD) as FrameLandFile

static func has(catalogue: Object, frame: StringName) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:53")
	return of(catalogue).has_frame(frame)

func has_frame(frame: StringName) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:56")
	return loaded and (header.get("frames", {}) as Dictionary).has(str(frame))

## Reads `path`. False (with `reason`) where it is missing or not this format.
func read(path: String) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:60")
	loaded = false
	LapSpy_frame_land_file.lap("frame_land_file:61")
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	LapSpy_frame_land_file.lap("frame_land_file:62")
	if packed.size() < 9:
		LapSpy_frame_land_file.lap("frame_land_file:63")
		reason = "cannot read " + path
		LapSpy_frame_land_file.lap("frame_land_file:64")
		return false
	LapSpy_frame_land_file.lap("frame_land_file:65")
	return from_packed(packed)

## Takes the file's bytes (a test's own as well).
func from_packed(packed: PackedByteArray) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:69")
	loaded = false
	LapSpy_frame_land_file.lap("frame_land_file:70")
	var raw: PackedByteArray
	LapSpy_frame_land_file.lap("frame_land_file:71")
	var codec: String = char(packed[0]) if packed.size() > 0 else ""
	LapSpy_frame_land_file.lap("frame_land_file:72")
	match codec:
		"Z":
			LapSpy_frame_land_file.lap("frame_land_file:74")
			var frame: PackedByteArray = packed.slice(1)
			LapSpy_frame_land_file.lap("frame_land_file:75")
			var size: int = zstd_size(frame)
			LapSpy_frame_land_file.lap("frame_land_file:76")
			if size <= 0:
				LapSpy_frame_land_file.lap("frame_land_file:77")
				reason = "the zstd frame does not say its size"
				LapSpy_frame_land_file.lap("frame_land_file:78")
				return false
			LapSpy_frame_land_file.lap("frame_land_file:79")
			raw = frame.decompress(size, FileAccess.COMPRESSION_ZSTD)
		"D": raw = packed.slice(1).decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
		_:
			LapSpy_frame_land_file.lap("frame_land_file:82")
			reason = "unknown codec"
			LapSpy_frame_land_file.lap("frame_land_file:83")
			return false
	LapSpy_frame_land_file.lap("frame_land_file:84")
	return from_raw(raw)

## Takes the decompressed bytes.
func from_raw(raw: PackedByteArray) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:88")
	loaded = false
	LapSpy_frame_land_file.lap("frame_land_file:89")
	if raw.size() < 8 or raw.slice(0, 4).get_string_from_ascii() != "FLND":
		LapSpy_frame_land_file.lap("frame_land_file:90")
		reason = "not a frame land file"
		LapSpy_frame_land_file.lap("frame_land_file:91")
		return false
	LapSpy_frame_land_file.lap("frame_land_file:92")
	var size: int = raw.decode_u32(4)
	LapSpy_frame_land_file.lap("frame_land_file:93")
	var parsed: Variant = JSON.parse_string(raw.slice(8, 8 + size).get_string_from_utf8())
	LapSpy_frame_land_file.lap("frame_land_file:94")
	if not parsed is Dictionary or int((parsed as Dictionary).get("schema", 0)) < SCHEMA_OLDEST or int((parsed as Dictionary).get("schema", 0)) > SCHEMA:
		LapSpy_frame_land_file.lap("frame_land_file:95")
		reason = "unknown header or schema"
		LapSpy_frame_land_file.lap("frame_land_file:96")
		return false
	LapSpy_frame_land_file.lap("frame_land_file:97")
	header = parsed
	LapSpy_frame_land_file.lap("frame_land_file:98")
	body = raw.slice(8 + size)
	LapSpy_frame_land_file.lap("frame_land_file:99")
	loaded = true
	LapSpy_frame_land_file.lap("frame_land_file:100")
	return true

## The frame's entry in the header ({} for none).
func entry(frame: StringName) -> Dictionary:
	LapSpy_frame_land_file.lap("frame_land_file:104")
	return (header.get("frames", {}) as Dictionary).get(str(frame), {})

## The points a plane of a frame holds: 0 height (i16), then kind, face, water (u8), storey (i8, storey_at_index()).
func point_count(frame: StringName) -> int:
	LapSpy_frame_land_file.lap("frame_land_file:108")
	return int(entry(frame).get("count", 0))

func cover_plane(frame: StringName) -> PackedByteArray:
	LapSpy_frame_land_file.lap("frame_land_file:111")
	var e := entry(frame)
	LapSpy_frame_land_file.lap("frame_land_file:112")
	var start := int(e.get("cover_offset", -1))
	LapSpy_frame_land_file.lap("frame_land_file:113")
	return body.slice(start, start + point_count(frame)) if start >= 0 else PackedByteArray()

func slope_on(frame: StringName, shown: int) -> PackedByteArray:
	LapSpy_frame_land_file.lap("frame_land_file:116")
	var e := entry(frame)
	LapSpy_frame_land_file.lap("frame_land_file:117")
	var start := int(e.get("slope_offset", -1))
	LapSpy_frame_land_file.lap("frame_land_file:118")
	if start < 0:
		LapSpy_frame_land_file.lap("frame_land_file:119")
		return PackedByteArray()
	LapSpy_frame_land_file.lap("frame_land_file:120")
	var count := point_count(frame)
	LapSpy_frame_land_file.lap("frame_land_file:121")
	var slope := body.slice(start, start + count)
	LapSpy_frame_land_file.lap("frame_land_file:122")
	var levels := int(e["offset"]) + 5 * count
	LapSpy_frame_land_file.lap("frame_land_file:123")
	for k: int in slope.size():
		LapSpy_frame_land_file.lap("frame_land_file:124")
		if body.decode_s8(levels + k) > shown:
			LapSpy_frame_land_file.lap("frame_land_file:125")
			slope[k] = 0
	LapSpy_frame_land_file.lap("frame_land_file:126")
	return slope

func height_at_index(frame: StringName, index: int) -> float:
	LapSpy_frame_land_file.lap("frame_land_file:129")
	var e: Dictionary = entry(frame)
	LapSpy_frame_land_file.lap("frame_land_file:130")
	return float(body.decode_s16(int(e["offset"]) + 2 * index)) / 100.0

func plane_at_index(frame: StringName, plane: int, index: int) -> int:
	LapSpy_frame_land_file.lap("frame_land_file:133")
	var e: Dictionary = entry(frame)
	LapSpy_frame_land_file.lap("frame_land_file:134")
	var count: int = int(e["count"])
	LapSpy_frame_land_file.lap("frame_land_file:135")
	return body[int(e["offset"]) + 2 * count + (plane - 1) * count + index]

## The storey the land at a point stands for (the plane is signed).
func storey_at_index(frame: StringName, index: int) -> int:
	LapSpy_frame_land_file.lap("frame_land_file:139")
	var e: Dictionary = entry(frame)
	LapSpy_frame_land_file.lap("frame_land_file:140")
	return body.decode_s8(int(e["offset"]) + 2 * int(e["count"]) + (STOREY_PLANE - 1) * int(e["count"]) + index)

static func cut_level(head: Dictionary, shown: int) -> float:
	LapSpy_frame_land_file.lap("frame_land_file:143")
	return float(shown) * TypedRead.num(head, "level_height", Grid.LEVEL_HEIGHT) + CUT_RISE

func kinds_on(frame: StringName, shown: int) -> PackedByteArray:
	LapSpy_frame_land_file.lap("frame_land_file:146")
	var e := entry(frame)
	LapSpy_frame_land_file.lap("frame_land_file:147")
	var count := int(e["count"])
	LapSpy_frame_land_file.lap("frame_land_file:148")
	var at := int(e["offset"])
	LapSpy_frame_land_file.lap("frame_land_file:149")
	var kinds := body.slice(at + 2 * count, at + 3 * count)
	LapSpy_frame_land_file.lap("frame_land_file:150")
	var levels := at + 5 * count
	LapSpy_frame_land_file.lap("frame_land_file:151")
	for k: int in count:
		LapSpy_frame_land_file.lap("frame_land_file:152")
		if kinds[k] == ROCK and body.decode_s8(levels + k) > shown:
			LapSpy_frame_land_file.lap("frame_land_file:153")
			kinds[k] = OPEN
	LapSpy_frame_land_file.lap("frame_land_file:154")
	var shell := shell_plane(frame, shown)
	LapSpy_frame_land_file.lap("frame_land_file:155")
	if not shell.is_empty():
		LapSpy_frame_land_file.lap("frame_land_file:156")
		hill_as_rock(kinds, e, shell, shown)
	LapSpy_frame_land_file.lap("frame_land_file:157")
	return kinds

func hill_as_rock(kinds: PackedByteArray, e: Dictionary, shell: Dictionary, shown: int) -> void:
	LapSpy_frame_land_file.lap("frame_land_file:160")
	var per: int = shell["per"]
	LapSpy_frame_land_file.lap("frame_land_file:161")
	var wide: int = int(e["wide"]) * per
	LapSpy_frame_land_file.lap("frame_land_file:162")
	var heights: int = int(e["offset"])
	LapSpy_frame_land_file.lap("frame_land_file:163")
	var levels: int = heights + 5 * int(e["count"])
	LapSpy_frame_land_file.lap("frame_land_file:164")
	var cut: float = cut_level(header, shown) * 100.0
	LapSpy_frame_land_file.lap("frame_land_file:165")
	var rock: PackedByteArray = shell["plane"]
	LapSpy_frame_land_file.lap("frame_land_file:166")
	var rock_wide: int = shell["wide"]
	LapSpy_frame_land_file.lap("frame_land_file:167")
	var rock_deep: int = shell["deep"]
	LapSpy_frame_land_file.lap("frame_land_file:168")
	var west: float = shell["west"]
	LapSpy_frame_land_file.lap("frame_land_file:169")
	var north: float = shell["north"]
	LapSpy_frame_land_file.lap("frame_land_file:170")
	var right: int = roundi((float(e["west"]) - west) * per)
	LapSpy_frame_land_file.lap("frame_land_file:171")
	var down: int = roundi((north - float(e["north"])) * per)
	LapSpy_frame_land_file.lap("frame_land_file:172")
	for k: int in kinds.size():
		LapSpy_frame_land_file.lap("frame_land_file:173")
		if kinds[k] != OPEN or body.decode_s8(levels + k) > shown or body.decode_s16(heights + 2 * k) <= cut:
			LapSpy_frame_land_file.lap("frame_land_file:174")
			continue
		LapSpy_frame_land_file.lap("frame_land_file:175")
		var i: int = k % wide + right
		LapSpy_frame_land_file.lap("frame_land_file:176")
		var j: int = floori(float(k) / wide) + down
		LapSpy_frame_land_file.lap("frame_land_file:177")
		if i < 0 or j < 0 or i >= rock_wide or j >= rock_deep or rock[j * rock_wide + i] == 1:
			LapSpy_frame_land_file.lap("frame_land_file:178")
			kinds[k] = ROCK

func _cached(key: String) -> Variant:
	LapSpy_frame_land_file.lap("frame_land_file:181")
	_caps_lock.lock()
	LapSpy_frame_land_file.lap("frame_land_file:182")
	var kept: Variant = _caps.get(key)
	LapSpy_frame_land_file.lap("frame_land_file:183")
	_caps_lock.unlock()
	LapSpy_frame_land_file.lap("frame_land_file:184")
	return kept

func _keep(key: String, made: Dictionary) -> Dictionary:
	LapSpy_frame_land_file.lap("frame_land_file:187")
	_caps_lock.lock()
	LapSpy_frame_land_file.lap("frame_land_file:188")
	var kept: Dictionary = _caps.get_or_add(key, made)
	LapSpy_frame_land_file.lap("frame_land_file:189")
	if _caps.size() > CAPS_MOST:
		LapSpy_frame_land_file.lap("frame_land_file:190")
		_caps.erase(_caps.keys()[0])
	LapSpy_frame_land_file.lap("frame_land_file:191")
	_caps_lock.unlock()
	LapSpy_frame_land_file.lap("frame_land_file:192")
	return kept

func cap_of(frame: StringName, shown: int = 127) -> Dictionary:
	LapSpy_frame_land_file.lap("frame_land_file:195")
	var key: String = "cap|%s|%d" % [frame, shown]
	LapSpy_frame_land_file.lap("frame_land_file:196")
	var kept: Variant = _cached(key)
	LapSpy_frame_land_file.lap("frame_land_file:197")
	if kept is Dictionary:
		LapSpy_frame_land_file.lap("frame_land_file:198")
		return kept
	LapSpy_frame_land_file.lap("frame_land_file:199")
	var e: Dictionary = entry(frame)
	LapSpy_frame_land_file.lap("frame_land_file:200")
	if e.is_empty():
		LapSpy_frame_land_file.lap("frame_land_file:201")
		return {}
	LapSpy_frame_land_file.lap("frame_land_file:202")
	var per: int = int(header.get("per", 8))
	LapSpy_frame_land_file.lap("frame_land_file:203")
	var wide: int = int(e["wide"]) * per
	LapSpy_frame_land_file.lap("frame_land_file:204")
	var deep: int = int(e["deep"]) * per
	LapSpy_frame_land_file.lap("frame_land_file:205")
	var count: int = int(e["count"])
	LapSpy_frame_land_file.lap("frame_land_file:206")
	var at: int = int(e["offset"])
	LapSpy_frame_land_file.lap("frame_land_file:207")
	var own := PackedFloat32Array()
	LapSpy_frame_land_file.lap("frame_land_file:208")
	own.resize(count)
	LapSpy_frame_land_file.lap("frame_land_file:209")
	own.fill(INF)
	LapSpy_frame_land_file.lap("frame_land_file:210")
	var rock := PackedByteArray()
	LapSpy_frame_land_file.lap("frame_land_file:211")
	rock.resize(count)
	LapSpy_frame_land_file.lap("frame_land_file:212")
	var lo := Vector2i(wide, deep)
	LapSpy_frame_land_file.lap("frame_land_file:213")
	var hi := Vector2i(-1, -1)
	LapSpy_frame_land_file.lap("frame_land_file:214")
	var kinds := kinds_on(frame, shown)
	LapSpy_frame_land_file.lap("frame_land_file:215")
	for k: int in range(count):
		LapSpy_frame_land_file.lap("frame_land_file:216")
		var kind: int = kinds[k]
		LapSpy_frame_land_file.lap("frame_land_file:217")
		if kind == ROOM or kind == WATER:
			LapSpy_frame_land_file.lap("frame_land_file:218")
			own[k] = float(body.decode_s16(at + 2 * k)) / 100.0
		LapSpy_frame_land_file.lap("frame_land_file:219")
		rock[k] = 1 if kind == ROCK or kind == SHELL else 0
	LapSpy_frame_land_file.lap("frame_land_file:220")
	var across: PackedFloat32Array = own.duplicate()
	LapSpy_frame_land_file.lap("frame_land_file:221")
	for k: int in range(count):
		LapSpy_frame_land_file.lap("frame_land_file:222")
		if own[k] == INF:
			LapSpy_frame_land_file.lap("frame_land_file:223")
			continue
		LapSpy_frame_land_file.lap("frame_land_file:224")
		var i: int = k % wide
		LapSpy_frame_land_file.lap("frame_land_file:225")
		var row: int = k - i
		LapSpy_frame_land_file.lap("frame_land_file:226")
		for d: int in range(maxi(i - CAP_REACH, 0), mini(i + CAP_REACH, wide - 1) + 1):
			LapSpy_frame_land_file.lap("frame_land_file:227")
			across[row + d] = minf(across[row + d], own[k])
	LapSpy_frame_land_file.lap("frame_land_file:228")
	var cap: PackedFloat32Array = across.duplicate()
	LapSpy_frame_land_file.lap("frame_land_file:229")
	for k: int in range(count):
		LapSpy_frame_land_file.lap("frame_land_file:230")
		if across[k] == INF:
			LapSpy_frame_land_file.lap("frame_land_file:231")
			continue
		LapSpy_frame_land_file.lap("frame_land_file:232")
		var i: int = k % wide
		LapSpy_frame_land_file.lap("frame_land_file:233")
		var j: int = k / wide
		LapSpy_frame_land_file.lap("frame_land_file:234")
		for d: int in range(maxi(j - CAP_REACH, 0), mini(j + CAP_REACH, deep - 1) + 1):
			LapSpy_frame_land_file.lap("frame_land_file:235")
			cap[d * wide + i] = minf(cap[d * wide + i], across[k])
		LapSpy_frame_land_file.lap("frame_land_file:236")
		lo = Vector2i(mini(lo.x, i), mini(lo.y, maxi(j - CAP_REACH, 0)))
		LapSpy_frame_land_file.lap("frame_land_file:237")
		hi = Vector2i(maxi(hi.x, i), maxi(hi.y, mini(j + CAP_REACH, deep - 1)))
	LapSpy_frame_land_file.lap("frame_land_file:238")
	var said: Dictionary = {"west": float(e["west"]), "north": float(e["north"]), "per": per, "wide": wide, "deep": deep,
		"level_height": float(header.get("level_height", Grid.LEVEL_HEIGHT)), "cap": cap, "rock": rock,
		"box": Rect2i(lo, hi - lo + Vector2i.ONE) if hi.x >= 0 else Rect2i()}
	LapSpy_frame_land_file.lap("frame_land_file:241")
	return _keep(key, said)

## A kind plane as the land draws it: a point of the shell's rock (SHELL) is rock, which the land leaves to others. In place.
static func as_rock(kinds: PackedByteArray) -> void:
	LapSpy_frame_land_file.lap("frame_land_file:245")
	for k: int in range(kinds.size()):
		LapSpy_frame_land_file.lap("frame_land_file:246")
		if kinds[k] == SHELL:
			LapSpy_frame_land_file.lap("frame_land_file:247")
			kinds[k] = ROCK

func shell_plane(frame: StringName, storey: int) -> Dictionary:
	LapSpy_frame_land_file.lap("frame_land_file:250")
	var key: String = "shell|%s|%d" % [frame, storey]
	LapSpy_frame_land_file.lap("frame_land_file:251")
	var kept: Variant = _cached(key)
	LapSpy_frame_land_file.lap("frame_land_file:252")
	if kept is Dictionary:
		LapSpy_frame_land_file.lap("frame_land_file:253")
		return kept
	LapSpy_frame_land_file.lap("frame_land_file:254")
	var said: Dictionary = {}
	LapSpy_frame_land_file.lap("frame_land_file:255")
	var per: int = int(header.get("per", 8))
	LapSpy_frame_land_file.lap("frame_land_file:256")
	var only: Variant = (header.get("shells", {}) as Dictionary).get(str(frame)) if loaded else null
	LapSpy_frame_land_file.lap("frame_land_file:257")
	if only is Dictionary and ((only as Dictionary)["storeys"] as Dictionary).has(str(storey)):
		LapSpy_frame_land_file.lap("frame_land_file:258")
		var s: Dictionary = only
		LapSpy_frame_land_file.lap("frame_land_file:259")
		var count: int = int(s["count"])
		LapSpy_frame_land_file.lap("frame_land_file:260")
		var at: int = int((s["storeys"] as Dictionary)[str(storey)])
		LapSpy_frame_land_file.lap("frame_land_file:261")
		var bits: PackedByteArray = body.slice(at, at + (count + 7) / 8)
		LapSpy_frame_land_file.lap("frame_land_file:262")
		var plane := PackedByteArray()
		LapSpy_frame_land_file.lap("frame_land_file:263")
		plane.resize(count)
		LapSpy_frame_land_file.lap("frame_land_file:264")
		for k: int in range(count):
			LapSpy_frame_land_file.lap("frame_land_file:265")
			plane[k] = (bits[k >> 3] >> (7 - (k & 7))) & 1
		LapSpy_frame_land_file.lap("frame_land_file:266")
		said = {"west": float(s["west"]), "north": float(s["north"]), "per": per, "wide": int(s["wide"]) * per, "deep": int(s["deep"]) * per, "plane": plane}
	LapSpy_frame_land_file.lap("frame_land_file:267")
	return _keep(key, said)

func wet_at(frame: StringName, lattice: Vector2, body_id: int) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:270")
	var index: int = index_of(frame, lattice)
	LapSpy_frame_land_file.lap("frame_land_file:271")
	return index >= 0 and plane_at_index(frame, 1, index) != ROCK and plane_at_index(frame, 3, index) == body_id

func way_out_cells(frame: StringName) -> Array:
	LapSpy_frame_land_file.lap("frame_land_file:274")
	var found: Variant = (header.get("ways_out", {}) as Dictionary).get(str(frame)) if loaded else null
	LapSpy_frame_land_file.lap("frame_land_file:275")
	return found as Array if found is Array else []

## The index of the point at a lattice position (the frame's cells, a room's rectangle plus 0.5), -1 off the land.
func index_of(frame: StringName, lattice: Vector2) -> int:
	LapSpy_frame_land_file.lap("frame_land_file:279")
	var e: Dictionary = entry(frame)
	LapSpy_frame_land_file.lap("frame_land_file:280")
	if e.is_empty():
		LapSpy_frame_land_file.lap("frame_land_file:281")
		return -1
	LapSpy_frame_land_file.lap("frame_land_file:282")
	var per: int = int(header.get("per", 8))
	LapSpy_frame_land_file.lap("frame_land_file:283")
	var column: int = floori((lattice.x - float(e["west"])) * per)
	LapSpy_frame_land_file.lap("frame_land_file:284")
	var row: int = floori((float(e["north"]) + 1.0 - lattice.y) * per)
	LapSpy_frame_land_file.lap("frame_land_file:285")
	if column < 0 or row < 0 or column >= int(e["wide"]) * per or row >= int(e["deep"]) * per:
		LapSpy_frame_land_file.lap("frame_land_file:286")
		return -1
	LapSpy_frame_land_file.lap("frame_land_file:287")
	return row * int(e["wide"]) * per + column

func bed_at(frame: StringName, middle: Vector2) -> float:
	LapSpy_frame_land_file.lap("frame_land_file:290")
	var index := index_of(frame, middle + Vector2(0.5, 0.5))
	LapSpy_frame_land_file.lap("frame_land_file:291")
	return height_at_index(frame, index) if index >= 0 else NAN

func body_at(frame: StringName, middle: Vector2) -> Dictionary:
	LapSpy_frame_land_file.lap("frame_land_file:294")
	var index: int = index_of(frame, middle + Vector2(0.5, 0.5))
	LapSpy_frame_land_file.lap("frame_land_file:295")
	if index < 0:
		LapSpy_frame_land_file.lap("frame_land_file:296")
		return {}
	LapSpy_frame_land_file.lap("frame_land_file:297")
	var id: int = plane_at_index(frame, 3, index)
	LapSpy_frame_land_file.lap("frame_land_file:298")
	if id == 0:
		LapSpy_frame_land_file.lap("frame_land_file:299")
		return {}
	LapSpy_frame_land_file.lap("frame_land_file:300")
	for found: Variant in entry(frame).get("bodies", []):
		LapSpy_frame_land_file.lap("frame_land_file:301")
		if int((found as Dictionary).get("id", -1)) == id:
			LapSpy_frame_land_file.lap("frame_land_file:302")
			return found
	LapSpy_frame_land_file.lap("frame_land_file:303")
	return {}

## Whether the frame's land draws room `id`'s water: a room of a frame with a land whose middle lies in its OWN body, one that counts it among
## its rooms (the header's `rooms`). That body's sheet (FrameLand), at the room's level, is then the water's one surface, and the room's own
## is not drawn (RoomFloor.lay(): two sheets at one level flickered, 1731 and 1732 at the Grey Havens). A room of water whose middle lies
## in another room's body keeps its own floor and water (FIX.519): the land has one body a column, the lowest room's, and a flooded room
## under a pool (Ost-in-Edhil's 13377, Dunland's 60183) or a river over a lower one (Lorien's 21972) had neither a floor nor its water.
static func sheet_room(layout: MapLayout, id: String) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:311")
	var frame: StringName = layout.frame_of(id)
	LapSpy_frame_land_file.lap("frame_land_file:312")
	var file: FrameLandFile = of(layout.catalogue())
	LapSpy_frame_land_file.lap("frame_land_file:313")
	return file.has_frame(frame) and file.sheet_of(frame, id, layout.rect_of(id))

static func land_under_deck(layout: MapLayout, id: String) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:316")
	var frame: StringName = layout.frame_of(id)
	LapSpy_frame_land_file.lap("frame_land_file:317")
	if frame == MapLayout.WORLD:
		LapSpy_frame_land_file.lap("frame_land_file:318")
		return layout.ground != null and layout.ground.land_under_deck(id)
	LapSpy_frame_land_file.lap("frame_land_file:319")
	var file: FrameLandFile = of(layout.catalogue())
	LapSpy_frame_land_file.lap("frame_land_file:320")
	return file.has_frame(frame) and (file.water_under(frame, layout.rect_of(id)) or file.dike_under(frame, id))

func dike_under(frame: StringName, id: String) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:323")
	return id in TypedRead.arr(entry(frame), "spans")

func water_under(frame: StringName, rect: Rect2) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:326")
	return not body_at(frame, rect.get_center()).is_empty()

## Whether room `id` of `frame` with layout rectangle `rect` stands in its own body (sheet_room()).
func sheet_of(frame: StringName, id: String, rect: Rect2) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:330")
	return (body_at(frame, rect.position + rect.size * 0.5).get("rooms", []) as Array).has(id)

## Whether room `id` of a frame with a land lies in a body of the sea: the bake's body decides, never the words (RoomFloor.sea_look()).
static func sea_room(layout: MapLayout, id: String) -> bool:
	LapSpy_frame_land_file.lap("frame_land_file:334")
	var rect: Rect2 = layout.rect_of(id)
	LapSpy_frame_land_file.lap("frame_land_file:335")
	return str(of(layout.catalogue()).body_at(layout.frame_of(id), rect.position + rect.size * 0.5).get("kind", "")) == "sea"

static func zstd_size(frame: PackedByteArray) -> int:
	LapSpy_frame_land_file.lap("frame_land_file:338")
	if frame.size() < 6 or frame.decode_u32(0) != 0xFD2FB528:
		LapSpy_frame_land_file.lap("frame_land_file:339")
		return 0
	LapSpy_frame_land_file.lap("frame_land_file:340")
	var descriptor: int = frame[4]
	LapSpy_frame_land_file.lap("frame_land_file:341")
	var flag: int = descriptor >> 6
	LapSpy_frame_land_file.lap("frame_land_file:342")
	var single: bool = ((descriptor >> 5) & 1) == 1
	LapSpy_frame_land_file.lap("frame_land_file:343")
	var at: int = 5 + (0 if single else 1) + [0, 1, 2, 4][descriptor & 3]
	LapSpy_frame_land_file.lap("frame_land_file:344")
	match flag:
		0: return int(frame[at]) if single else 0
		1: return frame.decode_u16(at) + 256
		2: return frame.decode_u32(at)
	LapSpy_frame_land_file.lap("frame_land_file:348")
	return int(frame.decode_u64(at))
