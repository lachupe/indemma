class_name CaveWebSeats
extends RefCounted

const META: StringName = &"web_seats"
const DESK: StringName = &"web_desk"
const DRAWN: Array[int] = [CaveShellMeshes.WALLS, CaveShellMeshes.TOP]
const HALF: float = MapProps.HELD_ENDS
const ACROSS: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]
const BEARINGS: int = 48
const QUARTER: int = BEARINGS >> 2
const ORIGINS: Array[float] = [-5.0, -2.5, 0.0, 2.5, 5.0]
const ORIGIN_DEPTH: float = 1.0
const EYE: float = 2.1
const EYE_STEP: float = 0.25
const LOW_DROP: float = 1.2
const END_GAP: float = 0.3
const MIDDLE_GAP: float = 1.2
const STAND_OFF: float = 0.05
const NEAREST: float = 0.5
const FARTHEST: float = 10.0
const IN_ROOM: float = 8.0
const FOOT_BACK: float = 0.2
const FOOT_SIDE: float = 0.9
const FOOT_STEP: float = 0.6
const FOOT_DEPTH: float = -0.75
const LOW_BURIED: float = -0.6
const LOW_GAP: float = 1.0
const APART: float = 3.0
const MOST: int = 8
const MOST_TRIES: int = 40
const TAKEN_MOST: float = 0.6
const SUNK: float = 0.12
const STRAND_HEIGHTS: Array[float] = [0.9, 1.3, 1.7, 1.95]
const BOX: float = Grid.SIZE
const BOX_LOW: float = -2.0
const BOX_HIGH: float = 9.0
const BIN: float = 0.5
const BINS: int = 96
const BUCKET: float = Grid.SIZE
const BUCKET_MARGIN: float = 4.0
const TILES_KEPT: int = 8

class Desk:
	extends RefCounted

	var lock := Mutex.new()
	var soups: Dictionary = {}
	var made: Dictionary = {}
	var running: Array[CaveWebSeats] = []

var seats: Array[Dictionary] = []
var main_usec: int = 0
var work_usec: int = 0
var group: int = -1
var unread: bool = false
var into_room := Transform3D.IDENTITY
var lift := Vector3.ZERO
var ways: int = 0
var tmp_seen: Array = []
var tmp_no: String = ""

var _field: CaveRoomField = null
var _store: TileStore = null
var _tiles: Array = []
var _openings: Array[PackedVector2Array] = []
var _desk: Desk = null
var _low := Vector2.ZERO
var _high := Vector2.ZERO
var _points := PackedVector3Array()
var _facing := PackedVector2Array()
var _slices: Dictionary = {}
var _bins: Dictionary = {}

static func start(view: MapRoomView, field: CaveRoomField, catalogue: MapCatalogue, id: String) -> void:
	var begun: int = Time.get_ticks_usec()
	var job := CaveWebSeats.new()
	view.set_meta(META, job)
	var layout: MapLayout = catalogue.layout
	var store: TileStore = TileStore.of(catalogue)
	if field == null or layout == null or not store.frame_of.has(id):
		return
	job.place(layout, id)
	job.ways = ways_of(view.shell_facts.sides)
	var desk: Desk = _desk_of(store)
	var held: CaveWebSeats = desk.made.get(id)
	if held != null and not held.failed() and held.into_room.is_equal_approx(job.into_room) and held.lift.is_equal_approx(job.lift) \
			and held.ways == job.ways:
		view.set_meta(META, held)
		return
	desk.made[id] = job
	job.launch(field, store, layout, id)
	job.main_usec = Time.get_ticks_usec() - begun

static func ways_of(sides: Array) -> int:
	var found: int = 0
	for side: int in sides.size():
		var closed: Dictionary = sides[side]
		if bool(closed[ShellFacts.OPENED if closed[ShellFacts.SEGMENTED] else ShellFacts.OPENING]):
			found |= 1 << side
	return found

static func of(room: Node) -> CaveWebSeats:
	if room == null or not room.has_meta(META):
		return null
	var held: Object = room.get_meta(META)
	return held as CaveWebSeats

static func ready(room: Node) -> bool:
	var job: CaveWebSeats = of(room)
	return job == null or FanOut.finished(job.group)

func failed() -> bool:
	return FanOut.finished(group) and unread

static func finish_all(catalogue: MapCatalogue) -> void:
	if catalogue == null:
		return
	var desk: Desk = _desk_of(TileStore.of(catalogue))
	for job: CaveWebSeats in desk.running:
		job.wait_done()
	desk.running.clear()

static func why_none(room: Node) -> String:
	var job: CaveWebSeats = of(room)
	if job != null and job.unread:
		return "the drawn rock could not be read, so no web was measured"
	return "no drawn rock holds a web here"

static func take(room: MapRoomView, spec: Dictionary, taken: Array[Vector3], named: int) -> Dictionary:
	var job: CaveWebSeats = of(room)
	if job == null:
		return {}
	job.wait_done()
	var radius: float = minf(float(spec.get("footprint", 0.5)), TAKEN_MOST)
	var spans: bool = bool(spec.get("spans", false))
	var area: ActiveArea = RoomArea.dressing_of(room)
	var offered: Array[Dictionary] = job.seats
	if spans and named >= 0:
		var across := func(seat: Dictionary) -> bool: return int(seat["crossed"]) == 1 << named
		offered = offered.filter(across) + offered.filter(func(seat: Dictionary) -> bool: return not across.call(seat))
	for seat: Dictionary in offered:
		var position: Vector3 = seat["position"]
		var out: Vector3 = seat["out"]
		if not spans:
			var behind: float = seat["behind"]
			if behind > MIDDLE_GAP:
				continue
			position -= out * behind
		if PropSlots.across_way(room, position, out, HALF if spans else radius, Vector2(0.0, MapProps.HELD_DEEP) if spans else Vector2(-radius, radius), named) \
				or not area.clears_swing(position, radius) or PropSlots.in_stairwell(room, position, radius) \
				or not PropSlots.unoccupied(position, radius, taken):
			continue
		return {"position": position, "yaw": atan2(out.x, out.z), "side": -1, "measured": true,
			"hang_top": 0.0 if spans else EYE}
	return {}

static func _desk_of(store: TileStore) -> Desk:
	if not store.has_meta(DESK):
		store.set_meta(DESK, Desk.new())
	return store.get_meta(DESK) as Desk

static func _reap(desk: Desk) -> void:
	for index: int in range(desk.running.size() - 1, -1, -1):
		if FanOut.finished(desk.running[index].group):
			desk.running[index].wait_done()
			desk.running.remove_at(index)

func launch(field: CaveRoomField, store: TileStore, layout: MapLayout, id: String) -> void:
	unread = true
	_field = field
	_store = store
	_desk = _desk_of(store)
	_reap(_desk)
	_gather(layout, id)
	group = FanOut.start(_run, 1, "web seats")
	if group >= 0:
		_desk.running.append(self)

func wait_done() -> void:
	FanOut.wait(group)
	group = -1

func place(layout: MapLayout, id: String) -> void:
	into_room = RectIndex.room_transform(layout, id, layout.frame_of(id)).affine_inverse()
	lift = Vector3(0.0, layout.cell_of(id).z * Grid.LEVEL_HEIGHT, 0.0)

func _gather(layout: MapLayout, id: String) -> void:
	var cell: Vector3i = layout.cell_of(id)
	var seat: Transform3D = into_room.affine_inverse()
	_low = Vector2(INF, INF)
	_high = Vector2(-INF, -INF)
	for corner: Vector2 in [Vector2(-BOX, -BOX), Vector2(BOX, -BOX), Vector2(-BOX, BOX), Vector2(BOX, BOX)]:
		var there: Vector3 = seat * Vector3(corner.x, 0.0, corner.y)
		_low = _low.min(Vector2(there.x, there.z))
		_high = _high.max(Vector2(there.x, there.z))
	var frame: String = _store.frame_of[id]
	var storeys: Dictionary = TypedRead.dict(TypedRead.dict_of(_store.frames[frame]), "storeys")
	var tiles: Dictionary = TypedRead.dict(storeys, str(cell.z))
	var ways: Dictionary = TypedRead.dict(TypedRead.dict_of(_store.frames[frame]), "secrets")
	for way: String in ways:
		_openings.append(_opening(TypedRead.arr(TypedRead.dict(ways, way), "rect")))
	for tx: int in range(ceili(_low.x / _store.tile) - 1, floori(_high.x / _store.tile) + 1):
		for tz: int in range(ceili(_low.y / _store.tile) - 1, floori(_high.y / _store.tile) + 1):
			var key: String = "%d,%d" % [tx, tz]
			if tiles.has(key):
				_tiles.append(["%s/%d/%s" % [frame, cell.z, key], TypedRead.arr(tiles, key)])

func _opening(rect: Array) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for corner: Vector2i in [Vector2i(0, 1), Vector2i(2, 1), Vector2i(2, 3), Vector2i(0, 3)]:
		var there: Vector3 = into_room * Vector3(float(rect[corner.x]), 0.0, float(rect[corner.y]))
		corners.append(Vector2(there.x, there.z))
	return corners

func _in_opening(from: Vector2, way: Vector2, reach: float, hits: Array[float]) -> bool:
	var along := Vector2(-way.y, way.x)
	var held := PackedVector2Array([from + way * reach - along * HALF])
	for index: int in range(ACROSS.size()):
		held.append(from + along * HALF * ACROSS[index] + way * hits[index])
	held.append(from + way * reach + along * HALF)
	return _openings.any(func(opening: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(held, opening).is_empty())

func _run(_index: int) -> void:
	var begun: int = Time.get_ticks_usec()
	var low: Vector2 = _low - Vector2(BUCKET_MARGIN, BUCKET_MARGIN)
	var high: Vector2 = _high + Vector2(BUCKET_MARGIN, BUCKET_MARGIN)
	var faults: int = _store.faults
	for tile: Array in _tiles:
		var cells: Dictionary = _soup(tile[0], tile[1])
		for cell: Vector2i in cells:
			if (cell.x + 1) * BUCKET < low.x or cell.x * BUCKET > high.x or (cell.y + 1) * BUCKET < low.y or cell.y * BUCKET > high.y:
				continue
			var world: PackedVector3Array = cells[cell]
			for first: int in range(0, world.size(), 3):
				_keep(into_room * (world[first] + lift), into_room * (world[first + 1] + lift), into_room * (world[first + 2] + lift))
	_measure()
	unread = _store.faults != faults
	_field = null
	_store = null
	_desk = null
	_tiles = []
	work_usec = Time.get_ticks_usec() - begun

func _soup(key: String, row: Array) -> Dictionary:
	_desk.lock.lock()
	var found: Dictionary = _desk.soups.get(key, {})
	_desk.lock.unlock()
	if not found.is_empty():
		return found
	var faults: int = _store.faults
	var lists: Dictionary = {}
	var raw: PackedByteArray = _store.section(row)
	if raw.is_empty():
		_store.fault("a drawn tile with no section to read")
		return found
	var decoded: Dictionary = TileStore.decode_tile(raw, _store, [TileStore.GEOMETRY] as Array[int], _unpack)
	for one: Array in (decoded.get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", []):
		if not CaveShellMeshes.BATCH_OF.get(_store.material_key(int(one[1])), -1) in DRAWN:
			continue
		_bin_batch(_store, one[2], lists)
	for cell: Vector2i in lists:
		var list: Array = lists[cell]
		found[cell] = PackedVector3Array(list)
	if _store.faults != faults:
		return found
	_desk.lock.lock()
	_desk.soups[key] = found
	while _desk.soups.size() > TILES_KEPT:
		_desk.soups.erase(_desk.soups.keys()[0])
	_desk.lock.unlock()
	return found

static func _unpack(raw: PackedByteArray, at: int, points: int, count_indices: int, layer_count: int,
		base: Vector3i, flags: int, _uv_base: Vector2i, _uv2_base: Vector2i) -> Array:
	return [raw, at, points, count_indices, layer_count, base, flags]

static func _bin_batch(store: TileStore, packed: Array, lists: Dictionary) -> void:
	var raw: PackedByteArray = packed[0]
	var at: int = packed[1]
	var points: int = packed[2]
	var count: int = packed[3]
	var layers: int = packed[4]
	var flags: int = packed[6]
	var stride: int = 11 + layers + (4 if flags & TileStore.HAS_UV != 0 else 0) + (4 if flags & TileStore.HAS_UV2 != 0 else 0)
	var vertices: PackedVector3Array = TileStore.positions(raw, at, points, packed[5])
	var index: PackedInt32Array = TileStore.indices(raw, at + points * stride, count, points)
	if index.size() != count:
		store.fault("a batch's triangles name points it does not have")
		return
	for first: int in range(0, count, 3):
		var a: Vector3 = vertices[index[first]]
		var b: Vector3 = vertices[index[first + 1]]
		var c: Vector3 = vertices[index[first + 2]]
		var cell := Vector2i(floori((a.x + b.x + c.x) / (3.0 * BUCKET)), floori((a.z + b.z + c.z) / (3.0 * BUCKET)))
		if not lists.has(cell):
			lists[cell] = []
		var list: Array = lists[cell]
		list.append(a)
		list.append(b)
		list.append(c)

func _keep(a: Vector3, b: Vector3, c: Vector3) -> void:
	if minf(a.x, minf(b.x, c.x)) > BOX or maxf(a.x, maxf(b.x, c.x)) < -BOX \
			or minf(a.z, minf(b.z, c.z)) > BOX or maxf(a.z, maxf(b.z, c.z)) < -BOX \
			or minf(a.y, minf(b.y, c.y)) > BOX_HIGH or maxf(a.y, maxf(b.y, c.y)) < BOX_LOW:
		return
	var front: Vector3 = (c - a).cross(b - a)
	_points.append(a)
	_points.append(b)
	_points.append(c)
	_facing.append(Vector2(front.x, front.z))

func _measure() -> void:
	var found: Array[Dictionary] = []
	for x: float in ORIGINS:
		for z: float in ORIGINS:
			if _field.depth_at(x, z) < ORIGIN_DEPTH:
				continue
			var from := Vector2(x, z)
			var floor_y: float = _field.floor_at(x, z)
			var eye: float = snappedf(floor_y + EYE, EYE_STEP)
			for bearing: int in range(BEARINGS):
				var heights: Array[float] = [eye]
				var hung: float = _hung(from, bearing, eye)
				if not is_equal_approx(hung, eye):
					heights.append(hung)
				for height: float in heights:
					var seat: Dictionary = _seat(from, bearing, height, floor_y)
					if not seat.is_empty():
						found.append(seat)
	found.sort_custom(_better)
	var by: Dictionary = {}
	for one: Dictionary in found:
		by[_crossed(one)] = int(by.get(_crossed(one), 0)) + 1
	tmp_seen = [found.size(), by]
	var tries: int = 0
	for candidate: Dictionary in found:
		if tries >= MOST_TRIES:
			break
		if not _wanted(candidate["position"], _crossed(candidate)):
			continue
		tries += 1
		var exact: Dictionary = _seat(candidate["from"], candidate["bearing"], float(candidate["position"].y) + EYE, candidate["floor"])
		if _crossed(candidate) == 0:
			tmp_seen.append([candidate["from"], candidate["bearing"], snappedf(candidate["position"].x, 0.1), snappedf(candidate["position"].z, 0.1),
				snappedf(candidate["position"].y, 0.01), tmp_no if exact.is_empty() else str([_crossed(exact), exact["position"]]), "cand_eye", candidate["eye"], _across(candidate["from"], candidate["bearing"], candidate["eye"]), "up", _across(candidate["from"], candidate["bearing"], candidate["eye"] + 0.25), "floor", snappedf(candidate["floor"], 0.01)])
		if exact.is_empty():
			continue
		var crossed: int = _crossed(exact)
		if _wanted(exact["position"], crossed):
			exact["behind"] = _behind(exact)
			exact["crossed"] = crossed
			seats.append(exact)
	_points = PackedVector3Array()
	_facing = PackedVector2Array()
	_slices.clear()
	_bins.clear()

func _behind(seat: Dictionary) -> float:
	var bearing: int = seat["bearing"]
	var from: Vector2 = seat["from"]
	var way: Vector2 = _way(bearing)
	var along := Vector2(-way.y, way.x)
	var position: Vector3 = seat["position"]
	var stand: float = INF
	for strand: Vector2 in ObjectVariety.COCOON_BACK:
		for up: float in STRAND_HEIGHTS:
			stand = minf(stand, _cast(position.y + up, bearing, from + along * strand.x) + strand.y)
	return stand + SUNK - (Vector2(position.x, position.z) - from).dot(way)

func _crossed(seat: Dictionary) -> int:
	var found: int = 0
	for side: int in DressingSite.SIDE_NORMALS.size():
		if ways & 1 << side and PropSlots.crosses(DressingSite.SIDE_NORMALS[side], seat["position"], seat["out"], HALF, Vector2(0.0, MapProps.HELD_DEEP)):
			found |= 1 << side
	return found

func _wanted(at: Vector3, crossed: int) -> bool:
	if crossed & (crossed - 1) != 0:
		return false
	var alike: int = 0
	for seat: Dictionary in seats:
		if int(seat["crossed"]) != crossed:
			continue
		alike += 1
		var other: Vector3 = seat["position"]
		if Vector2(at.x - other.x, at.z - other.z).length() < APART:
			return false
	return alike < (MOST if crossed == 0 else 1)

static func _better(a: Dictionary, b: Dictionary) -> bool:
	if not is_equal_approx(a["corner"], b["corner"]):
		return float(a["corner"]) > float(b["corner"])
	var first: Vector3 = a["position"]
	var second: Vector3 = b["position"]
	return first.x < second.x if not is_equal_approx(first.x, second.x) else first.z < second.z

static func _way(bearing: int) -> Vector2:
	var angle: float = TAU * bearing / BEARINGS
	return Vector2(sin(angle), cos(angle))

func _across(from: Vector2, bearing: int, height: float) -> Array[float]:
	var way: Vector2 = _way(bearing)
	var along := Vector2(-way.y, way.x)
	var hits: Array[float] = []
	for share: float in ACROSS:
		hits.append(_cast(height, bearing, from + along * HALF * share))
	return hits

func _hung(from: Vector2, bearing: int, eye: float) -> float:
	var reach: float = float(_across(from, bearing, eye).min()) - STAND_OFF
	if reach < NEAREST or reach >= FARTHEST:
		return eye
	var stand: Vector2 = from + _way(bearing) * (reach - FOOT_BACK)
	return snappedf(_field.floor_at(stand.x, stand.y) + EYE, EYE_STEP)

func _seat(from: Vector2, bearing: int, eye: float, floor_y: float) -> Dictionary:
	var way: Vector2 = _way(bearing)
	var along := Vector2(-way.y, way.x)
	if _cast(eye, posmod(bearing - QUARTER, BEARINGS), from) < HALF or _cast(eye, posmod(bearing + QUARTER, BEARINGS), from) < HALF:
		tmp_no = "sides " + str([_cast(eye, posmod(bearing - QUARTER, BEARINGS), from), _cast(eye, posmod(bearing + QUARTER, BEARINGS), from)])
		return {}
	var hits: Array[float] = _across(from, bearing, eye)
	var reach: float = float(hits.min()) - STAND_OFF
	if reach < NEAREST or reach >= FARTHEST or hits[0] - reach > END_GAP or hits[ACROSS.size() - 1] - reach > END_GAP:
		tmp_no = "reach " + str([eye, _across(from, bearing, eye)])
		return {}
	var corner: float = 0.0
	for index: int in range(1, ACROSS.size() - 1):
		corner = maxf(corner, hits[index] - reach)
	var seat: Vector2 = from + way * reach
	if corner > MIDDLE_GAP or seat.length() > IN_ROOM or _in_opening(from, way, reach, hits):
		tmp_no = "corner "
		return {}
	for side: float in [-FOOT_SIDE, 0.0, FOOT_SIDE]:
		var foot: Vector2 = seat - way * FOOT_BACK + along * side
		if absf(_field.floor_at(foot.x, foot.y) - floor_y) > FOOT_STEP or _field.depth_at(foot.x, foot.y) < FOOT_DEPTH:
			tmp_no = "foot "
			return {}
	for share: float in ACROSS:
		var under: float = _cast(eye - LOW_DROP, bearing, from + along * HALF * share) - reach
		if under < LOW_BURIED or (absf(share) == 1.0 and under > LOW_GAP):
			tmp_no = "low " + str([under, share])
			return {}
	var stand: Vector2 = seat - way * FOOT_BACK
	return {"position": Vector3(seat.x, _field.floor_at(stand.x, stand.y), seat.y), "out": Vector3(-way.x, 0.0, -way.y),
		"corner": corner, "from": from, "bearing": bearing, "floor": floor_y, "eye": eye}

func _slice(height: float, key: int) -> PackedFloat32Array:
	if _slices.has(key):
		return _slices[key]
	var lines := PackedFloat32Array()
	for index: int in range(_facing.size()):
		var a: Vector3 = _points[index * 3]
		var b: Vector3 = _points[index * 3 + 1]
		var c: Vector3 = _points[index * 3 + 2]
		var over_a: bool = a.y >= height
		var over_b: bool = b.y >= height
		var over_c: bool = c.y >= height
		if over_a == over_b and over_b == over_c:
			continue
		var lone: Vector3 = a
		var one: Vector3 = b
		var two: Vector3 = c
		if over_b != over_a and over_b != over_c:
			lone = b
			one = c
			two = a
		elif over_c != over_a and over_c != over_b:
			lone = c
			one = a
			two = b
		var first: Vector3 = lone.lerp(one, (height - lone.y) / (one.y - lone.y))
		var second: Vector3 = lone.lerp(two, (height - lone.y) / (two.y - lone.y))
		var front: Vector2 = _facing[index]
		lines.append_array(PackedFloat32Array([first.x, first.z, second.x, second.z, front.x, front.y]))
	_slices[key] = lines
	return lines

func _binned(height: float, bearing: int) -> Array:
	var key: int = roundi(height * 1000.0)
	var asked := Vector2i(key, bearing)
	if _bins.has(asked):
		return _bins[asked]
	var way: Vector2 = _way(bearing)
	var along := Vector2(-way.y, way.x)
	var bins: Array = []
	bins.resize(BINS)
	for index: int in range(BINS):
		bins[index] = []
	var lines: PackedFloat32Array = _slice(height, key)
	for at: int in range(0, lines.size(), 6):
		if lines[at + 4] * way.x + lines[at + 5] * way.y >= 0.0:
			continue
		var first := Vector2(lines[at], lines[at + 1])
		var second := Vector2(lines[at + 2], lines[at + 3])
		var s0: float = first.dot(along)
		var s1: float = second.dot(along)
		var t0: float = first.dot(way)
		var t1: float = second.dot(way)
		var line: Vector4 = Vector4(s0, s1, t0, t1) if s0 <= s1 else Vector4(s1, s0, t1, t0)
		var from: int = clampi(floori(line.x / BIN) + (BINS >> 1), 0, BINS - 1)
		var to: int = clampi(floori(line.y / BIN) + (BINS >> 1), 0, BINS - 1)
		for index: int in range(from, to + 1):
			(bins[index] as Array).append(line)
	_bins[asked] = bins
	return bins

func _cast(height: float, bearing: int, from: Vector2) -> float:
	var way: Vector2 = _way(bearing)
	var s: float = from.dot(Vector2(-way.y, way.x))
	var t: float = from.dot(way)
	var best: float = INF
	for line: Vector4 in _binned(height, bearing)[clampi(floori(s / BIN) + (BINS >> 1), 0, BINS - 1)]:
		if s < line.x or s > line.y or line.y - line.x < 0.000001:
			continue
		var run: float = lerpf(line.z, line.w, (s - line.x) / (line.y - line.x)) - t
		if run > 0.0 and run < best:
			best = run
	return best
