class_name WayRecords
extends RefCounted
const LapSpy_way_records = preload("res://tools/lap_spy.gd")


const NAME: String = BakeFolder.WAYS
const SCHEMA: int = 1

const PLAIN: Array[String] = ["at", "facing", "size", "way", "placed_by"]

const LAID_MAP: StringName = &"way_records_map"
const LAID_METAS: Array[StringName] = [LAID_MAP]
const HELD: StringName = &"way_records"
const OURS: StringName = &"way_records_ours"

static func mark_laid(catalogue: Object) -> void:
	LapSpy_way_records.lap("way_records:16")
	for meta: StringName in LAID_METAS:
		LapSpy_way_records.lap("way_records:17")
		catalogue.set_meta(meta, true)

static func ours(catalogue: Object) -> bool:
	LapSpy_way_records.lap("way_records:20")
	if catalogue.has_meta(OURS):
		LapSpy_way_records.lap("way_records:21")
		return bool(catalogue.get_meta(OURS))
	LapSpy_way_records.lap("way_records:22")
	var file: WayRecords = of(catalogue)
	LapSpy_way_records.lap("way_records:23")
	var held: int = 0
	LapSpy_way_records.lap("way_records:24")
	var same: int = 0
	LapSpy_way_records.lap("way_records:25")
	var rooms: RoomTable = (catalogue as MapCatalogue).room_table
	LapSpy_way_records.lap("way_records:26")
	for id: Variant in file.rooms:
		LapSpy_way_records.lap("way_records:27")
		if not rooms.has(str(id)):
			LapSpy_way_records.lap("way_records:28")
			continue
		LapSpy_way_records.lap("way_records:29")
		held += 1
		LapSpy_way_records.lap("way_records:30")
		var own: Dictionary = file.rooms[id]
		LapSpy_way_records.lap("way_records:31")
		if not own.is_empty() and str((own.values()[0] as Dictionary).get("room_name", "")) == rooms.name_of(str(id)):
			LapSpy_way_records.lap("way_records:32")
			same += 1
	LapSpy_way_records.lap("way_records:33")
	var result: bool = held > 0 and same * 2 > held
	LapSpy_way_records.lap("way_records:34")
	catalogue.set_meta(OURS, result)
	LapSpy_way_records.lap("way_records:35")
	return result

static func ends(catalogue: MapCatalogue, id: String, asked: Array[String] = []) -> Dictionary:
	LapSpy_way_records.lap("way_records:38")
	var file: WayRecords = of(catalogue)
	LapSpy_way_records.lap("way_records:39")
	var own: Dictionary = file.rooms.get(id, {})
	LapSpy_way_records.lap("way_records:40")
	if own.is_empty():
		LapSpy_way_records.lap("way_records:41")
		return {}
	LapSpy_way_records.lap("way_records:42")
	if not catalogue.room_table.has(id):
		LapSpy_way_records.lap("way_records:43")
		return {}
	LapSpy_way_records.lap("way_records:44")
	var named: String = str(((own.values()[0]) as Dictionary).get("room_name", ""))
	LapSpy_way_records.lap("way_records:45")
	if named != catalogue.room_table.name_of(id):
		LapSpy_way_records.lap("way_records:46")
		return {}
	LapSpy_way_records.lap("way_records:47")
	var exits: Dictionary = catalogue.exits_of(id)
	LapSpy_way_records.lap("way_records:48")
	var result: Dictionary = {}
	LapSpy_way_records.lap("way_records:49")
	for direction: String in ["down", "up"]:
		LapSpy_way_records.lap("way_records:50")
		if not own.has(direction):
			LapSpy_way_records.lap("way_records:51")
			continue
		LapSpy_way_records.lap("way_records:52")
		if ExitRule.exit_of(exits.get(direction, {})) or direction in asked:
			LapSpy_way_records.lap("way_records:53")
			result[direction] = file.anchor_of(id, direction)
	LapSpy_way_records.lap("way_records:54")
	return result

static func of(catalogue: Object) -> WayRecords:
	LapSpy_way_records.lap("way_records:57")
	if catalogue == null:
		LapSpy_way_records.lap("way_records:58")
		return WayRecords.new()
	LapSpy_way_records.lap("way_records:59")
	if not catalogue.has_meta(HELD):
		LapSpy_way_records.lap("way_records:60")
		catalogue.set_meta(HELD, read(MapBake.in_map(catalogue, NAME)))
	LapSpy_way_records.lap("way_records:61")
	return catalogue.get_meta(HELD) as WayRecords

static func sides(catalogue: Object) -> Dictionary:
	LapSpy_way_records.lap("way_records:64")
	return of(catalogue).side_rows

static func sides_of(catalogue: Object, id: String) -> Array:
	LapSpy_way_records.lap("way_records:67")
	return of(catalogue).faces_of(id)

static func side_row(catalogue: Object, id: String, direction: String) -> Dictionary:
	LapSpy_way_records.lap("way_records:70")
	var rows: Dictionary = sides(catalogue)
	LapSpy_way_records.lap("way_records:71")
	for pair: Variant in sides_of(catalogue, id):
		LapSpy_way_records.lap("way_records:72")
		var row: Dictionary = TypedRead.dict_of(rows.get(str((pair as Array)[0]), {}))
		LapSpy_way_records.lap("way_records:73")
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
		LapSpy_way_records.lap("way_records:74")
		if str(face.get("dir", "")) == direction or exit_of(face) == direction:
			LapSpy_way_records.lap("way_records:75")
			return row
	LapSpy_way_records.lap("way_records:76")
	return {}

static func exit_of(face: Dictionary) -> String:
	LapSpy_way_records.lap("way_records:79")
	return TypedRead.text(face, "stands", TypedRead.text(face, "dir"))

static func stood(catalogue: Object, id: String, direction: String) -> bool:
	LapSpy_way_records.lap("way_records:82")
	return TypedRead.dict(side_row(catalogue, id, direction), "faces").values().any(func(face: Variant) -> bool:
		var held := TypedRead.dict_of(face)
		return held.get("room") == id and held.get("stands") == direction)

static func framed(catalogue: Object, kind: String) -> Array:
	LapSpy_way_records.lap("way_records:87")
	return of(catalogue).rows_framed(kind)

static func side_concealed(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_way_records.lap("way_records:90")
	return catalogue != null and catalogue.discovering() and catalogue.side_concealed(side_row(catalogue, id, direction))

static func unseen(face: Dictionary) -> bool:
	LapSpy_way_records.lap("way_records:93")
	return TypedRead.flag(face, "unseen")

static func conceals(face: Dictionary) -> bool:
	LapSpy_way_records.lap("way_records:96")
	return TypedRead.flag(face, "secret") and TypedRead.flag(face, "covered")

static func shuts(row: Dictionary) -> bool:
	LapSpy_way_records.lap("way_records:99")
	return "closed" in TypedRead.arr(row, "states")

static func hangs_own_gate(row: Dictionary, f: String) -> bool:
	LapSpy_way_records.lap("way_records:102")
	return TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "leaf"), "hung"), "stands").has(f)

static func side_hangs_own_gate(catalogue: Object, id: String, direction: String) -> bool:
	LapSpy_way_records.lap("way_records:105")
	var row: Dictionary = side_row(catalogue, id, direction)
	LapSpy_way_records.lap("way_records:106")
	var faces: Dictionary = TypedRead.dict(row, "faces")
	LapSpy_way_records.lap("way_records:107")
	for f: String in faces:
		LapSpy_way_records.lap("way_records:108")
		var face: Dictionary = TypedRead.dict(faces, f)
		LapSpy_way_records.lap("way_records:109")
		if face.get("room") == id and face.get("dir") == direction:
			LapSpy_way_records.lap("way_records:110")
			return hangs_own_gate(row, f)
	LapSpy_way_records.lap("way_records:111")
	return false

static func forget(catalogue: Object) -> void:
	LapSpy_way_records.lap("way_records:114")
	if catalogue != null and catalogue.has_meta(HELD):
		LapSpy_way_records.lap("way_records:115")
		catalogue.remove_meta(HELD)

static func read(named: String) -> WayRecords:
	LapSpy_way_records.lap("way_records:118")
	var file := WayRecords.new()
	LapSpy_way_records.lap("way_records:119")
	file.path = named
	LapSpy_way_records.lap("way_records:120")
	if not WorldPack.exists(named):
		LapSpy_way_records.lap("way_records:121")
		push_error("WayRecords: no way records at %s: run the bake (a made-up map: BakedFixture.ways())" % named)
		LapSpy_way_records.lap("way_records:122")
		return file
	LapSpy_way_records.lap("way_records:123")
	var doc: Variant = WorldPack.read(named)
	LapSpy_way_records.lap("way_records:124")
	if not doc is Dictionary or int((doc as Dictionary).get("schema", 0)) != SCHEMA:
		LapSpy_way_records.lap("way_records:125")
		push_error("WayRecords: %s is not a way records file of schema %d" % [named, SCHEMA])
		LapSpy_way_records.lap("way_records:126")
		return file
	LapSpy_way_records.lap("way_records:127")
	file.rooms = (doc as Dictionary).get("ends", {})
	LapSpy_way_records.lap("way_records:128")
	var sides: Variant = (doc as Dictionary).get("sides", {})
	LapSpy_way_records.lap("way_records:129")
	file.side_rows = (sides as Dictionary).get("rows", {}) if sides is Dictionary else {}
	LapSpy_way_records.lap("way_records:130")
	file.found = true
	LapSpy_way_records.lap("way_records:131")
	return file

static func held(catalogue: MapCatalogue) -> bool:
	LapSpy_way_records.lap("way_records:134")
	return catalogue != null and (catalogue.has_meta(HELD) or present(MapBake.of_map(catalogue)))

static func present(bake: String) -> bool:
	LapSpy_way_records.lap("way_records:137")
	return WorldPack.exists(bake.path_join(NAME))

var path: String = ""
var found: bool = false
var rooms: Dictionary = {}
var side_rows: Dictionary = {}
var _anchors: Dictionary = {}
var _faces: Dictionary = {}
var _faces_built: bool = false
var _framed: Dictionary = {}
var _lock := Mutex.new()

func faces_of(id: String) -> Array:
	LapSpy_way_records.lap("way_records:150")
	_lock.lock()
	LapSpy_way_records.lap("way_records:151")
	if not _faces_built:
		LapSpy_way_records.lap("way_records:152")
		for key: String in side_rows:
			LapSpy_way_records.lap("way_records:153")
			var faces: Variant = (side_rows[key] as Dictionary).get("faces", {})
			LapSpy_way_records.lap("way_records:154")
			if not faces is Dictionary:
				LapSpy_way_records.lap("way_records:155")
				continue
			LapSpy_way_records.lap("way_records:156")
			for f: String in faces:
				LapSpy_way_records.lap("way_records:157")
				var room: String = str((faces[f] as Dictionary).get("room", ""))
				LapSpy_way_records.lap("way_records:158")
				if not _faces.has(room):
					LapSpy_way_records.lap("way_records:159")
					_faces[room] = []
				LapSpy_way_records.lap("way_records:160")
				(_faces[room] as Array).append([key, f])
		LapSpy_way_records.lap("way_records:161")
		_faces_built = true
	LapSpy_way_records.lap("way_records:162")
	var out: Array = _faces.get(id, [])
	LapSpy_way_records.lap("way_records:163")
	_lock.unlock()
	LapSpy_way_records.lap("way_records:164")
	return out

func rows_framed(kind: String) -> Array:
	LapSpy_way_records.lap("way_records:167")
	_lock.lock()
	LapSpy_way_records.lap("way_records:168")
	if not _framed.has(kind):
		LapSpy_way_records.lap("way_records:169")
		var found_rows: Array = []
		LapSpy_way_records.lap("way_records:170")
		for key: String in side_rows:
			LapSpy_way_records.lap("way_records:171")
			var row: Dictionary = TypedRead.dict(side_rows, key)
			LapSpy_way_records.lap("way_records:172")
			if TypedRead.text(TypedRead.dict(row, "frame"), "kind") == kind:
				LapSpy_way_records.lap("way_records:173")
				found_rows.append(row)
		LapSpy_way_records.lap("way_records:174")
		_framed[kind] = found_rows
	LapSpy_way_records.lap("way_records:175")
	var out: Array = _framed[kind]
	LapSpy_way_records.lap("way_records:176")
	_lock.unlock()
	LapSpy_way_records.lap("way_records:177")
	return out

func anchor_of(id: String, direction: String) -> Dictionary:
	LapSpy_way_records.lap("way_records:180")
	var key: String = id + ":" + direction
	LapSpy_way_records.lap("way_records:181")
	_lock.lock()
	LapSpy_way_records.lap("way_records:182")
	var kept: Variant = _anchors.get(key)
	LapSpy_way_records.lap("way_records:183")
	_lock.unlock()
	LapSpy_way_records.lap("way_records:184")
	if kept is Dictionary:
		LapSpy_way_records.lap("way_records:185")
		return kept
	LapSpy_way_records.lap("way_records:186")
	var record: Variant = (rooms.get(id, {}) as Dictionary).get(direction)
	LapSpy_way_records.lap("way_records:187")
	if not record is Dictionary:
		LapSpy_way_records.lap("way_records:188")
		return {}
	LapSpy_way_records.lap("way_records:189")
	var anchor: Dictionary = decode(record, direction)
	LapSpy_way_records.lap("way_records:190")
	_lock.lock()
	LapSpy_way_records.lap("way_records:191")
	_anchors[key] = anchor
	LapSpy_way_records.lap("way_records:192")
	_lock.unlock()
	LapSpy_way_records.lap("way_records:193")
	return anchor

static func decode(record: Dictionary, direction: String) -> Dictionary:
	LapSpy_way_records.lap("way_records:196")
	var native: Variant = JSON.to_native(record.get("place", {}))
	LapSpy_way_records.lap("way_records:197")
	var place: Dictionary = (native as Dictionary).duplicate() if native is Dictionary else {}
	LapSpy_way_records.lap("way_records:198")
	for field: String in PLAIN:
		LapSpy_way_records.lap("way_records:199")
		if record.has(field):
			LapSpy_way_records.lap("way_records:200")
			place[field] = record[field]
	LapSpy_way_records.lap("way_records:201")
	var at: Array = place.get("at", [])
	LapSpy_way_records.lap("way_records:202")
	var floats: Array = []
	LapSpy_way_records.lap("way_records:203")
	for value: Variant in at:
		LapSpy_way_records.lap("way_records:204")
		floats.append(float(value))
	LapSpy_way_records.lap("way_records:205")
	place["at"] = floats
	LapSpy_way_records.lap("way_records:206")
	if place.has("size"):
		LapSpy_way_records.lap("way_records:207")
		place["size"] = [float(place["size"][0]), float(place["size"][1])]
	LapSpy_way_records.lap("way_records:208")
	place["facing"] = float(place.get("facing", 0.0))
	LapSpy_way_records.lap("way_records:209")
	if bool(record.get("shell_cut", false)):
		LapSpy_way_records.lap("way_records:210")
		place["shell_cut"] = true
	LapSpy_way_records.lap("way_records:211")
	for field: String in [WayShape.FLOOR_RISE, WayShape.REACH]:
		LapSpy_way_records.lap("way_records:212")
		if record.has(field):
			LapSpy_way_records.lap("way_records:213")
			place[field] = float(record[field])
	LapSpy_way_records.lap("way_records:214")
	if record.has(WayShape.FOOT_BY):
		LapSpy_way_records.lap("way_records:215")
		place[WayShape.FOOT_BY] = str(record[WayShape.FOOT_BY])
	LapSpy_way_records.lap("way_records:216")
	for pair: Array in [["arrow_off", WayShape.MOUTH_AT], [ARRIVE_OFF, WayShape.ARRIVE_AT]]:
		LapSpy_way_records.lap("way_records:217")
		var off: Variant = record.get(pair[0])
		LapSpy_way_records.lap("way_records:218")
		if off is Array and (off as Array).size() == 2 and place.has("way"):
			LapSpy_way_records.lap("way_records:219")
			var local: Vector3 = Basis(Vector3.UP, WayShape.exit_turn(direction, place)).inverse() * Vector3(float(off[0]), 0.0, -float(off[1]))
			LapSpy_way_records.lap("way_records:220")
			place[pair[1]] = [local.x, local.z]
	LapSpy_way_records.lap("way_records:221")
	if not place.has(WayShape.MOUTH_AT) and place.has("ground_route"):
		LapSpy_way_records.lap("way_records:222")
		off_the_route(place, direction)
	LapSpy_way_records.lap("way_records:223")
	return place

static func off_the_route(place: Dictionary, direction: String) -> void:
	LapSpy_way_records.lap("way_records:226")
	var route: PackedVector3Array = place["ground_route"]
	LapSpy_way_records.lap("way_records:227")
	if route.size() < 2:
		LapSpy_way_records.lap("way_records:228")
		return
	LapSpy_way_records.lap("way_records:229")
	var here: Vector3 = WayShape.point(place)
	LapSpy_way_records.lap("way_records:230")
	var spot := Vector2(here.x, here.z)
	LapSpy_way_records.lap("way_records:231")
	var from_last: bool = spot.distance_to(Vector2(route[-1].x, route[-1].z)) < spot.distance_to(Vector2(route[0].x, route[0].z))
	LapSpy_way_records.lap("way_records:232")
	var end: Vector3 = route[-1 if from_last else 0]
	LapSpy_way_records.lap("way_records:233")
	for i: int in range(1, route.size()):
		LapSpy_way_records.lap("way_records:234")
		var next: Vector3 = route[-1 - i if from_last else i]
		LapSpy_way_records.lap("way_records:235")
		var away := Vector3(end.x - next.x, 0.0, end.z - next.z)
		LapSpy_way_records.lap("way_records:236")
		if away.length() > 0.01:
			LapSpy_way_records.lap("way_records:237")
			away = WayShape.back_of(place).inverse() * away
			LapSpy_way_records.lap("way_records:238")
			var mouth: Vector3 = away.normalized() * WayShape.mouth(place).length()
			LapSpy_way_records.lap("way_records:239")
			var local: Vector3 = Basis(Vector3.UP, WayShape.exit_turn(direction, place)).inverse() * mouth
			LapSpy_way_records.lap("way_records:240")
			place[WayShape.MOUTH_AT] = [local.x, local.z]
			LapSpy_way_records.lap("way_records:241")
			place[MOUTH_OF_ROUTE] = true
			LapSpy_way_records.lap("way_records:242")
			return

const MOUTH_OF_ROUTE: String = "mouth_of_route"
const ARRIVE_OFF: String = "arrive_off"
const ARRIVE_STEP: float = 3.5
const ARRIVE_MOST: float = 4.0
const ARRIVE_CLEAR: float = 0.5
const ARRIVE_RING: float = 0.5
const DECK_MOUTH_IN: float = 0.8
const DECK_ARRIVE_IN: float = 1.5

static func kept_of(ends: Dictionary) -> Array[Rect2]:
	LapSpy_way_records.lap("way_records:254")
	var kept: Array[Rect2] = []
	LapSpy_way_records.lap("way_records:255")
	for direction: String in ends:
		LapSpy_way_records.lap("way_records:256")
		var place: Dictionary = ends[direction]
		LapSpy_way_records.lap("way_records:257")
		if WayShape.drawn_room_end(place):
			LapSpy_way_records.lap("way_records:258")
			kept.append(WayShape.stairwell_rect(direction, place).grow(ARRIVE_CLEAR))
		LapSpy_way_records.lap("way_records:259")
		if direction == "down" and WayShape.has_down_opening(place):
			LapSpy_way_records.lap("way_records:260")
			kept.append(RoomSpots.hole_rect(place).grow(ARRIVE_CLEAR))
	LapSpy_way_records.lap("way_records:261")
	return kept

static func arrive_spot(direction: String, place: Dictionary, kept: Array[Rect2]) -> Vector2:
	LapSpy_way_records.lap("way_records:264")
	var here: Vector3 = WayShape.point(place)
	LapSpy_way_records.lap("way_records:265")
	var mouth: Vector3 = WayShape.in_room(direction, place, WayShape.mouth(place))
	LapSpy_way_records.lap("way_records:266")
	var from := Vector2(mouth.x, mouth.z)
	LapSpy_way_records.lap("way_records:267")
	var inward: Vector2 = -from
	LapSpy_way_records.lap("way_records:268")
	if inward.length() < 0.01:
		LapSpy_way_records.lap("way_records:269")
		inward = from - Vector2(here.x, here.z)
	LapSpy_way_records.lap("way_records:270")
	var wanted: Vector2 = from + inward.normalized() * minf(ARRIVE_STEP, inward.length()) if inward.length() >= 0.01 else from
	LapSpy_way_records.lap("way_records:271")
	var reach: float = Grid.SIZE * 0.5 - ARRIVE_CLEAR
	LapSpy_way_records.lap("way_records:272")
	for ring: int in range(0, int(ARRIVE_MOST * 2.0 / ARRIVE_RING) + 1):
		LapSpy_way_records.lap("way_records:273")
		var best: Vector2 = Vector2.INF
		LapSpy_way_records.lap("way_records:274")
		for bearing: int in range(16 if ring > 0 else 1):
			LapSpy_way_records.lap("way_records:275")
			var at: Vector2 = wanted + Vector2.from_angle(TAU * bearing / 16.0) * ring * ARRIVE_RING
			LapSpy_way_records.lap("way_records:276")
			if maxf(absf(at.x), absf(at.y)) > reach or at.distance_to(from) > ARRIVE_MOST:
				LapSpy_way_records.lap("way_records:277")
				continue
			LapSpy_way_records.lap("way_records:278")
			if kept.any(func(box: Rect2) -> bool: return box.has_point(at)):
				LapSpy_way_records.lap("way_records:279")
				continue
			LapSpy_way_records.lap("way_records:280")
			if not best.is_finite() or at.distance_to(from) < best.distance_to(from):
				LapSpy_way_records.lap("way_records:281")
				best = at
		LapSpy_way_records.lap("way_records:282")
		if best.is_finite():
			LapSpy_way_records.lap("way_records:283")
			return best
	LapSpy_way_records.lap("way_records:284")
	return Vector2.INF

static func encode(direction: String, place: Dictionary, kept: Array[Rect2] = []) -> Dictionary:
	LapSpy_way_records.lap("way_records:287")
	var at: Array = place.get("at", [0.0, 0.0])
	LapSpy_way_records.lap("way_records:288")
	var row: Dictionary = {"place": JSON.from_native(place)}
	LapSpy_way_records.lap("way_records:289")
	var plain_at: Array = [snappedf(float(at[0]), 0.01), snappedf(float(at[1]), 0.01)]
	LapSpy_way_records.lap("way_records:290")
	if at.size() > 2:
		LapSpy_way_records.lap("way_records:291")
		plain_at.append(snappedf(float(at[2]), 0.01))
	LapSpy_way_records.lap("way_records:292")
	row["at"] = plain_at
	LapSpy_way_records.lap("way_records:293")
	row["facing"] = snappedf(fposmod(float(place.get("facing", WayShape.exit_place(direction)["facing"])), 360.0), 0.01)
	LapSpy_way_records.lap("way_records:294")
	var size: Vector2 = WayShape.size_of(place)
	LapSpy_way_records.lap("way_records:295")
	row["size"] = [snappedf(size.x, 0.01), snappedf(size.y, 0.01)]
	LapSpy_way_records.lap("way_records:296")
	row["way"] = str(place.get("way", ""))
	LapSpy_way_records.lap("way_records:297")
	row["placed_by"] = str(place.get("placed_by", ""))
	LapSpy_way_records.lap("way_records:298")
	for flag: String in ["fit_plate", "shell_linked", "shell_rule", "spiral"]:
		LapSpy_way_records.lap("way_records:299")
		if bool(place.get(flag, false)):
			LapSpy_way_records.lap("way_records:300")
			row[flag] = true
	LapSpy_way_records.lap("way_records:301")
	if place.has("plate_fit"):
		LapSpy_way_records.lap("way_records:302")
		row["plate_fit"] = str(place["plate_fit"])
	LapSpy_way_records.lap("way_records:303")
	if place.has("small_kind"):
		LapSpy_way_records.lap("way_records:304")
		row["small_kind"] = str(place["small_kind"])
	LapSpy_way_records.lap("way_records:305")
	row["branch"] = str(place.get("branch", place.get("placed_by", "")))
	LapSpy_way_records.lap("way_records:306")
	if place.has("passage"):
		LapSpy_way_records.lap("way_records:307")
		row["passage"] = place["passage"]
	LapSpy_way_records.lap("way_records:308")
	if bool(place.get("landing", false)):
		LapSpy_way_records.lap("way_records:309")
		row["landing"] = true
	LapSpy_way_records.lap("way_records:310")
	if place.has("support") and not (place["support"] as Dictionary).is_empty():
		LapSpy_way_records.lap("way_records:311")
		row["support"] = place["support"]
	LapSpy_way_records.lap("way_records:312")
	if place.has("climbed"):
		LapSpy_way_records.lap("way_records:313")
		row["climbed"] = str(place["climbed"])
	LapSpy_way_records.lap("way_records:314")
	if place.has("column"):
		LapSpy_way_records.lap("way_records:315")
		row["column"] = str(place["column"])
	LapSpy_way_records.lap("way_records:316")
	row["ground"] = place.has("ground_way")
	LapSpy_way_records.lap("way_records:317")
	row["arrow"] = WayShape.arrow_only(place)
	LapSpy_way_records.lap("way_records:318")
	row["hand"] = bool(place.get("by_hand", false))
	LapSpy_way_records.lap("way_records:319")
	if WayShape.drawn_room_end(place):
		LapSpy_way_records.lap("way_records:320")
		var here := Vector2(float(at[0]), float(at[1]))
		LapSpy_way_records.lap("way_records:321")
		var footprint: Rect2 = WayShape.stairwell_rect(direction, place)
		LapSpy_way_records.lap("way_records:322")
		row["footprint_off"] = offsets(footprint, here)
		LapSpy_way_records.lap("way_records:323")
		row["opening_off"] = offsets((RoomSpots.hole_rect(place) if direction == "down" else footprint).grow(WayShape.opening_margin()), here)
		LapSpy_way_records.lap("way_records:324")
		var mouth: Vector3 = WayShape.in_room(direction, place, WayShape.mouth(place))
		LapSpy_way_records.lap("way_records:325")
		row["arrow_off"] = [snappedf(mouth.x - here.x, 0.01), snappedf(-mouth.z - here.y, 0.01)]
		LapSpy_way_records.lap("way_records:326")
		var arrive: Vector2 = arrive_spot(direction, place, kept if not kept.is_empty() else kept_of({direction: place}))
		LapSpy_way_records.lap("way_records:327")
		if arrive.is_finite():
			LapSpy_way_records.lap("way_records:328")
			row[ARRIVE_OFF] = [snappedf(arrive.x - here.x, 0.01), snappedf(-arrive.y - here.y, 0.01)]
	elif direction == "down" and bool(place.get("beside_deck", false)):
		LapSpy_way_records.lap("way_records:330")
		var support: Dictionary = place.get("support", {})
		LapSpy_way_records.lap("way_records:331")
		var normal: Array = support.get("normal", [])
		LapSpy_way_records.lap("way_records:332")
		if str(support.get("kind", "")) == "deck" and normal.size() == 2 and (float(normal[0]) != 0.0 or float(normal[1]) != 0.0):
			LapSpy_way_records.lap("way_records:333")
			var nx: float = float(normal[0])
			LapSpy_way_records.lap("way_records:334")
			var ny: float = float(normal[1])
			LapSpy_way_records.lap("way_records:335")
			row["arrow_off"] = [snappedf(-nx * DECK_MOUTH_IN, 0.01), snappedf(-ny * DECK_MOUTH_IN, 0.01)]
			LapSpy_way_records.lap("way_records:336")
			row[ARRIVE_OFF] = [snappedf(-nx * DECK_ARRIVE_IN, 0.01), snappedf(-ny * DECK_ARRIVE_IN, 0.01)]
	elif direction == "down" and WayShape.has_down_opening(place):
		LapSpy_way_records.lap("way_records:338")
		var here := Vector2(float(at[0]), float(at[1]))
		LapSpy_way_records.lap("way_records:339")
		row["opening_off"] = offsets(RoomSpots.hole_rect(place).grow(WayShape.opening_margin()), here)
		LapSpy_way_records.lap("way_records:340")
		var mouth: Vector3 = WayShape.in_room(direction, place, WayShape.mouth(place))
		LapSpy_way_records.lap("way_records:341")
		row["arrow_off"] = [snappedf(mouth.x - here.x, 0.01), snappedf(-mouth.z - here.y, 0.01)]
	LapSpy_way_records.lap("way_records:342")
	return row

static func stand_box(record: Dictionary, direction: String, dims: Vector2, scale: float) -> Rect2:
	LapSpy_way_records.lap("way_records:345")
	var off: Array = record.get("opening_off" if direction == "down" else "footprint_off", [])
	LapSpy_way_records.lap("way_records:346")
	if off.size() < 4:
		LapSpy_way_records.lap("way_records:347")
		return Rect2()
	LapSpy_way_records.lap("way_records:348")
	var at: Array = record["at"]
	LapSpy_way_records.lap("way_records:349")
	var spot := Vector2(float(at[0]) * dims.x, float(at[1]) * dims.y)
	LapSpy_way_records.lap("way_records:350")
	return Rect2(spot + Vector2(float(off[0]), float(off[1])) * scale, Vector2(float(off[2]) - float(off[0]), float(off[3]) - float(off[1])) * scale)

static func offsets(rect: Rect2, here: Vector2) -> Array:
	LapSpy_way_records.lap("way_records:353")
	return [snappedf(rect.position.x - here.x, 0.01), snappedf(-rect.end.y - here.y, 0.01), snappedf(rect.end.x - here.x, 0.01),
		snappedf(-rect.position.y - here.y, 0.01)]
