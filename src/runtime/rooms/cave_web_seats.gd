class_name CaveWebSeats
extends RefCounted

const META: StringName = &"web_seats"
const DESK: StringName = &"web_desk"
const DRAWN: Array[int] = [CaveShellMeshes.WALLS, CaveShellMeshes.TOP]
const FULL: float = RoomObjectView.COBWEB_HEIGHT
const SEEN_LEAST: float = 1.0
const BRUSHED: float = PropSlots.BODY_CLEARANCE
const RUNGS: Array[Vector2] = [Vector2(FULL, 0), Vector2(FULL, 1), Vector2(SEEN_LEAST, 1), Vector2(SEEN_LEAST, 0), Vector2(PropSlots.HUNG_LEAST, 1), Vector2(PropSlots.HUNG_LEAST, 0)]
const SEEN_RUNGS: int = 4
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
const HELD_SHARES: Array[float] = [0.25, 0.5, 0.75, 1.0]
const STRIP: float = 0.2
const PRESS_STEP: float = 0.05
const ASKED_FROM: float = 1.5
const PRESSED_SHOWS: float = BRUSHED * 0.5
const BOX: float = Grid.SIZE
const BOX_LOW: float = -2.0
const BOX_HIGH: float = 9.0
const BIN: float = 0.5
const BINS: int = 96
const BUCKET: float = Grid.SIZE
const BUCKET_MARGIN: float = 4.0
const TILES_KEPT: int = 8
const ROCK_KEPT: int = 16
const CAST_AHEAD: float = 2.5
const CAST_BEHIND: float = 3.0
const ROCK_CELL := Vector3(1.0, 0.25, 1.0)
const ROCK_GROWN: float = 0.25
const ROCK_LEVEL: float = 0.001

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
var halves: int = 0
var bundle: float = 0.0
var hung: bool = false
var rock: Dictionary = {}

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

static func start(view: MapRoomView, field: CaveRoomField, catalogue: MapCatalogue, id: String, names: Array, hangs: bool = false) -> void:
	var begun: int = Time.get_ticks_usec()
	var job := CaveWebSeats.new()
	view.set_meta(META, job)
	var layout: MapLayout = catalogue.layout
	var store: TileStore = TileStore.of(catalogue)
	if field == null or layout == null or not store.frame_of.has(id):
		return
	job.place(layout, id)
	job.ways = ways_of(view.shell_facts.sides)
	job.halves = named_halves(names)
	job.bundle = bundle_of(names)
	job.hung = hangs
	var desk: Desk = _desk_of(store)
	var held: CaveWebSeats = desk.made.get(id)
	if held != null and not held.failed() and (held.hung or not hangs) and held.into_room.is_equal_approx(job.into_room) and held.lift.is_equal_approx(job.lift) \
			and held.ways == job.ways and held.halves == job.halves and held.bundle == job.bundle:
		view.set_meta(META, held)
		_keep_job(desk, id, held)
		return
	_keep_job(desk, id, job)
	job.launch(field, store, layout, id)
	job.main_usec = Time.get_ticks_usec() - begun

static func named_halves(names: Array) -> int:
	var found: int = 0
	for name: Variant in names:
		if bool(PropNames.kind_row(PropNames.kind_of(str(name))).get("holds", false)):
			var side: int = Grid.SIDES.find(PropNames.side_of(str(name)))
			found |= 1 << side if side >= 0 else 0
	return found

static func bundle_of(names: Array) -> float:
	var widest: float = 0.0
	for name: Variant in names:
		var row: Dictionary = PropNames.kind_row(PropNames.kind_of(str(name)))
		if bool(row.get("holds", false)) and not bool(row.get("spans", false)):
			widest = ObjectVariety.COCOON_HALF
	return widest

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
	var store: TileStore = TileStore.kept_on(catalogue)
	if store == null or not store.has_meta(DESK):
		return
	var desk := store.get_meta(DESK) as Desk
	for job: CaveWebSeats in desk.running:
		job.wait_done()
	desk.running.clear()

static func why_none(room: MapRoomView, spec: Dictionary, side: int, toward: String, near: Vector3 = Vector3.INF) -> String:
	var job: CaveWebSeats = of(room)
	if job != null and job.unread:
		return "the drawn rock could not be read, so no web was measured"
	if not take(room, spec, [] as Array[Vector3], side, toward, near).is_empty():
		return "every seat the drawn rock holds here is taken"
	return "no drawn rock holds a web here"

static func take(room: MapRoomView, spec: Dictionary, taken: Array[Vector3], side: int, toward: String, near: Vector3 = Vector3.INF) -> Dictionary:
	var job: CaveWebSeats = of(room)
	if job == null:
		return {}
	job.wait_done()
	var radius: float = minf(float(spec.get("footprint", 0.5)), TAKEN_MOST)
	var spans: bool = bool(spec.get("spans", false))
	var area: ActiveArea = RoomArea.dressing_of(room)
	var wished: int = side if side >= 0 else Grid.SIDES.find(toward)
	var named: int = wished if spans else side
	var over_stairs: Dictionary = {}
	var stones: Array[Vector3] = CaveFormations.footprints(room)
	var things: Array[Vector3] = taken.filter(func(circle: Vector3) -> bool: return not circle in stones)
	var stony: bool = things.size() < taken.size()
	var offers: Array[Dictionary] = job.offered(wished, spans, side)
	if near.is_finite():
		offers = offers.filter(func(seat: Dictionary) -> bool: return not bool(seat["raised"]))
		offers.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return _nearer(one, other, near))
	for seat: Dictionary in offers:
		var position: Vector3 = seat["position"]
		var out: Vector3 = seat["out"]
		var height: float = seat["height"]
		var raised: bool = seat["raised"]
		var whole: bool = not raised and is_equal_approx(height, FULL)
		var shift: float = 0.0
		if not spans:
			shift = seat["behind"]
			if shift > MIDDLE_GAP:
				continue
			if not raised:
				shift = _pressed(_open_normals(room, named), position, out, ObjectVariety.COCOON_HALF, seat["hung"], shift)
				if is_inf(shift):
					continue
			position -= out * shift
			if raised:
				position = Vector3(position.x, maxf(position.y, float(seat["sill"])), position.z)
		if (spans and not raised and _in_a_way(_open_normals(room, named), position, out, half_of(height),
				Vector2(0.0, deep_of(height)), seat["span"], 0.0)) \
				or not area.clears_swing(position, radius) or not PropSlots.unoccupied(position, radius, things) \
				or (stony and _stone_in(CaveFormations.footprints(room, float(seat["top"]) - height), position, out, height, spans)):
			continue
		var slot: Dictionary = {"position": position, "yaw": atan2(out.x, out.z), "side": -1, "measured": true,
			"hang_top": 0.0 if spans else EYE}
		if not whole:
			slot["hang_top"] = seat["top"]
			slot["hang_clear"] = float(seat["top"]) - height
		if not PropSlots.in_stairwell(room, position, radius):
			return slot
		over_stairs = slot if over_stairs.is_empty() else over_stairs
	return over_stairs

static func _stone_in(stones: Array[Vector3], at: Vector3, out: Vector3, height: float, spans: bool) -> bool:
	var half: float = half_of(height) if spans else ObjectVariety.COCOON_HALF
	var front: float = deep_of(height) if spans else ObjectVariety.COCOON_DEEP
	var back: float = 0.0 if spans else -ObjectVariety.COCOON_DEEP
	for stone: Vector3 in stones:
		var apart := Vector2(stone.x - at.x, stone.y - at.z)
		var beside: float = maxf(absf(apart.dot(Vector2(out.z, -out.x))) - half, 0.0)
		var ahead: float = apart.dot(Vector2(out.x, out.z))
		if Vector2(beside, ahead - clampf(ahead, back, front)).length() < stone.z:
			return true
	return false

func offered(wished: int, spans: bool, side: int) -> Array[Dictionary]:
	var tiers: Array[Array] = [[], [], [], []]
	for seat: Dictionary in seats:
		var other_half: bool = false
		var rank: int = 0
		if wished >= 0:
			var lean: float = Vector3(seat["position"].x, 0.0, seat["position"].z).normalized().dot(DressingSite.SIDE_NORMALS[wished])
			other_half = side >= 0 and lean <= 0.0 and not (spans and int(seat["crossed"]) == 1 << wished)
			rank = 0 if spans and int(seat["crossed"]) == 1 << wished else (1 if lean > 0.6 else (2 if lean > 0.0 else 3))
		var small: bool = float(seat["height"]) < SEEN_LEAST
		tiers[(2 if other_half else 0) + int(small)].append([rank, seat])
	var offered: Array[Dictionary] = []
	for tier: Array in tiers:
		for rank: int in range(4):
			for ranked: Array in tier:
				if ranked[0] == rank:
					offered.append(ranked[1])
	return offered

static func _nearer(one: Dictionary, other: Dictionary, near: Vector3) -> bool:
	var small: bool = float(one["height"]) < SEEN_LEAST
	if small != (float(other["height"]) < SEEN_LEAST):
		return not small
	var aim := Vector2(near.x, near.z)
	var first: Vector3 = one["position"]
	var second: Vector3 = other["position"]
	return aim.distance_squared_to(Vector2(first.x, first.z)) < aim.distance_squared_to(Vector2(second.x, second.z))

static func _open_normals(room: MapRoomView, named: int) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for side: int in range(mini(room.open_sides.size(), room.normals.size())):
		if room.open_sides[side] and side != named:
			found.append(room.normals[side])
	return found

static func _in_a_way(normals: Array[Vector3], at: Vector3, out: Vector3, half: float, depth: Vector2,
		backs: PackedFloat32Array, shift: float) -> bool:
	return normals.any(func(normal: Vector3) -> bool: return _stands_in(normal, at, out, half, depth, backs, shift))

static func _pressed(normals: Array[Vector3], at: Vector3, out: Vector3, half: float, backs: PackedFloat32Array, behind: float) -> float:
	var deepest: float = 0.0
	for back: float in backs:
		deepest = maxf(deepest, back)
	for step: int in range(roundi(2.0 * ObjectVariety.COCOON_DEEP / PRESS_STEP) + 1):
		var shift: float = behind + step * PRESS_STEP
		if step > 0 and deepest + ObjectVariety.COCOON_DEEP - shift < PRESSED_SHOWS:
			break
		if not _in_a_way(normals, at - out * shift, out, half, Vector2(-ObjectVariety.COCOON_DEEP, ObjectVariety.COCOON_DEEP), backs, shift):
			return shift
	return INF

static func _stands_in(normal: Vector3, at: Vector3, out: Vector3, half: float, depth: Vector2,
		backs: PackedFloat32Array, shift: float) -> bool:
	var along := Vector3(out.z, 0.0, -out.x) * half
	for index: int in range(ACROSS.size()):
		var from: float = maxf(depth.x, BRUSHED - backs[index] + shift)
		if from < depth.y and PropSlots.crosses(normal, at + along * ACROSS[index] * (1.0 - STRIP), out, half * STRIP, Vector2(from, depth.y)):
			return true
	return false

func stands_across(normals: Array[Vector3], at: Vector3, out: Vector3, height: float, spans: bool) -> bool:
	var half: float = half_of(height) if spans else ObjectVariety.COCOON_HALF
	var depth := Vector2(0.0, deep_of(height)) if spans else Vector2(-ObjectVariety.COCOON_DEEP, ObjectVariety.COCOON_DEEP)
	return _in_a_way(normals, at, out, half, depth, _gaps_at(at, out, height, half), 0.0)

func shows_at(at: Vector3, out: Vector3, height: float) -> bool:
	var gaps: PackedFloat32Array = _gaps_at(at, out, height, ObjectVariety.COCOON_HALF)
	return Array(gaps).max() + ObjectVariety.COCOON_DEEP >= PRESSED_SHOWS

static func rung_of(drawn: float) -> float:
	var found: float = INF
	for rung: Vector2 in RUNGS:
		if rung.x >= drawn - PRESS_STEP:
			found = minf(found, rung.x)
	return drawn if is_inf(found) else found

func _gaps_at(at: Vector3, out: Vector3, height: float, half: float) -> PackedFloat32Array:
	var bearing: int = posmod(roundi(atan2(-out.x, -out.z) / TAU * BEARINGS), BEARINGS)
	return _gaps(Vector2(at.x, at.z) - _way(bearing) * ASKED_FROM, bearing, at, height, half)

func _backs(seat: Dictionary, half: float) -> PackedFloat32Array:
	var backs: PackedFloat32Array = _gaps(seat["from"], seat["bearing"], seat["position"], seat["height"], half)
	for index: int in range(backs.size()):
		backs[index] = maxf(backs[index], 0.0)
	return backs

func _gaps(from: Vector2, bearing: int, position: Vector3, height: float, half: float) -> PackedFloat32Array:
	var way: Vector2 = _way(bearing)
	var along := Vector2(-way.y, way.x)
	var reach: float = (Vector2(position.x, position.z) - from).dot(way)
	var gaps := PackedFloat32Array()
	for share: float in ACROSS:
		var gap: float = -INF
		for down: float in HELD_SHARES:
			var level: float = position.y + minf(EYE - height * down, PropSlots.HEAD_HEIGHT)
			gap = maxf(gap, _cast(snappedf(level, EYE_STEP), bearing, from + along * half * share) - reach)
		gaps.append(gap)
	return gaps

static func half_of(height: float) -> float:
	return height * RoomObjectView.COBWEB_ASPECT / 2.0

static func deep_of(height: float) -> float:
	return MapProps.HELD_DEEP * height / FULL

static func _desk_of(store: TileStore) -> Desk:
	if not store.has_meta(DESK):
		store.set_meta(DESK, Desk.new())
	return store.get_meta(DESK) as Desk

static func _keep_job(desk: Desk, id: String, job: CaveWebSeats) -> void:
	desk.made.erase(id)
	desk.made[id] = job
	var rocky: Array = desk.made.keys().filter(func(one: String) -> bool: return (desk.made[one] as CaveWebSeats).hung)
	for index: int in range(rocky.size() - ROCK_KEPT):
		desk.made.erase(rocky[index])

static func _reap(desk: Desk) -> void:
	for index: int in range(desk.running.size() - 1, -1, -1):
		if FanOut.finished(desk.running[index].group):
			desk.running[index].wait_done()
			desk.running.remove_at(index)

func launch(field: CaveRoomField, store: TileStore, layout: MapLayout, id: String) -> void:
	unread = true
	_field = field
	_store = store
	var desk: Desk = _desk_of(store)
	_desk = desk
	_reap(desk)
	_gather(layout, id)
	group = Workers.start_fan_out(_run, 1, "web seats")
	if group >= 0:
		desk.running.append(self)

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
		var row: Dictionary = TypedRead.dict(ways, way)
		if row.has("ways") or int(row["storey"]) != cell.z:
			continue
		_openings.append(_opening(TypedRead.arr(row, "rect")))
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

func _in_opening(from: Vector2, way: Vector2, reach: float, hits: Array[float], half: float) -> bool:
	var along := Vector2(-way.y, way.x)
	var held := PackedVector2Array([from + way * reach - along * half])
	for index: int in range(ACROSS.size()):
		held.append(from + along * half * ACROSS[index] + way * hits[index])
	held.append(from + way * reach + along * half)
	return _openings.any(func(opening: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(held, opening).is_empty())

func drawn_rock(store: TileStore, layout: MapLayout, id: String) -> PackedVector3Array:
	place(layout, id)
	_store = store
	_desk = _desk_of(store)
	_gather(layout, id)
	_read_rock()
	_store = null
	_desk = null
	_tiles = []
	return _points

func _run(_index: int) -> void:
	var begun: int = Time.get_ticks_usec()
	var faults: int = _store.faults
	var above: Array[PackedVector3Array] = _read_rock()
	_measure()
	for world: PackedVector3Array in above:
		keep_rock(world)
	if hung:
		_bin_rock()
	else:
		_points = PackedVector3Array()
		_facing = PackedVector2Array()
	_slices.clear()
	_bins.clear()
	unread = _store.faults != faults
	_field = null
	_store = null
	_desk = null
	_tiles = []
	work_usec = Time.get_ticks_usec() - begun

func _read_rock() -> Array[PackedVector3Array]:
	var low: Vector2 = _low - Vector2(BUCKET_MARGIN, BUCKET_MARGIN)
	var high: Vector2 = _high + Vector2(BUCKET_MARGIN, BUCKET_MARGIN)
	var above: Array[PackedVector3Array] = []
	for tile: Array in _tiles:
		var cells: Dictionary = _soup(tile[0], tile[1])
		for cell: Vector3i in cells:
			if (cell.x + 1) * BUCKET < low.x or cell.x * BUCKET > high.x or (cell.y + 1) * BUCKET < low.y or cell.y * BUCKET > high.y:
				continue
			if cell.z != CaveShellMeshes.HIGH:
				keep_rock(cells[cell])
			elif hung:
				above.append(cells[cell])
	return above

func _soup(key: String, row: Array) -> Dictionary:
	_desk.lock.lock()
	var found: Dictionary = _desk.soups.get(key, {})
	_desk.lock.unlock()
	if not found.is_empty():
		return found
	var faults: int = _store.faults
	var shell: Dictionary = {}
	var high: Dictionary = {}
	var raw: PackedByteArray = _store.section(row)
	if raw.is_empty():
		_store.fault("a drawn tile with no section to read")
		return found
	var decoded: Dictionary = TileStore.decode_tile(raw, _store, [TileStore.GEOMETRY] as Array[int], _unpack)
	for one: Array in (decoded.get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", []):
		var batch: int = CaveShellMeshes.BATCH_OF.get(_store.material_key(int(one[1])), -1)
		if batch in DRAWN or batch == CaveShellMeshes.HIGH:
			_bin_batch(_store, one[2], shell if batch in DRAWN else high)
	for cell: Vector2i in shell:
		found[Vector3i(cell.x, cell.y, CaveShellMeshes.WALLS)] = PackedVector3Array(shell[cell] as Array)
	for cell: Vector2i in high:
		found[Vector3i(cell.x, cell.y, CaveShellMeshes.HIGH)] = PackedVector3Array(high[cell] as Array)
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

func keep_rock(world: PackedVector3Array) -> void:
	for first: int in range(0, world.size(), 3):
		_keep(into_room * (world[first] + lift), into_room * (world[first + 1] + lift), into_room * (world[first + 2] + lift))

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
	var wanted: int = 0
	for index: int in range(RUNGS.size()):
		_climb(RUNGS[index].x, RUNGS[index].y > 0.0)
		wanted = wanted if wanted > 0 else maxi(seats.size(), 1)
		if index >= SEEN_RUNGS - 1 and _enough(wanted):
			break
	if bundle > 0.0:
		_seek_bundle(wanted)

func _seek_bundle(wanted: int) -> void:
	var held: Array[Vector3] = []
	for seat: Dictionary in seats.filter(_takes_bundle):
		held.append(seat["position"])
	for rung: Vector2 in RUNGS:
		if held.size() >= wanted:
			return
		for candidate: Dictionary in _found(rung.x, rung.y > 0.0):
			if held.size() >= wanted:
				return
			var at: Vector3 = candidate["position"]
			if held.any(func(other: Vector3) -> bool: return Vector2(at.x - other.x, at.z - other.z).length() < APART):
				continue
			var exact: Dictionary = _exact(candidate, rung.x, rung.y > 0.0)
			if not exact.is_empty() and _takes_bundle(exact):
				seats.append(exact)
				held.append(exact["position"])

func _enough(wanted: int) -> bool:
	var clear: int = 0
	var missing: int = halves
	for seat: Dictionary in seats:
		clear += int(int(seat["crossed"]) == 0)
		for side: int in DressingSite.SIDE_NORMALS.size():
			if int(seat["crossed"]) == 1 << side or int(seat["crossed"]) == 0 and (seat["position"] as Vector3).dot(DressingSite.SIDE_NORMALS[side]) > 0.0:
				missing &= ~(1 << side)
	return clear >= wanted and missing == 0 and (bundle <= 0.0 or seats.any(_takes_bundle))

func _takes_bundle(seat: Dictionary) -> bool:
	if float(seat["behind"]) > MIDDLE_GAP:
		return false
	if seat["raised"]:
		return true
	var out: Vector3 = seat["out"]
	var normals: Array[Vector3] = []
	for side: int in DressingSite.SIDE_NORMALS.size():
		if ways & 1 << side:
			normals.append(DressingSite.SIDE_NORMALS[side])
	return not is_inf(_pressed(normals, seat["position"], out, bundle, seat["hung"], seat["behind"]))

func _found(height: float, raised: bool) -> Array[Dictionary]:
	var top: float = _top_of(height, raised)
	var found: Array[Dictionary] = []
	for x: float in ORIGINS:
		for z: float in ORIGINS:
			if _field.depth_at(x, z) < ORIGIN_DEPTH:
				continue
			var from := Vector2(x, z)
			var floor_y: float = _field.floor_at(x, z)
			var eye: float = snappedf(floor_y + top, EYE_STEP)
			for bearing: int in range(BEARINGS):
				var levels: Array[float] = [eye]
				var under: float = _hung(from, bearing, eye, top, half_of(height))
				if not is_equal_approx(under, eye):
					levels.append(under)
				for level: float in levels:
					var seat: Dictionary = _seat(from, bearing, level, floor_y, height, raised)
					if not seat.is_empty():
						found.append(seat)
	found.sort_custom(_better)
	return found

func _exact(candidate: Dictionary, height: float, raised: bool) -> Dictionary:
	var top: float = _top_of(height, raised)
	var exact: Dictionary = _seat(candidate["from"], candidate["bearing"], float(candidate["position"].y) + top, candidate["floor"], height, raised)
	if not exact.is_empty():
		exact["behind"] = _behind(exact)
		exact["span"] = _backs(exact, half_of(height))
		exact["hung"] = _backs(exact, bundle if bundle > 0.0 else TAKEN_MOST)
		exact["crossed"] = _crossed(exact)
		exact["top"] = top
		exact["sill"] = _sill(exact)
	return exact

static func _top_of(height: float, raised: bool) -> float:
	return PropSlots.HEAD_HEIGHT + height if raised else EYE

func _climb(height: float, raised: bool) -> void:
	var tries: int = 0
	for candidate: Dictionary in _found(height, raised):
		if tries >= MOST_TRIES:
			break
		if not _wanted(candidate["position"], _crossed(candidate), height, raised):
			continue
		tries += 1
		var exact: Dictionary = _exact(candidate, height, raised)
		if not exact.is_empty() and _wanted(exact["position"], exact["crossed"], height, raised):
			seats.append(exact)

func _sill(seat: Dictionary) -> float:
	var out: Vector3 = seat["out"]
	var at: Vector3 = (seat["position"] as Vector3) - out * float(seat["behind"])
	var along: Vector3 = Vector3(out.z, 0.0, -out.x) * TAKEN_MOST
	var high: float = at.y
	for foot: Vector3 in [at, at - along, at + along]:
		high = maxf(high, _field.floor_at(foot.x, foot.z))
	return high

func _behind(seat: Dictionary) -> float:
	var bearing: int = seat["bearing"]
	var from: Vector2 = seat["from"]
	var way: Vector2 = _way(bearing)
	var along := Vector2(-way.y, way.x)
	var position: Vector3 = seat["position"]
	var stand: float = INF
	for strand: Vector2 in ObjectVariety.COCOON_BACK:
		for up: float in STRAND_HEIGHTS:
			var level: float = position.y + up
			if seat["raised"]:
				level = position.y + PropSlots.HEAD_HEIGHT + float(seat["height"]) * up / EYE
			stand = minf(stand, _cast(level, bearing, from + along * strand.x) + strand.y)
	return stand + SUNK - (Vector2(position.x, position.z) - from).dot(way)

func _crossed(seat: Dictionary) -> int:
	var found: int = 0
	if seat["raised"]:
		return found
	var height: float = seat["height"]
	var backs: PackedFloat32Array = seat["span"] if seat.has("span") else _backs(seat, half_of(height))
	for side: int in DressingSite.SIDE_NORMALS.size():
		if ways & 1 << side and _stands_in(DressingSite.SIDE_NORMALS[side], seat["position"], seat["out"], half_of(height), Vector2(0.0, deep_of(height)), backs, 0.0):
			found |= 1 << side
	return found

func _wanted(at: Vector3, crossed: int, height: float, raised: bool) -> bool:
	if crossed & (crossed - 1) != 0:
		return false
	var alike: int = 0
	for seat: Dictionary in seats:
		if int(seat["crossed"]) != crossed or not is_equal_approx(seat["height"], height) or bool(seat["raised"]) != raised:
			continue
		alike += 1
		var other: Vector3 = seat["position"]
		if Vector2(at.x - other.x, at.z - other.z).length() < APART:
			return false
	return alike < (MOST if crossed == 0 else 1) or crossed == 0 and _fills(at)

func _fills(at: Vector3) -> bool:
	for side: int in DressingSite.SIDE_NORMALS.size():
		var normal: Vector3 = DressingSite.SIDE_NORMALS[side]
		if halves & 1 << side and at.dot(normal) > 0.0 \
				and not seats.any(func(seat: Dictionary) -> bool: return (seat["position"] as Vector3).dot(normal) > 0.0):
			return true
	return false

static func _better(a: Dictionary, b: Dictionary) -> bool:
	if not is_equal_approx(a["corner"], b["corner"]):
		return float(a["corner"]) > float(b["corner"])
	var first: Vector3 = a["position"]
	var second: Vector3 = b["position"]
	return first.x < second.x if not is_equal_approx(first.x, second.x) else first.z < second.z

static func _way(bearing: int) -> Vector2:
	var angle: float = TAU * bearing / BEARINGS
	return Vector2(sin(angle), cos(angle))

func _across(from: Vector2, bearing: int, height: float, half: float) -> Array[float]:
	var way: Vector2 = _way(bearing)
	var along := Vector2(-way.y, way.x)
	var hits: Array[float] = []
	for share: float in ACROSS:
		hits.append(_cast(height, bearing, from + along * half * share))
	return hits

func _hung(from: Vector2, bearing: int, eye: float, top: float, half: float) -> float:
	var reach: float = float(_across(from, bearing, eye, half).min()) - STAND_OFF
	if reach < NEAREST or reach >= FARTHEST:
		return eye
	var stand: Vector2 = from + _way(bearing) * (reach - FOOT_BACK)
	return snappedf(_field.floor_at(stand.x, stand.y) + top, EYE_STEP)

func _seat(from: Vector2, bearing: int, eye: float, floor_y: float, height: float, raised: bool) -> Dictionary:
	var way: Vector2 = _way(bearing)
	var along := Vector2(-way.y, way.x)
	var half: float = half_of(height)
	var share_of: float = height / FULL
	if _cast(eye, posmod(bearing - QUARTER, BEARINGS), from) < half or _cast(eye, posmod(bearing + QUARTER, BEARINGS), from) < half:
		return {}
	var hits: Array[float] = _across(from, bearing, eye, half)
	var reach: float = float(hits.min()) - STAND_OFF
	if reach < NEAREST or reach >= FARTHEST or hits[0] - reach > END_GAP or hits[ACROSS.size() - 1] - reach > END_GAP:
		return {}
	var corner: float = 0.0
	for index: int in range(1, ACROSS.size() - 1):
		corner = maxf(corner, hits[index] - reach)
	var seat: Vector2 = from + way * reach
	if corner > MIDDLE_GAP * share_of or seat.length() > IN_ROOM or _in_opening(from, way, reach, hits, half):
		return {}
	for side: float in [-half, 0.0, half]:
		var foot: Vector2 = seat - way * FOOT_BACK + along * side
		if absf(_field.floor_at(foot.x, foot.y) - floor_y) > FOOT_STEP or _field.depth_at(foot.x, foot.y) < FOOT_DEPTH:
			return {}
	for share: float in ACROSS:
		var under: float = _cast(eye - LOW_DROP * share_of, bearing, from + along * half * share) - reach
		if under < LOW_BURIED or (absf(share) == 1.0 and under > LOW_GAP):
			return {}
	var stand: Vector2 = seat - way * FOOT_BACK
	var under_stand: float = _field.floor_at(stand.x, stand.y)
	if raised:
		for share: float in ACROSS:
			var foot: Vector2 = stand + along * half * share
			under_stand = maxf(under_stand, _field.floor_at(foot.x, foot.y))
	return {"position": Vector3(seat.x, under_stand, seat.y), "out": Vector3(-way.x, 0.0, -way.y),
		"corner": corner, "from": from, "bearing": bearing, "floor": floor_y, "height": height, "raised": raised}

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

func _bin_rock() -> void:
	var grown := Vector3(ROCK_GROWN, ROCK_LEVEL, ROCK_GROWN)
	for index: int in range(_facing.size()):
		var a: Vector3 = _points[index * 3]
		var b: Vector3 = _points[index * 3 + 1]
		var c: Vector3 = _points[index * 3 + 2]
		var from := Vector3i(((a.min(b).min(c) - grown) / ROCK_CELL).floor())
		var to := Vector3i(((a.max(b).max(c) + grown) / ROCK_CELL).floor())
		for x: int in range(from.x, to.x + 1):
			for y: int in range(from.y, to.y + 1):
				for z: int in range(from.z, to.z + 1):
					var cell := Vector3i(x, y, z)
					if not rock.has(cell):
						rock[cell] = []
					(rock[cell] as Array).append(index)
	for cell: Vector3i in rock:
		rock[cell] = PackedInt32Array(rock[cell] as Array)

func proud(at: Vector3, out: Vector3) -> float:
	var way: Vector3 = Vector3(out.x, 0.0, out.z).normalized()
	var front := Vector2(way.x, way.z)
	var from: Vector3 = at + way * CAST_AHEAD
	var reach: float = CAST_AHEAD + CAST_BEHIND
	var best: float = INF
	var seen: Dictionary = {}
	for step: int in range(ceili(reach / ROCK_GROWN) + 1):
		if step * ROCK_GROWN >= best + ROCK_GROWN:
			break
		var cell := Vector3i(((from - way * minf(step * ROCK_GROWN, reach)) / ROCK_CELL).floor())
		if seen.has(cell):
			continue
		seen[cell] = true
		for index: int in rock.get(cell, PackedInt32Array()):
			if _facing[index].dot(front) <= 0.0:
				continue
			var hit: Variant = Geometry3D.segment_intersects_triangle(from, from - way * reach,
				_points[index * 3], _points[index * 3 + 1], _points[index * 3 + 2])
			if hit != null:
				best = minf(best, from.distance_to(hit))
	return CAST_AHEAD - best if best < INF else -INF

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
