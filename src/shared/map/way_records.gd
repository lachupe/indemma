class_name WayRecords
extends RefCounted


const NAME: String = BakeFolder.WAYS
const SCHEMA: int = 1

const PLAIN: Array[String] = ["at", "facing", "size", "way", "placed_by"]

const LAID_MAP: StringName = &"way_records_map"
const LAID_METAS: Array[StringName] = [LAID_MAP]
const HELD: StringName = &"way_records"
const OURS: StringName = &"way_records_ours"

static func mark_laid(catalogue: Object) -> void:
	for meta: StringName in LAID_METAS:
		catalogue.set_meta(meta, true)

static func ours(catalogue: Object) -> bool:
	if catalogue.has_meta(OURS):
		return bool(catalogue.get_meta(OURS))
	var file: WayRecords = of(catalogue)
	var held: int = 0
	var same: int = 0
	var rooms: RoomTable = (catalogue as MapCatalogue).room_table
	for id: Variant in file.rooms:
		if not rooms.has(str(id)):
			continue
		held += 1
		var own: Dictionary = file.rooms[id]
		if not own.is_empty() and str((own.values()[0] as Dictionary).get("room_name", "")) == rooms.name_of(str(id)):
			same += 1
	var result: bool = held > 0 and same * 2 > held
	catalogue.set_meta(OURS, result)
	return result

static func ends(catalogue: MapCatalogue, id: String, asked: Array[String] = []) -> Dictionary:
	var file: WayRecords = of(catalogue)
	var own: Dictionary = file.rooms.get(id, {})
	if own.is_empty():
		return {}
	if not catalogue.room_table.has(id):
		return {}
	var named: String = str(((own.values()[0]) as Dictionary).get("room_name", ""))
	if named != catalogue.room_table.name_of(id):
		return {}
	var exits: Dictionary = catalogue.exits_of(id)
	var result: Dictionary = {}
	for direction: String in ["down", "up"]:
		if not own.has(direction):
			continue
		if ExitRule.exit_of(exits.get(direction, {})) or direction in asked:
			result[direction] = file.anchor_of(id, direction)
	return result

static func of(catalogue: Object) -> WayRecords:
	if catalogue == null:
		return WayRecords.new()
	if not catalogue.has_meta(HELD):
		catalogue.set_meta(HELD, read(MapBake.in_map(catalogue, NAME)))
	return catalogue.get_meta(HELD) as WayRecords

static func sides(catalogue: Object) -> Dictionary:
	return of(catalogue).side_rows

static func sides_of(catalogue: Object, id: String) -> Array:
	return of(catalogue).faces_of(id)

static func side_row(catalogue: Object, id: String, direction: String) -> Dictionary:
	var rows: Dictionary = sides(catalogue)
	for pair: Variant in sides_of(catalogue, id):
		var row: Dictionary = TypedRead.dict_of(rows.get(str((pair as Array)[0]), {}))
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
		if str(face.get("dir", "")) == direction or exit_of(face) == direction:
			return row
	return {}

static func exit_of(face: Dictionary) -> String:
	return TypedRead.text(face, "stands", TypedRead.text(face, "dir"))

static func stood(catalogue: Object, id: String, direction: String) -> bool:
	return TypedRead.dict(side_row(catalogue, id, direction), "faces").values().any(func(face: Variant) -> bool:
		var held := TypedRead.dict_of(face)
		return held.get("room") == id and held.get("stands") == direction)

static func framed(catalogue: Object, kind: String) -> Array:
	return of(catalogue).rows_framed(kind)

static func side_concealed(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return catalogue != null and catalogue.discovering() and catalogue.side_concealed(side_row(catalogue, id, direction))

static func conceals(face: Dictionary) -> bool:
	return TypedRead.flag(face, "secret") and TypedRead.flag(face, "covered")

static func shuts(row: Dictionary) -> bool:
	return "closed" in TypedRead.arr(row, "states")

static func hangs_own_gate(row: Dictionary, f: String) -> bool:
	return TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "leaf"), "hung"), "stands").has(f)

static func side_hangs_own_gate(catalogue: Object, id: String, direction: String) -> bool:
	var row: Dictionary = side_row(catalogue, id, direction)
	var faces: Dictionary = TypedRead.dict(row, "faces")
	for f: String in faces:
		var face: Dictionary = TypedRead.dict(faces, f)
		if face.get("room") == id and face.get("dir") == direction:
			return hangs_own_gate(row, f)
	return false

static func forget(catalogue: Object) -> void:
	if catalogue != null and catalogue.has_meta(HELD):
		catalogue.remove_meta(HELD)

static func read(named: String) -> WayRecords:
	var file := WayRecords.new()
	file.path = named
	if not WorldPack.exists(named):
		push_error("WayRecords: no way records at %s: run the bake (a made-up map: BakedFixture.ways())" % named)
		return file
	var doc: Variant = WorldPack.read(named)
	if not doc is Dictionary or int((doc as Dictionary).get("schema", 0)) != SCHEMA:
		push_error("WayRecords: %s is not a way records file of schema %d" % [named, SCHEMA])
		return file
	file.rooms = (doc as Dictionary).get("ends", {})
	var sides: Variant = (doc as Dictionary).get("sides", {})
	file.side_rows = (sides as Dictionary).get("rows", {}) if sides is Dictionary else {}
	file.found = true
	for pair: Array in [["5425", "5424"], ["5426", "5425"], ["95853", "95860"]]:
		next_bake(file.rooms, str(pair[0]), "up")
		next_bake(file.rooms, str(pair[1]), "down")
	return file

static func next_bake(rooms_held: Dictionary, room: String, direction: String) -> void:
	if not rooms_held.has(room):
		return
	var record: Dictionary = (rooms_held[room] as Dictionary).get(direction, {})
	var place: Dictionary = (JSON.to_native(record["place"]) as Dictionary).duplicate(true)
	var way: Dictionary = place["ground_way"]
	var a: Vector3 = way["a"]
	var b: Vector3 = way["b"]
	var toward: Vector3 = (b - a) if b.y > a.y else (a - b)
	toward.y = 0.0
	toward = toward.normalized() * 3.0
	var line := PackedVector3Array()
	for k: int in range(13):
		line.append((a + toward).lerp(b + toward, k / 12.0))
	way["a"] = a + toward
	way["b"] = b + toward
	way["profile"] = line
	record["place"] = JSON.from_native(place)

static func held(catalogue: MapCatalogue) -> bool:
	return catalogue != null and (catalogue.has_meta(HELD) or present(MapBake.of_map(catalogue)))

static func present(bake: String) -> bool:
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
	_lock.lock()
	if not _faces_built:
		for key: String in side_rows:
			var faces: Variant = (side_rows[key] as Dictionary).get("faces", {})
			if not faces is Dictionary:
				continue
			for f: String in faces:
				var room: String = str((faces[f] as Dictionary).get("room", ""))
				if not _faces.has(room):
					_faces[room] = []
				(_faces[room] as Array).append([key, f])
		_faces_built = true
	var out: Array = _faces.get(id, [])
	_lock.unlock()
	return out

func rows_framed(kind: String) -> Array:
	_lock.lock()
	if not _framed.has(kind):
		var found_rows: Array = []
		for key: String in side_rows:
			var row: Dictionary = TypedRead.dict(side_rows, key)
			if TypedRead.text(TypedRead.dict(row, "frame"), "kind") == kind:
				found_rows.append(row)
		_framed[kind] = found_rows
	var out: Array = _framed[kind]
	_lock.unlock()
	return out

func anchor_of(id: String, direction: String) -> Dictionary:
	var key: String = id + ":" + direction
	_lock.lock()
	var kept: Variant = _anchors.get(key)
	_lock.unlock()
	if kept is Dictionary:
		return kept
	var record: Variant = (rooms.get(id, {}) as Dictionary).get(direction)
	if not record is Dictionary:
		return {}
	var anchor: Dictionary = decode(record, direction)
	_lock.lock()
	_anchors[key] = anchor
	_lock.unlock()
	return anchor

static func decode(record: Dictionary, direction: String) -> Dictionary:
	var native: Variant = JSON.to_native(record.get("place", {}))
	var place: Dictionary = (native as Dictionary).duplicate() if native is Dictionary else {}
	for field: String in PLAIN:
		if record.has(field):
			place[field] = record[field]
	var at: Array = place.get("at", [])
	var floats: Array = []
	for value: Variant in at:
		floats.append(float(value))
	place["at"] = floats
	if place.has("size"):
		place["size"] = [float(place["size"][0]), float(place["size"][1])]
	place["facing"] = float(place.get("facing", 0.0))
	if bool(record.get("shell_cut", false)):
		place["shell_cut"] = true
	for field: String in [WayShape.FLOOR_RISE, WayShape.REACH]:
		if record.has(field):
			place[field] = float(record[field])
	if record.has(WayShape.FOOT_BY):
		place[WayShape.FOOT_BY] = str(record[WayShape.FOOT_BY])
	for pair: Array in [["arrow_off", WayShape.MOUTH_AT], [ARRIVE_OFF, WayShape.ARRIVE_AT]]:
		var off: Variant = record.get(pair[0])
		if off is Array and (off as Array).size() == 2 and place.has("way"):
			var local: Vector3 = Basis(Vector3.UP, WayShape.exit_turn(direction, place)).inverse() * Vector3(float(off[0]), 0.0, -float(off[1]))
			place[pair[1]] = [local.x, local.z]
	if not place.has(WayShape.MOUTH_AT) and place.has("ground_route"):
		off_the_route(place, direction)
	return place

static func off_the_route(place: Dictionary, direction: String) -> void:
	var route: PackedVector3Array = place["ground_route"]
	if route.size() < 2:
		return
	var here: Vector3 = WayShape.point(place)
	var spot := Vector2(here.x, here.z)
	var from_last: bool = spot.distance_to(Vector2(route[-1].x, route[-1].z)) < spot.distance_to(Vector2(route[0].x, route[0].z))
	var end: Vector3 = route[-1 if from_last else 0]
	for i: int in range(1, route.size()):
		var next: Vector3 = route[-1 - i if from_last else i]
		var away := Vector3(end.x - next.x, 0.0, end.z - next.z)
		if away.length() > 0.01:
			away = WayShape.back_of(place).inverse() * away
			var mouth: Vector3 = away.normalized() * WayShape.mouth(place).length()
			var local: Vector3 = Basis(Vector3.UP, WayShape.exit_turn(direction, place)).inverse() * mouth
			place[WayShape.MOUTH_AT] = [local.x, local.z]
			place[MOUTH_OF_ROUTE] = true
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
	var kept: Array[Rect2] = []
	for direction: String in ends:
		var place: Dictionary = ends[direction]
		if WayShape.drawn_room_end(place):
			kept.append(WayShape.stairwell_rect(direction, place).grow(ARRIVE_CLEAR))
		if direction == "down" and WayShape.has_down_opening(place):
			kept.append(RoomSpots.hole_rect(place).grow(ARRIVE_CLEAR))
	return kept

static func arrive_spot(direction: String, place: Dictionary, kept: Array[Rect2]) -> Vector2:
	var here: Vector3 = WayShape.point(place)
	var mouth: Vector3 = WayShape.in_room(direction, place, WayShape.mouth(place))
	var from := Vector2(mouth.x, mouth.z)
	var inward: Vector2 = -from
	if inward.length() < 0.01:
		inward = from - Vector2(here.x, here.z)
	var wanted: Vector2 = from + inward.normalized() * minf(ARRIVE_STEP, inward.length()) if inward.length() >= 0.01 else from
	var reach: float = Grid.SIZE * 0.5 - ARRIVE_CLEAR
	for ring: int in range(0, int(ARRIVE_MOST * 2.0 / ARRIVE_RING) + 1):
		var best: Vector2 = Vector2.INF
		for bearing: int in range(16 if ring > 0 else 1):
			var at: Vector2 = wanted + Vector2.from_angle(TAU * bearing / 16.0) * ring * ARRIVE_RING
			if maxf(absf(at.x), absf(at.y)) > reach or at.distance_to(from) > ARRIVE_MOST:
				continue
			if kept.any(func(box: Rect2) -> bool: return box.has_point(at)):
				continue
			if not best.is_finite() or at.distance_to(from) < best.distance_to(from):
				best = at
		if best.is_finite():
			return best
	return Vector2.INF

static func encode(direction: String, place: Dictionary, kept: Array[Rect2] = []) -> Dictionary:
	var at: Array = place.get("at", [0.0, 0.0])
	var row: Dictionary = {"place": JSON.from_native(place)}
	var plain_at: Array = [snappedf(float(at[0]), 0.01), snappedf(float(at[1]), 0.01)]
	if at.size() > 2:
		plain_at.append(snappedf(float(at[2]), 0.01))
	row["at"] = plain_at
	row["facing"] = snappedf(fposmod(float(place.get("facing", WayShape.exit_place(direction)["facing"])), 360.0), 0.01)
	var size: Vector2 = WayShape.size_of(place)
	row["size"] = [snappedf(size.x, 0.01), snappedf(size.y, 0.01)]
	row["way"] = str(place.get("way", ""))
	row["placed_by"] = str(place.get("placed_by", ""))
	for flag: String in ["fit_plate", "shell_linked", "shell_rule", "spiral"]:
		if bool(place.get(flag, false)):
			row[flag] = true
	if place.has("plate_fit"):
		row["plate_fit"] = str(place["plate_fit"])
	if place.has("small_kind"):
		row["small_kind"] = str(place["small_kind"])
	row["branch"] = str(place.get("branch", place.get("placed_by", "")))
	if place.has("passage"):
		row["passage"] = place["passage"]
	if bool(place.get("landing", false)):
		row["landing"] = true
	if place.has("support") and not (place["support"] as Dictionary).is_empty():
		row["support"] = place["support"]
	if place.has("climbed"):
		row["climbed"] = str(place["climbed"])
	if place.has("column"):
		row["column"] = str(place["column"])
	row["ground"] = place.has("ground_way")
	row["arrow"] = WayShape.arrow_only(place)
	row["hand"] = bool(place.get("by_hand", false))
	if WayShape.drawn_room_end(place):
		var here := Vector2(float(at[0]), float(at[1]))
		var footprint: Rect2 = WayShape.stairwell_rect(direction, place)
		row["footprint_off"] = offsets(footprint, here)
		row["opening_off"] = offsets((RoomSpots.hole_rect(place) if direction == "down" else footprint).grow(WayShape.opening_margin()), here)
		var mouth: Vector3 = WayShape.in_room(direction, place, WayShape.mouth(place))
		row["arrow_off"] = [snappedf(mouth.x - here.x, 0.01), snappedf(-mouth.z - here.y, 0.01)]
		var arrive: Vector2 = arrive_spot(direction, place, kept if not kept.is_empty() else kept_of({direction: place}))
		if arrive.is_finite():
			row[ARRIVE_OFF] = [snappedf(arrive.x - here.x, 0.01), snappedf(-arrive.y - here.y, 0.01)]
	elif direction == "down" and bool(place.get("beside_deck", false)):
		var support: Dictionary = place.get("support", {})
		var normal: Array = support.get("normal", [])
		if str(support.get("kind", "")) == "deck" and normal.size() == 2 and (float(normal[0]) != 0.0 or float(normal[1]) != 0.0):
			var nx: float = float(normal[0])
			var ny: float = float(normal[1])
			row["arrow_off"] = [snappedf(-nx * DECK_MOUTH_IN, 0.01), snappedf(-ny * DECK_MOUTH_IN, 0.01)]
			row[ARRIVE_OFF] = [snappedf(-nx * DECK_ARRIVE_IN, 0.01), snappedf(-ny * DECK_ARRIVE_IN, 0.01)]
	elif direction == "down" and WayShape.has_down_opening(place):
		var here := Vector2(float(at[0]), float(at[1]))
		row["opening_off"] = offsets(RoomSpots.hole_rect(place).grow(WayShape.opening_margin()), here)
		var mouth: Vector3 = WayShape.in_room(direction, place, WayShape.mouth(place))
		row["arrow_off"] = [snappedf(mouth.x - here.x, 0.01), snappedf(-mouth.z - here.y, 0.01)]
	return row

static func stand_box(record: Dictionary, direction: String, dims: Vector2, scale: float) -> Rect2:
	var off: Array = record.get("opening_off" if direction == "down" else "footprint_off", [])
	if off.size() < 4:
		return Rect2()
	var at: Array = record["at"]
	var spot := Vector2(float(at[0]) * dims.x, float(at[1]) * dims.y)
	return Rect2(spot + Vector2(float(off[0]), float(off[1])) * scale, Vector2(float(off[2]) - float(off[0]), float(off[3]) - float(off[1])) * scale)

static func offsets(rect: Rect2, here: Vector2) -> Array:
	return [snappedf(rect.position.x - here.x, 0.01), snappedf(-rect.end.y - here.y, 0.01), snappedf(rect.end.x - here.x, 0.01),
		snappedf(-rect.position.y - here.y, 0.01)]
